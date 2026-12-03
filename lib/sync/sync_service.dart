import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/accounts.dart';

import 'package:expense_manager/core/constants/categories.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/sync/sync_record.dart';

enum SyncState { localOnly, offline, syncing, synced, failed }

class SyncReport {
  const SyncReport({
    required this.state,
    this.pushed = 0,
    this.pulled = 0,
    this.conflicts = 0,
    this.requeued = 0,
    this.error,
  });

  final SyncState state;
  final int pushed;
  final int pulled;
  final int conflicts;

  /// New outbox rows created while merging cloud rows. A restore that beats a
  /// stale tombstone is re-queued here; the caller must run another pass or the
  /// tombstone would remain in the cloud until an unrelated sync happened.
  final int requeued;
  final String? error;
}

/// Push-then-pull engine (with a merge-first pull when edits are pending). All work happens off the UI path: providers expose
/// local data immediately, and this engine only refreshes them when finished.
class SyncEngine {
  SyncEngine(this.db, this.remote, {this.onLocalDataChanged});

  final AppDatabase db;
  final SupabaseDataSource remote;

  /// Called after each pass so providers can seed defaults, even when the
  /// cloud returned no rows. [rowsChanged] is false when the pass only
  /// uploaded: the UI then has nothing new to show and must not reload.
  final Future<void> Function({required bool rowsChanged})? onLocalDataChanged;
  final ConflictResolver _resolver = const ConflictResolver();

  Future<bool> get hasInternet async {
    final results = await Connectivity().checkConnectivity().timeout(
      const Duration(seconds: 5),
      onTimeout: () => <ConnectivityResult>[ConnectivityResult.none],
    );
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// A lock older than this belongs to a pass that crashed or was killed.
  static const lockTimeout = Duration(minutes: 5);

  Future<SyncReport> run({bool force = false}) async {
    if (!await hasInternet) {
      // Still settle local state: an account switch may be waiting for its
      // first seed, which does not need the network.
      await onLocalDataChanged?.call(rowsChanged: false);
      return const SyncReport(state: SyncState.offline);
    }
    // Another pass (the app's, or the background job's) is still running.
    if (!await _tryLock()) return const SyncReport(state: SyncState.syncing);
    try {
      return await _runLocked();
    } finally {
      await db.settingsDao.remove(SettingsKeys.syncLockedAt);
    }
  }

  Future<bool> _tryLock() => db.transaction(() async {
    final held = DateTime.tryParse(
      await db.settingsDao.value(SettingsKeys.syncLockedAt) ?? '',
    );
    if (held != null && DateTime.now().difference(held) < lockTimeout) {
      return false;
    }
    await db.settingsDao.setValue(
      SettingsKeys.syncLockedAt,
      DateTime.now().toUtc().toIso8601String(),
    );
    return true;
  });

  Future<SyncReport> _runLocked() async {
    // One full pull after upgrading recovers rows the old server trigger
    // stamped with device time, which incremental pulls had skipped.
    if (await db.settingsDao.value(SettingsKeys.fullRepullDone) == null) {
      await db.settingsDao.remove(SettingsKeys.lastSyncAt);
      await db.settingsDao.setValue(SettingsKeys.fullRepullDone, 'true');
    }
    try {
      // Uploads send whole rows. A pending edit to a row the cloud already
      // has must first merge in fields other devices changed, or pushing it
      // would overwrite them. Creates are new to the cloud, so they skip this.
      var (prePulled, preConflicts, preRequeued, preChanged) = (0, 0, 0, 0);
      final queue = await db.syncQueueDao.all();
      if (queue.any((item) => item.operation != 'create')) {
        final (pulled, conflicts, watermark, requeued, changed) = await _pull();
        (prePulled, preConflicts, preRequeued, preChanged) = (
          pulled,
          conflicts,
          requeued,
          changed,
        );
        await _saveWatermark(watermark);
      }
      final (pushed, failed) = await _push();
      // A failed upload must not prevent downloading changes from the cloud
      // or stop later queued records from being uploaded.
      final (pulled, conflicts, remoteWatermark, requeued, changed) =
          await _pull();
      // Refresh on every pass, not only when rows were pulled: an empty cloud
      // account still needs its local defaults seeded after an owner switch.
      await onLocalDataChanged?.call(rowsChanged: changed + preChanged > 0);
      await _saveWatermark(remoteWatermark);
      return SyncReport(
        state: failed > 0 ? SyncState.failed : SyncState.synced,
        pushed: pushed,
        pulled: pulled + prePulled,
        conflicts: conflicts + preConflicts,
        requeued: requeued + preRequeued,
        error: failed > 0
            ? '$failed local change(s) could not be uploaded and will be retried'
            : null,
      );
    } catch (error) {
      return SyncReport(state: SyncState.failed, error: error.toString());
    }
  }

  /// The cloud trigger owns `updated_at`. Advancing the watermark from the
  /// device clock can skip other devices' changes when this clock is ahead;
  /// keep the previous value when a pull returned no rows.
  Future<void> _saveWatermark(DateTime? watermark) async {
    if (watermark == null) return;
    await db.settingsDao.setValue(
      SettingsKeys.lastSyncAt,
      watermark.toUtc().toIso8601String(),
    );
  }

  /// Returns `(pushed, failed)`. Failures are recorded against the queue row
  /// and the local record, but never abort the remaining batch.
  Future<(int, int)> _push() async {
    final queue = await db.syncQueueDao.all();
    var pushed = 0;
    var failed = 0;
    for (final item in queue) {
      try {
        final spec = entitySpecs.firstWhere(
          (s) => s.entity == item.entity,
          orElse: () => entitySpecs.first,
        );
        final record = await _findById(spec, item.entityId);
        if (record == null) {
          await db.syncQueueDao.dequeue(item.id);
          continue;
        }
        await remote.upsert(spec.table, record.toWire());
        await db.transaction(() async {
          // The user may have edited or deleted this row while the upload was
          // in flight; that write reused this outbox entry. Writing the
          // uploaded copy back would revert the edit and drop it from the
          // outbox, so leave a changed row pending for the next pass.
          final current = await _findById(spec, item.entityId);
          if (current == null || !_sameRecord(spec, current, record)) return;
          await _upsert(
            record.copyWith(
              syncStatus: SyncStatus.synced,
              baseSnapshot: jsonEncode(_normalize(spec, record.data)),
              baseUpdatedAt: record.updatedAt,
              updatedAt: DateTime.now(),
            ),
          );
          await db.syncQueueDao.dequeue(item.id);
        });
        pushed++;
      } catch (error) {
        failed++;
        await db.syncQueueDao.recordFailure(item.id, error.toString());
        final spec = entitySpecs.firstWhere(
          (s) => s.entity == item.entity,
          orElse: () => entitySpecs.first,
        );
        final record = await _findById(spec, item.entityId);
        if (record != null) {
          await _upsert(record.copyWith(syncStatus: SyncStatus.failed));
        }
        // Keep the outbox entry so the next run retries this record.
      }
    }
    return (pushed, failed);
  }

  /// Returns `(pulled, conflicts, maxRemoteUpdatedAt, requeued, changed)`.
  /// `changed` counts only rows whose visible data differs from what this
  /// device already had: the echo of a row it just uploaded is not a change.
  /// The watermark comes from cloud rows rather than the device clock so a
  /// skewed clock cannot skip changes made by another device.
  Future<(int, int, DateTime?, int, int)> _pull() async {
    final since = await db.settingsDao.value(SettingsKeys.lastSyncAt);
    final sinceDate = since == null ? null : DateTime.tryParse(since);
    var pulled = 0;
    var conflicts = 0;
    var requeued = 0;
    var changed = 0;
    DateTime? watermark;
    final remoteIds = <String, Set<String>>{};

    for (final spec in entitySpecs) {
      final seen = remoteIds.putIfAbsent(spec.entity, () => <String>{});
      var offset = 0;
      while (true) {
        final rows = await remote.fetchSince(
          spec.table,
          sinceDate,
          offset: offset,
        );
        for (final row in rows) {
          final incoming = normalizeWire(spec, row);
          seen.add(incoming.id);
          if (watermark == null || incoming.updatedAt.isAfter(watermark)) {
            watermark = incoming.updatedAt;
          }
          final local = await _findById(spec, incoming.id);
          if (local == null) {
            await _upsert(
              incoming.copyWith(
                syncStatus: SyncStatus.synced,
                baseSnapshot: jsonEncode(_normalize(spec, incoming.data)),
              ),
            );
            pulled++;
            changed++;
            continue;
          }

          final base = AppUtils.decodeMap(local.baseSnapshot);
          final localData = _normalize(spec, local.data);
          final remoteData = _normalize(spec, incoming.data);
          final localRevisions = ConflictResolver.parseRevisions(
            local.fieldRevisions,
          );
          final remoteRevisions = ConflictResolver.parseRevisions(
            incoming.fieldRevisions,
          );
          final revisions = _mergeRevisions(localRevisions, remoteRevisions);
          final outcome = _resolver.resolve(
            base: base,
            local: localData,
            remote: remoteData,
            localRevisions: localRevisions,
            remoteRevisions: remoteRevisions,
            fields: spec.fields.map((f) => f.name).toSet(),
          );
          conflicts += outcome.conflictingFields.length;
          final merged = _normalize(spec, outcome.merged);
          final staysDeleted = _resolver.shouldStayDeleted(
            localDeleted: local.isDeleted,
            remoteDeleted: incoming.isDeleted,
            localDeletedRevision: localRevisions['deletedAt'],
            remoteDeletedRevision: remoteRevisions['deletedAt'],
          );
          final wasPending = local.syncStatus.isPending;
          // A synced row can still hold a local-only field when a remote
          // full-row upsert overwrote it before this device pulled. Merge it
          // back locally and re-upload so the cloud converges too.
          final restoredAgainstTombstone = !staysDeleted && incoming.isDeleted;
          final needsRepush =
              !wasPending &&
              (!_sameData(merged, remoteData) || restoredAgainstTombstone);
          final status = wasPending || needsRepush
              ? staysDeleted
                    ? SyncStatus.pendingDelete
                    : local.syncStatus == SyncStatus.pendingCreate
                    ? SyncStatus.pendingCreate
                    : SyncStatus.pendingUpdate
              : SyncStatus.synced;
          final mergedRecord = local.copyWith(
            data: merged,
            deletedAt: staysDeleted
                ? (local.deletedAt ?? incoming.deletedAt ?? DateTime.now())
                : null,
            syncStatus: status,
            baseSnapshot: jsonEncode(remoteData),
            fieldRevisions: ConflictResolver.encodeRevisions(revisions),
            baseUpdatedAt: incoming.updatedAt,
            updatedAt: local.updatedAt.isAfter(incoming.updatedAt)
                ? local.updatedAt
                : incoming.updatedAt,
          );
          await _upsert(mergedRecord);
          if (!_sameData(merged, localData) ||
              staysDeleted != local.isDeleted) {
            changed++;
          }
          if (wasPending || needsRepush) {
            final operation = staysDeleted
                ? 'delete'
                : status == SyncStatus.pendingCreate
                ? 'create'
                : 'update';
            await db.syncQueueDao.enqueue(
              entity: spec.entity,
              entityId: local.id,
              operation: operation,
            );
            requeued++;
          }
          pulled++;
        }
        if (rows.length < SupabaseDataSource.pageSize) break;
        offset += SupabaseDataSource.pageSize;
      }
    }
    // Only a full pull has a complete view of which defaults exist remotely.
    // An incremental pull sees changed rows only and would otherwise re-queue
    // every unchanged default on every sync.
    if (sinceDate == null) {
      requeued += await _queueMissingDefaults(remoteIds);
    }
    return (pulled, conflicts, watermark, requeued, changed);
  }

  static bool _sameData(Map<String, dynamic> a, Map<String, dynamic> b) =>
      jsonEncode(a) == jsonEncode(b);

  /// Compares content, not `updatedAt`: Drift stores timestamps in whole
  /// seconds, so an edit within the same second keeps the same value.
  static bool _sameRecord(EntitySpec spec, SyncRecord a, SyncRecord b) =>
      a.deletedAt == b.deletedAt &&
      _sameData(_normalize(spec, a.data), _normalize(spec, b.data));

  static Map<String, FieldRevision> _mergeRevisions(
    Map<String, FieldRevision> local,
    Map<String, FieldRevision> remote,
  ) {
    final merged = <String, FieldRevision>{...remote};
    for (final entry in local.entries) {
      final existing = merged[entry.key];
      if (existing == null ||
          ConflictResolver.isNewerRevision(entry.value, existing)) {
        merged[entry.key] = entry.value;
      }
    }
    return merged;
  }

  /// Pristine defaults are seeded as `synced` so the first pull can apply any
  /// cloud customisation. After a full pull, any locally present built-in row
  /// the cloud lacks is queued. Candidates include legacy and owner-scoped
  /// ids, but only rows that exist locally are considered: owner-scoped ids
  /// keep a second account from colliding with another owner's cloud rows.
  Future<int> _queueMissingDefaults(Map<String, Set<String>> remoteIds) async {
    var queued = 0;
    final owner = await db.settingsDao.value(SettingsKeys.userId) ?? 'local';
    final accountIds = defaultAccountIds.union(defaultAccountIdsFor(owner));
    for (final id in accountIds) {
      if (remoteIds['accounts']?.contains(id) ?? false) continue;
      final row = await db.accountsDao.findById(id);
      if (row == null ||
          row.deletedAt != null ||
          row.syncStatus != SyncStatus.synced.name) {
        continue;
      }
      await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(syncStatus: const Value('pendingCreate')),
      );
      await db.syncQueueDao.enqueue(
        entity: 'accounts',
        entityId: id,
        operation: 'create',
      );
      queued++;
    }
    final categoryIds = defaultCategoryIds.union(defaultCategoryIdsFor(owner));
    for (final id in categoryIds) {
      if (remoteIds['categories']?.contains(id) ?? false) continue;
      final row = await db.categoriesDao.findById(id);
      if (row == null ||
          row.deletedAt != null ||
          row.syncStatus != SyncStatus.synced.name) {
        continue;
      }
      await (db.update(db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(syncStatus: const Value('pendingCreate')),
      );
      await db.syncQueueDao.enqueue(
        entity: 'categories',
        entityId: id,
        operation: 'create',
      );
      queued++;
    }
    return queued;
  }

  static SyncRecord normalizeWire(EntitySpec spec, Map<String, dynamic> wire) {
    final record = SyncRecord.fromWire(spec, wire);
    return record.copyWith(data: _normalize(spec, record.data));
  }

  static Map<String, dynamic> _normalize(
    EntitySpec spec,
    Map<String, dynamic> data,
  ) {
    final result = <String, dynamic>{};
    for (final field in spec.fields) {
      final value = data[field.name];
      result[field.name] = field.kind == FieldKind.date && value is DateTime
          ? value.toUtc().toIso8601String()
          : value;
    }
    return result;
  }

  Future<SyncRecord?> _findById(EntitySpec spec, String id) async {
    switch (spec.entity) {
      case 'transactions':
        final row = await db.transactionsDao.findById(id);
        if (row == null) return null;
        return SyncRecord(
          entity: spec.entity,
          id: row.id,
          userId: row.userId,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          deletedAt: row.deletedAt,
          syncStatus: SyncStatusX.fromWire(row.syncStatus),
          baseSnapshot: row.baseSnapshot,
          fieldRevisions: row.fieldRevisions,
          baseUpdatedAt: row.baseUpdatedAt,
          data: {
            'amountCents': row.amountCents,
            'type': row.type,
            'categoryId': row.categoryId,
            'accountId': row.accountId,
            'note': row.note,
            'occurredAt': row.occurredAt,
            'attachmentPath': row.attachmentPath,
            'isRecurring': row.isRecurring,
            'recurringRuleId': row.recurringRuleId,
          },
        );
      case 'accounts':
        final row = await db.accountsDao.findById(id);
        if (row == null) return null;
        return SyncRecord(
          entity: spec.entity,
          id: row.id,
          userId: row.userId,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          deletedAt: row.deletedAt,
          syncStatus: SyncStatusX.fromWire(row.syncStatus),
          baseSnapshot: row.baseSnapshot,
          fieldRevisions: row.fieldRevisions,
          baseUpdatedAt: row.baseUpdatedAt,
          data: {
            'name': row.name,
            'type': row.type,
            'currencyCode': row.currencyCode,
            'isDefault': row.isDefault,
            'colorValue': row.colorValue,
            'note': row.note,
          },
        );
      case 'categories':
        final row = await db.categoriesDao.findById(id);
        if (row == null) return null;
        return SyncRecord(
          entity: spec.entity,
          id: row.id,
          userId: row.userId,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          deletedAt: row.deletedAt,
          syncStatus: SyncStatusX.fromWire(row.syncStatus),
          baseSnapshot: row.baseSnapshot,
          fieldRevisions: row.fieldRevisions,
          baseUpdatedAt: row.baseUpdatedAt,
          data: {
            'name': row.name,
            'type': row.type,
            'iconName': row.iconName,
            'colorValue': row.colorValue,
            'archived': row.archived,
            'isCustom': row.isCustom,
            'sortOrder': row.sortOrder,
          },
        );
      case 'budgets':
        final budget = await (db.select(
          db.budgets,
        )..where((b) => b.id.equals(id))).getSingleOrNull();
        return budget == null
            ? null
            : SyncRecord(
                entity: spec.entity,
                id: budget.id,
                userId: budget.userId,
                createdAt: budget.createdAt,
                updatedAt: budget.updatedAt,
                deletedAt: budget.deletedAt,
                syncStatus: SyncStatusX.fromWire(budget.syncStatus),
                baseSnapshot: budget.baseSnapshot,
                fieldRevisions: budget.fieldRevisions,
                baseUpdatedAt: budget.baseUpdatedAt,
                data: {
                  'monthKey': budget.monthKey,
                  'amountCents': budget.amountCents,
                },
              );
      case 'categoryBudgets':
        final row = await (db.select(
          db.categoryBudgets,
        )..where((b) => b.id.equals(id))).getSingleOrNull();
        return row == null
            ? null
            : SyncRecord(
                entity: spec.entity,
                id: row.id,
                userId: row.userId,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt,
                deletedAt: row.deletedAt,
                syncStatus: SyncStatusX.fromWire(row.syncStatus),
                baseSnapshot: row.baseSnapshot,
                fieldRevisions: row.fieldRevisions,
                baseUpdatedAt: row.baseUpdatedAt,
                data: {
                  'monthKey': row.monthKey,
                  'categoryId': row.categoryId,
                  'amountCents': row.amountCents,
                },
              );
      case 'goals':
        final row = await (db.select(
          db.goals,
        )..where((g) => g.id.equals(id))).getSingleOrNull();
        return row == null
            ? null
            : SyncRecord(
                entity: spec.entity,
                id: row.id,
                userId: row.userId,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt,
                deletedAt: row.deletedAt,
                syncStatus: SyncStatusX.fromWire(row.syncStatus),
                baseSnapshot: row.baseSnapshot,
                fieldRevisions: row.fieldRevisions,
                baseUpdatedAt: row.baseUpdatedAt,
                data: {
                  'name': row.name,
                  'targetCents': row.targetCents,
                  'savedCents': row.savedCents,
                  'targetDate': row.targetDate,
                  'iconName': row.iconName,
                },
              );
      case 'recurringRules':
        final row = await db.recurringDao.findById(id);
        if (row == null) return null;
        return SyncRecord(
          entity: spec.entity,
          id: row.id,
          userId: row.userId,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          deletedAt: row.deletedAt,
          syncStatus: SyncStatusX.fromWire(row.syncStatus),
          baseSnapshot: row.baseSnapshot,
          fieldRevisions: row.fieldRevisions,
          baseUpdatedAt: row.baseUpdatedAt,
          data: {
            'name': row.name,
            'type': row.type,
            'amountCents': row.amountCents,
            'categoryId': row.categoryId,
            'accountId': row.accountId,
            'note': row.note,
            'frequency': row.frequency,
            'nextRunDate': row.nextRunDate,
            'lastCreatedAt': row.lastCreatedAt,
            'isActive': row.isActive,
          },
        );
      default:
        return null;
    }
  }

  Future<void> _upsert(SyncRecord record) async {
    final d = record.data;
    DateTime? date(String key) => DateTime.tryParse(d[key]?.toString() ?? '');
    int integer(String key) => d[key] is num ? (d[key] as num).toInt() : 0;
    String text(String key) => (d[key] ?? '').toString();
    bool flag(String key) => d[key] == true || d[key] == 'true';

    switch (record.entity) {
      case 'transactions':
        await db.transactionsDao.upsert(
          TransactionsCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            accountId: Value(text('accountId')),
            categoryId: Value(text('categoryId')),
            type: Value(text('type')),
            amountCents: Value(integer('amountCents')),
            note: Value(text('note')),
            occurredAt: Value(date('occurredAt') ?? DateTime.now()),
            attachmentPath: Value(d['attachmentPath'] as String?),
            isRecurring: Value(flag('isRecurring')),
            recurringRuleId: Value(d['recurringRuleId'] as String?),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'accounts':
        await db.accountsDao.upsert(
          AccountsCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            name: Value(text('name')),
            type: Value(text('type')),
            currencyCode: Value(text('currencyCode')),
            isDefault: Value(flag('isDefault')),
            colorValue: Value(d['colorValue'] as int?),
            note: Value(text('note')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'categories':
        await db.categoriesDao.upsert(
          CategoriesCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            name: Value(text('name')),
            type: Value(text('type')),
            iconName: Value(text('iconName')),
            colorValue: Value(d['colorValue'] as int?),
            archived: Value(flag('archived')),
            isCustom: Value(flag('isCustom')),
            sortOrder: Value(integer('sortOrder')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'budgets':
        await db.budgetsDao.upsertBudget(
          BudgetsCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            monthKey: Value(text('monthKey')),
            amountCents: Value(integer('amountCents')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'categoryBudgets':
        await db.budgetsDao.upsertCategoryBudget(
          CategoryBudgetsCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            monthKey: Value(text('monthKey')),
            categoryId: Value(text('categoryId')),
            amountCents: Value(integer('amountCents')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'goals':
        await db.goalsDao.upsert(
          GoalsCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            name: Value(text('name')),
            targetCents: Value(integer('targetCents')),
            savedCents: Value(integer('savedCents')),
            targetDate: Value(date('targetDate')),
            iconName: Value(text('iconName')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
      case 'recurringRules':
        await db.recurringDao.upsert(
          RecurringRulesCompanion(
            id: Value(record.id),
            userId: Value(record.userId),
            name: Value(text('name')),
            type: Value(text('type')),
            amountCents: Value(integer('amountCents')),
            categoryId: Value(text('categoryId')),
            accountId: Value(text('accountId')),
            note: Value(text('note')),
            frequency: Value(text('frequency')),
            nextRunDate: Value(date('nextRunDate') ?? DateTime.now()),
            lastCreatedAt: Value(date('lastCreatedAt')),
            isActive: Value(flag('isActive')),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            deletedAt: Value(record.deletedAt),
            syncStatus: Value(record.syncStatus.wireValue),
            baseSnapshot: Value(record.baseSnapshot),
            fieldRevisions: Value(record.fieldRevisions),
            baseUpdatedAt: Value(record.baseUpdatedAt),
          ),
        );
    }
  }
}
