import 'dart:async';
import 'dart:convert';

import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/constants/categories.dart';

import 'package:expense_manager/core/constants/currencies.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:drift/drift.dart' show Value;
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/sync/sync_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The engine only uses `upsert` and `fetchSince` from the concrete data
/// source, so a subclass with a mocked (never-used) client is enough to fake
/// the cloud without touching lib/ or opening a network connection.
class MockSupabaseClient extends Mock implements SupabaseClient {}

class FakeSupabaseDataSource extends SupabaseDataSource {
  FakeSupabaseDataSource() : super(MockSupabaseClient());

  final List<Map<String, dynamic>> upserted = [];
  final Map<String, List<Map<String, dynamic>>> cloudRows = {};
  final Map<String, DateTime?> fetchedSince = {};
  final Set<String> failOnIds = {};
  String? failOnId;

  void setRows(String table, List<Map<String, dynamic>> rows) =>
      cloudRows[table] = rows;

  @override
  Future<void> upsert(String table, Map<String, dynamic> row) async {
    if (failOnIds.contains(row['id']) ||
        (failOnId != null && row['id'] == failOnId)) {
      throw StateError('simulated upload failure for ${row['id']}');
    }
    final stored = Map<String, dynamic>.from(row);
    // The real table trigger owns updated_at; mirror that clock so the pull
    // watermark exercises cloud time rather than the device clock.
    stored['updated_at'] = DateTime.now().toUtc().toIso8601String();
    upserted.add({'table': table, ...stored});
    final rows = cloudRows.putIfAbsent(table, () => <Map<String, dynamic>>[]);
    rows.removeWhere((existing) => existing['id'] == row['id']);
    rows.add(stored);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSince(
    String table,
    DateTime? since, {
    int offset = 0,
  }) async {
    fetchedSince[table] = since;
    final rows = cloudRows[table] ?? const <Map<String, dynamic>>[];
    final matching = rows.where((row) {
      if (since == null) return true;
      final updated = DateTime.tryParse(row['updated_at']?.toString() ?? '');
      return updated != null && updated.isAfter(since);
    }).toList();
    return matching.skip(offset).take(SupabaseDataSource.pageSize).toList();
  }
}

/// Runs [duringUpload] once, while the first upload is "on the wire", so a
/// test can edit the same row in the gap between upload and write-back.
class EditDuringUploadRemote extends FakeSupabaseDataSource {
  EditDuringUploadRemote(this.targetId);

  /// Only this row's upload triggers [duringUpload]; setup rows push first.
  final String targetId;
  Future<void> Function()? duringUpload;

  @override
  Future<void> upsert(String table, Map<String, dynamic> row) async {
    final edit = row['id'] == targetId ? duringUpload : null;
    if (edit != null) {
      duringUpload = null;
      await edit();
    }
    await super.upsert(table, row);
  }
}

/// Simulates an app termination after the push phase: the first cloud fetch
/// fails, but the durable outbox and watermark must survive for the next run.
class FailingPullRemote extends FakeSupabaseDataSource {
  bool failNextFetch = true;

  @override
  Future<List<Map<String, dynamic>>> fetchSince(
    String table,
    DateTime? since, {
    int offset = 0,
  }) async {
    if (failNextFetch) {
      failNextFetch = false;
      throw StateError('simulated termination during pull');
    }
    return super.fetchSince(table, since, offset: offset);
  }
}

/// Lets the provider tests hold a sync open and observe exactly when runs
/// start, without depending on the real engine's network or timing.
class ControllableSyncEngine extends SyncEngine {
  ControllableSyncEngine(super.db, super.remote);

  final runs = <DateTime>[];
  SyncReport report = const SyncReport(state: SyncState.synced);
  Completer<void>? _release;

  void hold() => _release = Completer<void>();

  void release() {
    _release?.complete();
    _release = null;
  }

  @override
  Future<SyncReport> run({bool force = false}) async {
    runs.add(DateTime.now());
    final release = _release;
    if (release != null) await release.future;
    return report;
  }
}

/// Spec §§15–21: durable local-first writes, push-then-pull, tombstones,
/// incremental pulls, field-level merges and observable sync status.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');

  late AppDatabase db;
  late AccountRepository accounts;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late FakeSupabaseDataSource remote;
  late SyncEngine engine;
  late String accountId;
  late String categoryId;

  void setOnline(bool online) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        channel,
        (call) async => [online ? 'wifi' : 'none'],
      );

  Future<void> waitUntil(bool Function() ready) async {
    for (var attempt = 0; attempt < 200; attempt++) {
      if (ready()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('condition was not met within 2s');
  }

  setUp(() async {
    setOnline(true);
    db = AppDatabase.memory();
    accounts = AccountRepository(db, 'device-A');
    categories = CategoryRepository(db, 'device-A');
    transactions = TransactionRepository(db, 'device-A');
    remote = FakeSupabaseDataSource();
    engine = SyncEngine(db, remote);
    accountId = await accounts.add(name: 'Cash', type: AccountType.cash);
    categoryId = await categories.add(
      name: 'Food',
      type: TransactionType.expense,
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await db.close();
  });

  TransactionInput txInput(String note, [int amountCents = 2500]) =>
      TransactionInput(
        amountCents: amountCents,
        type: TransactionType.expense,
        categoryId: categoryId,
        accountId: accountId,
        note: note,
        occurredAt: DateTime.utc(2026, 7, 1),
      );

  Map<String, dynamic> cloudRow({
    required String id,
    required String note,
    required int amountCents,
    required DateTime updatedAt,
    DateTime? occurredAt,
    DateTime? deletedAt,
    Map<String, dynamic>? base,
    Map<String, FieldRevision>? revisions,
  }) => {
    'id': id,
    'user_id': 'cloud-user',
    'created_at': updatedAt
        .subtract(const Duration(days: 1))
        .toUtc()
        .toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
    'sync_status': SyncStatus.synced.name,
    'base_snapshot': jsonEncode(base ?? <String, dynamic>{}),
    'field_revisions': jsonEncode(revisions ?? <String, FieldRevision>{}),
    'amount_cents': amountCents,
    'type': TransactionType.expense.name,
    'category_id': categoryId,
    'account_id': accountId,
    'note': note,
    'occurred_at': (occurredAt ?? updatedAt).toUtc().toIso8601String(),
    'attachment_path': null,
    'is_recurring': false,
    'recurring_rule_id': null,
  };

  test(
    'local create -> pendingCreate + outbox -> push -> synced + drained',
    () async {
      final id = await transactions.add(txInput('Coffee'));
      var row = (await transactions.find(id))!;
      expect(row.syncStatus, SyncStatus.pendingCreate.name);
      expect(
        (await db.syncQueueDao.all()).where((q) => q.entityId == id),
        hasLength(1),
        reason: 'the durable outbox must survive a restart before push',
      );

      final report = await engine.run();

      expect(report.state, SyncState.synced);
      expect(report.pushed, greaterThanOrEqualTo(1));
      expect(
        remote.upserted.any((r) => r['id'] == id && r['note'] == 'Coffee'),
        isTrue,
      );
      row = (await transactions.find(id))!;
      expect(row.syncStatus, SyncStatus.synced.name);
      expect(await db.syncQueueDao.all(), isEmpty);
      expect(await SettingsRepository(db).lastSyncAt(), isNotNull);
    },
  );

  test('Cloud Rows Always Use Synced Status', () async {
    final createId = await transactions.add(txInput('Cloud create'));
    final updateId = await transactions.add(txInput('Cloud update'));
    await transactions.update(
      (await transactions.find(updateId))!,
      txInput('Cloud updated', 3100),
    );
    final deleteId = await transactions.add(txInput('Cloud delete'));
    await transactions.softDelete(deleteId);

    await engine.run();

    final ids = {createId, updateId, deleteId};
    final pushed = remote.upserted
        .where((row) => ids.contains(row['id']))
        .toList();
    expect(pushed, isNotEmpty);
    for (final row in pushed) {
      expect(
        row['sync_status'],
        SyncStatus.synced.name,
        reason: 'pending statuses belong to the local outbox, not Supabase',
      );
    }
  });

  test(
    'upload failure marks the record failed and does not block the queue',
    () async {
      final failingId = await transactions.add(txInput('cannot upload'));
      final otherId = await transactions.add(txInput('should upload'));
      remote.failOnId = failingId;

      final report = await engine.run();

      expect(report.state, SyncState.failed);
      expect(
        remote.upserted.any((r) => r['id'] == otherId),
        isTrue,
        reason: 'one failing record must not block later queued records',
      );
      expect(
        (await transactions.find(otherId))!.syncStatus,
        SyncStatus.synced.name,
      );
      expect(
        (await transactions.find(failingId))!.syncStatus,
        SyncStatus.failed.name,
        reason: '§16 lists failed as a sync state for failed uploads',
      );
      final failedQueueRow = (await db.syncQueueDao.all()).firstWhere(
        (q) => q.entityId == failingId,
      );
      expect(failedQueueRow.lastError, isNotNull);
    },
  );

  test(
    'soft delete pushes a tombstone and the pull cannot resurrect it',
    () async {
      final id = await transactions.add(txInput('Delete me'));
      await transactions.softDelete(id);

      var row = (await transactions.find(id))!;
      expect(row.deletedAt, isNotNull);
      expect(row.syncStatus, SyncStatus.pendingDelete.name);
      expect(
        (await db.syncQueueDao.all())
            .firstWhere((q) => q.entityId == id)
            .operation,
        'delete',
      );

      final firstReport = await engine.run();
      expect(firstReport.state, SyncState.synced);
      final tombstone = remote.upserted.firstWhere((r) => r['id'] == id);
      expect(tombstone['deleted_at'], isNotNull);

      // Cloud still returns the tombstone on the next pull: it must not come back.
      remote.setRows('transactions', [tombstone]);
      final secondReport = await engine.run();
      expect(secondReport.state, SyncState.synced);

      row = (await transactions.find(id))!;
      expect(row.deletedAt, isNotNull);
      expect(await db.transactionsDao.allActive(), isEmpty);
    },
  );

  test(
    'a new device pulls customised defaults without overwriting them',
    () async {
      await db.syncQueueDao.clear();
      await db.customStatement('DELETE FROM accounts');
      await accounts.seedDefaults();

      final cashId = defaultAccountIds.first;
      final base = {
        'name': 'Cash',
        'type': AccountType.cash.name,
        'currencyCode': defaultCurrency,
        'isDefault': true,
        'colorValue': null,
        'note': '',
      };
      final customUpdatedAt = DateTime.now().toUtc();
      remote.setRows('accounts', [
        {
          'id': cashId,
          'user_id': 'cloud-user',
          'created_at': customUpdatedAt
              .subtract(const Duration(days: 1))
              .toIso8601String(),
          'updated_at': customUpdatedAt.toIso8601String(),
          'deleted_at': null,
          'sync_status': SyncStatus.synced.name,
          'base_snapshot': jsonEncode(base),
          'field_revisions': jsonEncode({
            'name': FieldRevision(
              customUpdatedAt.subtract(const Duration(minutes: 5)),
              'device-B',
            ).toJson(),
          }),
          'name': 'My Cash',
          'type': AccountType.cash.name,
          'currency_code': defaultCurrency,
          'is_default': true,
          'color_value': null,
          'note': '',
        },
      ]);

      final report = await engine.run();
      expect(report.state, SyncState.synced);
      expect((await accounts.find(cashId))!.name, 'My Cash');
      expect(
        remote.upserted.where(
          (row) => row['table'] == 'accounts' && row['id'] == cashId,
        ),
        isEmpty,
        reason: 'a pristine default must never be pushed over a cloud edit',
      );

      final queuedIds = (await db.syncQueueDao.all())
          .where((item) => item.entity == 'accounts')
          .map((item) => item.entityId)
          .toSet();
      final missingId = defaultAccountIds.elementAt(1);
      expect(
        queuedIds,
        contains(missingId),
        reason: 'defaults absent from the cloud must still be uploaded',
      );

      // The next run uploads the missing defaults. An incremental pull must
      // not mistake its partial view for "cloud has no defaults" and re-queue
      // them again.
      await engine.run();
      expect(
        (await db.syncQueueDao.all()).where(
          (item) => item.entity == 'accounts' && item.entityId == missingId,
        ),
        isEmpty,
      );
      expect(
        remote.upserted.where(
          (row) => row['table'] == 'accounts' && row['id'] == missingId,
        ),
        hasLength(1),
      );
    },
  );

  test('a second cloud owner never pushes another owner default ids', () async {
    await db.syncQueueDao.clear();
    await db.customStatement('DELETE FROM accounts');
    await db.customStatement('DELETE FROM categories');
    await db.settingsDao.setValue(SettingsKeys.userId, 'user-B');
    await accounts.seedDefaults();
    await categories.seedDefaults();

    final legacyAccountId = defaultAccountIds.first;
    final scopedAccountId = defaultAccountIdFor('user-B', 'Cash');
    final scopedCategoryIds = defaultCategoryIdsFor('user-B');
    final seededCategoryIds = (await db.categoriesDao.all())
        .map((row) => row.id)
        .toSet();

    expect(scopedAccountId, isNot(legacyAccountId));
    expect((await accounts.find(scopedAccountId))!.userId, 'user-B');
    expect(defaultCategoryIds.intersection(scopedCategoryIds), isEmpty);
    expect(
      scopedCategoryIds.every(seededCategoryIds.contains),
      isTrue,
      reason: 'a fresh cloud owner seeds owner-scoped category ids',
    );

    // The unscoped ids already belong to user A in the cloud. RLS rejects an
    // upsert against them while signed in as user B.
    remote.failOnIds.addAll({legacyAccountId, ...defaultCategoryIds});

    final queuedReport = await engine.run();
    expect(queuedReport.state, SyncState.synced);
    final queuedIds = (await db.syncQueueDao.all())
        .map((item) => item.entityId)
        .toSet();
    expect(queuedIds, contains(scopedAccountId));
    expect(queuedIds.intersection(defaultAccountIds), isEmpty);

    // Missing defaults are queued during the pull, then uploaded next pass.
    final report = await engine.run();
    expect(report.state, SyncState.synced);
    expect(
      remote.upserted.where((row) => defaultAccountIds.contains(row['id'])),
      isEmpty,
    );
    expect(
      remote.upserted.where(
        (row) => row['table'] == 'accounts' && row['id'] == scopedAccountId,
      ),
      hasLength(1),
    );
  });

  test('a newer local restore beats a stale remote tombstone', () async {
    final id = await transactions.add(txInput('Restore me'));
    await transactions.softDelete(id);
    final firstReport = await engine.run();
    expect(firstReport.state, SyncState.synced);

    final tombstone = remote.upserted.firstWhere((r) => r['id'] == id);
    final stale = Map<String, dynamic>.from(tombstone)
      ..['updated_at'] = DateTime.now().toUtc().toIso8601String()
      ..['field_revisions'] = ConflictResolver.encodeRevisions({
        'deletedAt': FieldRevision(DateTime.utc(2020), 'device-B'),
      });
    remote.setRows('transactions', [stale]);

    await transactions.restore(id);
    // The restore cannot upload yet, so the merge must keep it alive and
    // leave a queued update for the next successful sync.
    remote.failOnId = id;
    final secondReport = await engine.run();
    expect(secondReport.state, SyncState.failed);
    expect(secondReport.requeued, greaterThanOrEqualTo(1));

    final restored = (await transactions.find(id))!;
    expect(restored.deletedAt, isNull);
    expect(
      (await db.syncQueueDao.all()).where((q) => q.entityId == id),
      hasLength(1),
    );

    remote.failOnId = null;
    await engine.run();
    final pushed = remote.upserted.where((row) => row['id'] == id).last;
    expect(pushed['deleted_at'], isNull);
    expect((await transactions.find(id))!.deletedAt, isNull);
  });

  test('incremental pull uses the cloud watermark and persists it', () async {
    final firstAt = DateTime.utc(2026, 7, 1, 12);
    final firstRow = cloudRow(
      id: 'cloud-tx-0',
      note: 'First cloud row',
      amountCents: 9000,
      updatedAt: firstAt,
    );
    remote.setRows('transactions', [firstRow]);
    // Keep the default rows out of this run so the watermark comes only from
    // the seeded cloud row below.
    await db.syncQueueDao.clear();

    final firstReport = await engine.run();
    expect(firstReport.state, SyncState.synced);
    expect(firstReport.pulled, greaterThanOrEqualTo(1));
    expect(remote.fetchedSince['transactions'], isNull);
    final storedFirstAt = await SettingsRepository(db).lastSyncAt();
    expect(storedFirstAt, firstAt);

    final secondAt = firstAt.add(const Duration(minutes: 1));
    remote.setRows('transactions', [
      firstRow,
      cloudRow(
        id: 'cloud-tx-1',
        note: 'Cloud rent',
        amountCents: 120000,
        updatedAt: secondAt,
      ),
    ]);

    await db.syncQueueDao.clear();
    final secondReport = await engine.run();
    expect(secondReport.state, SyncState.synced);
    expect(secondReport.pulled, greaterThanOrEqualTo(1));

    final since = remote.fetchedSince['transactions'];
    expect(since, firstAt);

    final pulled = await transactions.find('cloud-tx-1');
    expect(pulled, isNotNull);
    expect(pulled!.note, 'Cloud rent');
    expect(pulled.amountCents, 120000);

    final storedSecondAt = await SettingsRepository(db).lastSyncAt();
    expect(storedSecondAt, secondAt);
  });

  test('engine applies field-level merge: local note and remote amount both '
      'survive', () async {
    final baseDate = DateTime.utc(2026, 6, 30);
    final base = <String, dynamic>{
      'amountCents': 1000,
      'type': TransactionType.expense.name,
      'categoryId': categoryId,
      'accountId': accountId,
      'note': 'original',
      'occurredAt': baseDate.toIso8601String(),
      'attachmentPath': null,
      'isRecurring': false,
      'recurringRuleId': null,
    };
    await db.transactionsDao.upsert(
      TransactionsCompanion(
        id: const Value('merge-tx'),
        userId: const Value('local'),
        accountId: Value(accountId),
        categoryId: Value(categoryId),
        type: const Value('expense'),
        amountCents: const Value(1000),
        note: const Value('local note'),
        occurredAt: Value(baseDate),
        createdAt: Value(baseDate),
        updatedAt: Value(baseDate.add(const Duration(minutes: 1))),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.synced.name),
        baseSnapshot: Value(jsonEncode(base)),
        fieldRevisions: Value(
          ConflictResolver.encodeRevisions({
            'note': FieldRevision(
              baseDate.add(const Duration(minutes: 1)),
              'device-A',
            ),
          }),
        ),
        baseUpdatedAt: Value(baseDate),
      ),
    );
    remote.setRows('transactions', [
      cloudRow(
        id: 'merge-tx',
        note: 'original',
        amountCents: 2500,
        occurredAt: baseDate,
        updatedAt: baseDate.add(const Duration(minutes: 2)),
        base: base,
        revisions: {
          'amountCents': FieldRevision(
            baseDate.add(const Duration(minutes: 2)),
            'device-B',
          ),
        },
      ),
    ]);

    final report = await engine.run();

    expect(report.state, SyncState.synced);
    final merged = (await transactions.find('merge-tx'))!;
    expect(
      merged.note,
      'local note',
      reason: 'a note edited only locally must not be overwritten',
    );
    expect(
      merged.amountCents,
      2500,
      reason: 'an amount edited only in the cloud must be applied locally',
    );
    expect(
      (await db.syncQueueDao.all()).where((q) => q.entityId == 'merge-tx'),
      hasLength(1),
      reason: 'a locally-only field must be propagated back to the cloud',
    );

    await engine.run();
    final pushedMerge = remote.upserted
        .where((row) => row['id'] == 'merge-tx')
        .last;
    expect(pushedMerge['note'], 'local note');
    expect(pushedMerge['amount_cents'], 2500);
    final revisions = ConflictResolver.parseRevisions(
      pushedMerge['field_revisions'] as String,
    );
    expect(revisions.keys, containsAll(['note', 'amountCents']));
  });

  test(
    'a stale pending row does not overwrite another device\'s field edit',
    () async {
      // Phone B shares the cloud with phone A (the default setUp device).
      final dbB = AppDatabase.memory();
      addTearDown(dbB.close);
      final transactionsB = TransactionRepository(dbB, 'device-B');
      final engineB = SyncEngine(dbB, remote);
      // The fake stamps updated_at from the clock; keep each pass distinct.
      Future<void> tick() =>
          Future<void>.delayed(const Duration(milliseconds: 5));

      final id = await transactions.add(txInput('Coffee', 450));
      await engine.run();
      await tick();
      await engineB.run();
      await tick();

      // A edits the note offline while B edits the amount and syncs first.
      await transactions.update(
        (await transactions.find(id))!,
        txInput('Coffee + cake', 450),
      );
      await transactionsB.update(
        (await transactionsB.find(id))!,
        txInput('Coffee', 600),
      );
      await engineB.run();
      await tick();
      await engine.run();
      await tick();
      await engineB.run();

      for (final tx in [
        (await transactions.find(id))!,
        (await transactionsB.find(id))!,
      ]) {
        expect(tx.amountCents, 600, reason: 'B\'s amount edit must survive');
        expect(tx.note, 'Coffee + cake', reason: 'A\'s note edit must survive');
      }
      final cloud = remote.cloudRows['transactions']!.firstWhere(
        (row) => row['id'] == id,
      );
      expect(cloud['amount_cents'], 600);
      expect(cloud['note'], 'Coffee + cake');
    },
  );

  test(
    'offline run leaves local writes pending and does not touch cloud',
    () async {
      setOnline(false);
      final id = await transactions.add(txInput('works offline'));

      final report = await engine.run();

      expect(report.state, SyncState.offline);
      expect(remote.upserted, isEmpty);
      expect(
        (await transactions.find(id))!.syncStatus,
        SyncStatus.pendingCreate.name,
      );
      expect(await SettingsRepository(db).lastSyncAt(), isNull);
    },
  );

  test('sync status label shows pending count and offline state', () async {
    final provider = SyncViewModel(db, null);
    addTearDown(provider.dispose);
    await db.syncQueueDao.clear();
    await provider.initialize();

    await transactions.add(txInput('one'));
    await transactions.add(txInput('two'));
    await transactions.add(txInput('three'));
    await provider.refreshPending();

    expect(provider.pendingChanges, 3);
    provider.state = SyncState.offline;
    expect(provider.statusLabel, contains('Offline'));
    expect(provider.statusLabel, contains('3 changes will sync later'));

    provider.state = SyncState.synced;
    expect(provider.statusLabel, contains('3 Changes Waiting'));

    await db.syncQueueDao.clear();
    await provider.refreshPending();
    expect(provider.statusLabel, '✓ Synced');

    provider.state = SyncState.failed;
    expect(provider.statusLabel, contains('Sync Failed'));
  });

  test(
    'SyncViewModel persists lastSyncAt after a successful engine run',
    () async {
      final provider = SyncViewModel(db, null);
      addTearDown(provider.dispose);
      await provider.initialize();

      // Give the pull a cloud row so the watermark is derived from server time.
      await transactions.add(txInput('watermark row'));
      await engine.run();
      await provider.initialize();

      final stored = await db.settingsDao.value(SettingsKeys.lastSyncAt);
      expect(stored, isNotNull);
      expect(provider.lastSyncAt, DateTime.parse(stored!));
    },
  );

  group('automatic queue-driven sync', () {
    SyncViewModel signedInProvider(ControllableSyncEngine testEngine) {
      final provider = SyncViewModel(db, remote);
      provider.engine = testEngine;
      addTearDown(provider.dispose);
      return provider;
    }

    test('a burst of queue writes is debounced into one sync', () async {
      await db.syncQueueDao.clear();
      final testEngine = ControllableSyncEngine(db, remote);
      final provider = signedInProvider(testEngine);
      await provider.initialize();
      provider.setSignedIn(true);

      await db.syncQueueDao.enqueue(
        entity: 'transactions',
        entityId: 'one',
        operation: 'create',
      );
      await db.syncQueueDao.enqueue(
        entity: 'transactions',
        entityId: 'two',
        operation: 'create',
      );

      await waitUntil(() => provider.pendingChanges == 2);
      expect(testEngine.runs, isEmpty);
      await waitUntil(() => testEngine.runs.length == 1);
      expect(await db.syncQueueDao.all(), hasLength(2));
    });

    test(
      'a write during an active sync triggers one more run afterwards',
      () async {
        await db.syncQueueDao.clear();
        final testEngine = ControllableSyncEngine(db, remote)..hold();
        final provider = signedInProvider(testEngine);
        await provider.initialize();
        provider.setSignedIn(true);

        await db.syncQueueDao.enqueue(
          entity: 'transactions',
          entityId: 'first',
          operation: 'create',
        );
        await waitUntil(() => testEngine.runs.length == 1);

        await db.syncQueueDao.enqueue(
          entity: 'transactions',
          entityId: 'second',
          operation: 'create',
        );
        await waitUntil(() => provider.pendingChanges == 2);
        // The debounce timer fires while the first run is still open.
        await Future<void>.delayed(const Duration(milliseconds: 600));
        expect(testEngine.runs, hasLength(1));

        testEngine.release();
        await waitUntil(() => testEngine.runs.length == 2);
      },
    );

    test('an unchanged failed queue count does not loop', () async {
      await db.syncQueueDao.clear();
      final testEngine = ControllableSyncEngine(db, remote)
        ..report = const SyncReport(
          state: SyncState.failed,
          error: 'still failing',
        );
      final provider = signedInProvider(testEngine);
      await provider.initialize();
      provider.setSignedIn(true);

      await db.syncQueueDao.enqueue(
        entity: 'transactions',
        entityId: 'failing',
        operation: 'create',
      );
      await waitUntil(() => testEngine.runs.length == 1);

      final queued = (await db.syncQueueDao.all()).single;
      await db.syncQueueDao.recordFailure(queued.id, 'still failing');
      await Future<void>.delayed(const Duration(milliseconds: 700));

      expect(testEngine.runs, hasLength(1));
      expect(provider.pendingChanges, 1);
      expect(provider.state, SyncState.failed);
    });
  });

  test(
    'an interrupted pull resumes on the next pass without data loss',
    () async {
      final interruptedRemote = FailingPullRemote();
      final interruptedEngine = SyncEngine(db, interruptedRemote);
      await db.syncQueueDao.clear();
      final id = await transactions.add(txInput('Interrupted Sync'));
      expect(await db.syncQueueDao.all(), hasLength(1));

      final first = await interruptedEngine.run();
      expect(first.state, SyncState.failed, reason: first.error);
      expect(
        await db.syncQueueDao.all(),
        isEmpty,
        reason:
            'a completed push must not be retried after an interrupted pull',
      );
      expect(
        await db.settingsDao.value(SettingsKeys.lastSyncAt),
        isNull,
        reason: 'a failed pull must not advance the cloud watermark',
      );

      final second = await interruptedEngine.run();
      expect(second.state, SyncState.synced);
      expect((await transactions.find(id))?.note, 'Interrupted Sync');
      final cloudRows = interruptedRemote.cloudRows['transactions'] ?? [];
      expect(
        cloudRows.any((row) => row['id'] == id),
        isTrue,
        reason: 'the pushed row must remain in the cloud after resuming',
      );
    },
  );

  test(
    'an edit made while its upload is in flight is kept and re-sent',
    () async {
      final id = await transactions.add(txInput('Lunch'));
      final racingRemote = EditDuringUploadRemote(id);
      racingRemote.duringUpload = () async => transactions.update(
        (await transactions.find(id))!,
        txInput('Lunch with team'),
      );
      final racingEngine = SyncEngine(db, racingRemote);

      await racingEngine.run();

      var row = (await transactions.find(id))!;
      expect(row.note, 'Lunch with team', reason: 'the edit must not revert');
      expect(row.syncStatus, isNot(SyncStatus.synced.name));
      expect(
        (await db.syncQueueDao.all()).where((q) => q.entityId == id),
        hasLength(1),
        reason: 'the edit stays queued for the next pass',
      );

      await racingEngine.run();

      row = (await transactions.find(id))!;
      expect(row.syncStatus, SyncStatus.synced.name);
      expect(
        racingRemote.cloudRows['transactions']!.singleWhere(
          (r) => r['id'] == id,
        )['note'],
        'Lunch with team',
      );
    },
  );

  test(
    'the pull echo of an upload is not a visible change; a remote row is',
    () async {
      final reports = <bool>[];
      final reporting = SyncEngine(
        db,
        remote,
        onLocalDataChanged: ({required rowsChanged}) async =>
            reports.add(rowsChanged),
      );
      await transactions.add(txInput('uploaded here'));

      // Pushes the row, then pulls it straight back with a new updated_at.
      await reporting.run();
      expect(reports.single, isFalse, reason: 'echo of our own upload');

      remote.setRows('transactions', [
        ...remote.cloudRows['transactions']!,
        cloudRow(
          id: 'from-other-device',
          note: 'added elsewhere',
          amountCents: 900,
          updatedAt: DateTime.now().toUtc().add(const Duration(minutes: 1)),
        ),
      ]);
      await reporting.run();
      expect(reports.last, isTrue, reason: 'a row this device did not have');
    },
  );

  test('a pass is skipped while another pass holds the sync lock', () async {
    await transactions.add(txInput('Queued'));
    await db.settingsDao.setValue(
      SettingsKeys.syncLockedAt,
      DateTime.now().toUtc().toIso8601String(),
    );

    final report = await engine.run();

    expect(report.state, SyncState.syncing);
    expect(remote.upserted, isEmpty, reason: 'nothing runs while locked');
    expect(
      await db.settingsDao.value(SettingsKeys.syncLockedAt),
      isNotNull,
      reason: 'a skipped pass must not release the other pass lock',
    );
  });

  test('a stale lock from a killed pass does not block sync', () async {
    await transactions.add(txInput('Queued'));
    await db.settingsDao.setValue(
      SettingsKeys.syncLockedAt,
      DateTime.now()
          .subtract(SyncEngine.lockTimeout + const Duration(minutes: 1))
          .toUtc()
          .toIso8601String(),
    );

    final report = await engine.run();

    expect(report.state, SyncState.synced);
    expect(remote.upserted, isNotEmpty);
    expect(await db.settingsDao.value(SettingsKeys.syncLockedAt), isNull);
  });

  test('first pass after upgrading pulls everything once', () async {
    final missed = cloudRow(
      id: '00000000-0000-4000-8000-0000000000aa',
      note: 'Created offline on another phone',
      amountCents: 700,
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    remote.setRows('transactions', [missed]);
    // An older build already synced past the missed row's device timestamp.
    await db.settingsDao.setValue(
      SettingsKeys.lastSyncAt,
      DateTime.utc(2026, 6, 1).toIso8601String(),
    );

    await engine.run();

    expect(await transactions.find(missed['id'] as String), isNotNull);
    expect(await db.settingsDao.value(SettingsKeys.fullRepullDone), 'true');

    remote.fetchedSince.clear();
    await engine.run();
    expect(
      remote.fetchedSince['transactions'],
      isNotNull,
      reason: 'later passes are incremental again',
    );
  });
}
