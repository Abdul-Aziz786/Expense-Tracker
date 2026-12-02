import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/models/recurring_input.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/sync/sync_queue.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';

// Compatibility export for the input moved to the recurring domain feature.
export 'package:expense_manager/data/models/recurring_input.dart';

class RecurringRepository {
  RecurringRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  Stream<List<RecurringRule>> watchAll() => db.recurringDao.watchAll();

  Future<List<RecurringRule>> all() => db.recurringDao.all();

  Future<RecurringRule?> find(String id) async {
    for (final row in await all()) {
      if (row.id == id) return row;
    }
    return null;
  }

  Future<void> setActiveById(String id, bool active) async {
    final row = await find(id);
    if (row != null) await setActive(row, active);
  }

  Future<void> delete(String id) async {
    final row = await find(id);
    if (row != null) await softDelete(row);
  }

  Future<String> add(RecurringInput input) async {
    final now = DateTime.now();
    final id = AppUtils.newId();
    final fields = {
      'name': input.name,
      'type': input.type.name,
      'amountCents': input.amountCents,
      'categoryId': input.categoryId,
      'accountId': input.accountId,
      'note': input.note,
      'frequency': input.frequency.name,
      'nextRunDate': input.nextRunDate.toUtc().toIso8601String(),
      'isActive': true,
    };
    await db.recurringDao.upsert(
      RecurringRulesCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        name: Value(input.name),
        type: Value(input.type.name),
        amountCents: Value(input.amountCents),
        categoryId: Value(input.categoryId),
        accountId: Value(input.accountId),
        note: Value(input.note),
        frequency: Value(input.frequency.name),
        nextRunDate: Value(input.nextRunDate),
        lastCreatedAt: const Value(null),
        isActive: const Value(true),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.pendingCreate.name),
        baseSnapshot: const Value('{}'),
        fieldRevisions: Value(sync.revisionsForCreate(fields, now)),
        baseUpdatedAt: const Value(null),
      ),
    );
    await sync.enqueue('recurringRules', id, 'create');
    return id;
  }

  Future<void> setActive(RecurringRule rule, bool active) async {
    await db.recurringDao.upsert(
      RecurringRulesCompanion(
        id: Value(rule.id),
        userId: Value(rule.userId),
        name: Value(rule.name),
        type: Value(rule.type),
        amountCents: Value(rule.amountCents),
        categoryId: Value(rule.categoryId),
        accountId: Value(rule.accountId),
        note: Value(rule.note),
        frequency: Value(rule.frequency),
        nextRunDate: Value(rule.nextRunDate),
        lastCreatedAt: Value(rule.lastCreatedAt),
        isActive: Value(active),
        createdAt: Value(rule.createdAt),
        updatedAt: Value(DateTime.now()),
        deletedAt: Value(rule.deletedAt),
        syncStatus: Value(
          rule.syncStatus == SyncStatus.pendingCreate.name
              ? SyncStatus.pendingCreate.name
              : SyncStatus.pendingUpdate.name,
        ),
        baseSnapshot: Value(rule.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(rule.fieldRevisions, {'isActive'}),
        ),
        baseUpdatedAt: Value(rule.baseUpdatedAt),
      ),
    );
    await sync.enqueue('recurringRules', rule.id, 'update');
  }

  Future<void> softDelete(RecurringRule rule) async {
    await db.recurringDao.upsert(
      RecurringRulesCompanion(
        id: Value(rule.id),
        userId: Value(rule.userId),
        name: Value(rule.name),
        type: Value(rule.type),
        amountCents: Value(rule.amountCents),
        categoryId: Value(rule.categoryId),
        accountId: Value(rule.accountId),
        note: Value(rule.note),
        frequency: Value(rule.frequency),
        nextRunDate: Value(rule.nextRunDate),
        lastCreatedAt: Value(rule.lastCreatedAt),
        isActive: const Value(false),
        createdAt: Value(rule.createdAt),
        updatedAt: Value(DateTime.now()),
        deletedAt: Value(DateTime.now()),
        syncStatus: Value(SyncStatus.pendingDelete.name),
        baseSnapshot: Value(rule.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(rule.fieldRevisions, {'deletedAt'}),
        ),
        baseUpdatedAt: Value(rule.baseUpdatedAt),
      ),
    );
    await sync.enqueue('recurringRules', rule.id, 'delete');
  }

  /// Creates transactions for every due occurrence, then advances the rule.
  /// Idempotent: a rule never schedules the same occurrence twice.
  ///
  /// Each occurrence's id is derived from the rule and its due date, so two
  /// devices that both generate it offline sync to one row, and a crash before
  /// the schedule advances cannot create it again. The work runs in one
  /// database transaction so the rows and the advanced schedule land together.
  Future<int> generateDue(TransactionRepository transactions) =>
      db.transaction(() => _generateDue(transactions));

  static String occurrenceId(String ruleId, DateTime due) => AppUtils.stableId(
    'recurring-occurrence:$ruleId:${due.year}-${due.month}-${due.day}',
  );

  Future<int> _generateDue(TransactionRepository transactions) async {
    final now = DateTime.now();
    var created = 0;
    for (final rule in await all()) {
      if (!rule.isActive) continue;
      var next = rule.nextRunDate;
      while (!next.isAfter(now)) {
        final id = occurrenceId(rule.id, next);
        // Already generated here, pulled from another device, or deleted by
        // the user after generation: never recreate it.
        if (await transactions.find(id) != null) {
          next = advance(next, RecurrenceX.fromWire(rule.frequency));
          continue;
        }
        await transactions.add(
          id: id,
          TransactionInput(
            amountCents: rule.amountCents,
            type: TransactionTypeX.fromWire(rule.type),
            categoryId: rule.categoryId,
            accountId: rule.accountId,
            note: rule.note.isEmpty ? rule.name : rule.note,
            occurredAt: next,
            isRecurring: true,
            recurringRuleId: rule.id,
          ),
        );
        created++;
        next = advance(next, RecurrenceX.fromWire(rule.frequency));
      }
      if (next != rule.nextRunDate) {
        // Route the schedule advance through the same metadata as user edits:
        // every device must learn which occurrences were already generated.
        await db.recurringDao.upsert(
          RecurringRulesCompanion(
            id: Value(rule.id),
            userId: Value(rule.userId),
            name: Value(rule.name),
            type: Value(rule.type),
            amountCents: Value(rule.amountCents),
            categoryId: Value(rule.categoryId),
            accountId: Value(rule.accountId),
            note: Value(rule.note),
            frequency: Value(rule.frequency),
            nextRunDate: Value(next),
            lastCreatedAt: Value(now),
            isActive: Value(rule.isActive),
            createdAt: Value(rule.createdAt),
            updatedAt: Value(now),
            deletedAt: Value(rule.deletedAt),
            syncStatus: Value(
              rule.syncStatus == SyncStatus.pendingCreate.name
                  ? SyncStatus.pendingCreate.name
                  : SyncStatus.pendingUpdate.name,
            ),
            baseSnapshot: Value(rule.baseSnapshot),
            fieldRevisions: Value(
              sync.touchRevisions(rule.fieldRevisions, {
                'nextRunDate',
                'lastCreatedAt',
              }, now),
            ),
            baseUpdatedAt: Value(rule.baseUpdatedAt),
          ),
        );
        await sync.enqueue(
          'recurringRules',
          rule.id,
          rule.syncStatus == SyncStatus.pendingCreate.name
              ? 'create'
              : 'update',
        );
      }
    }
    return created;
  }

  static DateTime advance(DateTime date, Recurrence frequency) =>
      switch (frequency) {
        Recurrence.daily => date.add(const Duration(days: 1)),
        Recurrence.weekly => date.add(const Duration(days: 7)),
        Recurrence.monthly => () {
          // Clamp against the target month: Jan 31 -> Feb 28/29, not Mar 3.
          final target = DateTime(date.year, date.month + 1);
          return DateTime(
            target.year,
            target.month,
            AppUtils.clampInt(date.day, 1, AppUtils.daysInMonth(target)),
          );
        }(),
        Recurrence.yearly => DateTime(date.year + 1, date.month, date.day),
      };
}
