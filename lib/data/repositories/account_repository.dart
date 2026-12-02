import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/accounts.dart';

import 'package:expense_manager/core/constants/currencies.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/sync/sync_queue.dart';

class AccountRepository {
  AccountRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  Stream<List<Account>> watchAll() => db.accountsDao.watchAll();

  Future<List<Account>> all() => db.accountsDao.all();

  Future<Account?> find(String id) => db.accountsDao.findById(id);

  /// Includes soft-deleted rows: old transactions still need their currency.
  Future<List<Account>> allIncludingDeleted() =>
      db.accountsDao.allIncludingDeleted();

  /// Creates the account when [id] is null or unknown, otherwise updates it.
  Future<void> save({
    String? id,
    required String name,
    required AccountType type,
    required String currencyCode,
    int? colorValue,
    String note = '',
    bool isDefault = false,
  }) async {
    final existing = id == null ? null : await find(id);
    if (existing == null) {
      await add(
        name: name,
        type: type,
        currencyCode: currencyCode,
        colorValue: colorValue,
        note: note,
        isDefault: isDefault,
      );
      return;
    }
    await update(
      existing,
      name: name,
      type: type,
      currencyCode: currencyCode,
      colorValue: colorValue,
      note: note,
      isDefault: isDefault,
    );
  }

  Future<void> delete(String id) async {
    final row = await find(id);
    if (row != null) await softDelete(row);
  }

  Future<String> add({
    required String name,
    required AccountType type,
    String currencyCode = defaultCurrency,
    int? colorValue,
    String note = '',
    bool isDefault = false,
    String? id,
    bool queueForSync = true,
  }) async {
    final now = DateTime.now();
    id ??= AppUtils.newId();
    final fields = {
      'name': name,
      'type': type.name,
      'currencyCode': currencyCode,
      'isDefault': isDefault,
      'colorValue': colorValue,
      'note': note,
    };
    await db.accountsDao.upsert(
      AccountsCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        name: Value(name),
        type: Value(type.name),
        currencyCode: Value(currencyCode),
        isDefault: Value(isDefault),
        colorValue: Value(colorValue),
        note: Value(note),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(
          queueForSync ? SyncStatus.pendingCreate.name : SyncStatus.synced.name,
        ),
        baseSnapshot: Value(queueForSync ? '{}' : jsonEncode(fields)),
        fieldRevisions: Value(
          queueForSync ? sync.revisionsForCreate(fields, now) : '{}',
        ),
        baseUpdatedAt: const Value(null),
      ),
    );
    if (queueForSync) await sync.enqueue('accounts', id, 'create');
    return id;
  }

  Future<void> update(
    Account account, {
    required String name,
    required AccountType type,
    required String currencyCode,
    int? colorValue,
    required String note,
    required bool isDefault,
  }) async {
    final now = DateTime.now();
    final changed = ConflictResolver.changedFields(
      sync.baseOf(account.baseSnapshot),
      {
        'name': name,
        'type': type.name,
        'currencyCode': currencyCode,
        'isDefault': isDefault,
        'colorValue': colorValue,
        'note': note,
      },
    );
    await db.accountsDao.upsert(
      AccountsCompanion(
        id: Value(account.id),
        userId: Value(account.userId),
        name: Value(name),
        type: Value(type.name),
        currencyCode: Value(currencyCode),
        isDefault: Value(isDefault),
        colorValue: Value(colorValue),
        note: Value(note),
        createdAt: Value(account.createdAt),
        updatedAt: Value(now),
        deletedAt: Value(account.deletedAt),
        syncStatus: Value(
          account.syncStatus == SyncStatus.pendingCreate.name
              ? SyncStatus.pendingCreate.name
              : SyncStatus.pendingUpdate.name,
        ),
        baseSnapshot: Value(account.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(account.fieldRevisions, changed, now),
        ),
        baseUpdatedAt: Value(account.baseUpdatedAt),
      ),
    );
    await sync.enqueue('accounts', account.id, 'update');
  }

  Future<void> softDelete(Account account) async {
    await db.accountsDao.upsert(
      AccountsCompanion(
        id: Value(account.id),
        userId: Value(account.userId),
        name: Value(account.name),
        type: Value(account.type),
        currencyCode: Value(account.currencyCode),
        isDefault: Value(account.isDefault),
        colorValue: Value(account.colorValue),
        note: Value(account.note),
        createdAt: Value(account.createdAt),
        updatedAt: Value(DateTime.now()),
        deletedAt: Value(DateTime.now()),
        syncStatus: Value(SyncStatus.pendingDelete.name),
        baseSnapshot: Value(account.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(account.fieldRevisions, {'deletedAt'}),
        ),
        baseUpdatedAt: Value(account.baseUpdatedAt),
      ),
    );
    await sync.enqueue('accounts', account.id, 'delete');
  }

  Map<String, dynamic> _defaultFields({
    required String name,
    required AccountType type,
    required bool isDefault,
  }) => {
    'name': name,
    'type': type.name,
    'currencyCode': defaultCurrency,
    'isDefault': isDefault,
    'colorValue': null,
    'note': '',
  };

  /// Built-in accounts use deterministic ids so another device for the same
  /// owner merges customised defaults instead of creating another set. Cloud
  /// ids are owner-scoped because they are globally unique and RLS forbids
  /// updating another account's row. Rows a user created keep random ids.
  ///
  /// A legacy unscoped row is kept for an already-installed owner; a fresh
  /// cloud owner gets an owner-scoped id. Defaults start as `synced` with no
  /// provenance: a fresh device pulls customised defaults before pushing. The
  /// sync engine queues any local default the cloud does not have.
  Future<void> seedDefaults({bool queueForSync = false}) async {
    final existing = {for (final row in await all()) row.id: row};
    final userId = await sync.userId();
    for (final spec in defaultAccountSpecs) {
      final scopedId = defaultAccountIdFor(userId, spec.name);
      final legacyId = AppUtils.stableId('default-account:${spec.name}');
      final row = existing[scopedId] ?? existing[legacyId];
      final id = row?.id ?? scopedId;
      final fields = _defaultFields(
        name: spec.name,
        type: spec.type,
        isDefault: spec.isDefault,
      );
      if (row == null) {
        await add(
          id: id,
          name: spec.name,
          type: spec.type,
          isDefault: spec.isDefault,
          queueForSync: queueForSync,
        );
        continue;
      }
      final unchanged =
          row.name == spec.name &&
          row.type == spec.type.name &&
          row.currencyCode == defaultCurrency &&
          row.colorValue == null &&
          row.note.isEmpty &&
          row.isDefault == spec.isDefault &&
          row.deletedAt == null &&
          row.userId == userId;
      // A customized default (including one pulled from the cloud) belongs to
      // the user/account now. Re-seeding it here would overwrite that edit on
      // every launch, so only pristine legacy rows are normalised below.
      if (!unchanged) continue;
      if (row.syncStatus == SyncStatus.synced.name &&
          row.fieldRevisions.isEmpty &&
          row.baseSnapshot == jsonEncode(fields)) {
        continue;
      }
      await db.accountsDao.upsert(
        AccountsCompanion(
          id: Value(id),
          userId: Value(userId),
          name: Value(spec.name),
          type: Value(spec.type.name),
          currencyCode: Value(defaultCurrency),
          isDefault: Value(spec.isDefault),
          colorValue: const Value(null),
          note: const Value(''),
          createdAt: Value(row.createdAt),
          updatedAt: Value(row.updatedAt),
          deletedAt: const Value(null),
          syncStatus: const Value('synced'),
          baseSnapshot: Value(jsonEncode(fields)),
          fieldRevisions: const Value('{}'),
          baseUpdatedAt: Value(row.baseUpdatedAt),
        ),
      );
      await db.syncQueueDao.dequeueEntity('accounts', id);
    }
  }
}
