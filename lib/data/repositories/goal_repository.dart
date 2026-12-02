import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/sync/sync_queue.dart';

class GoalRepository {
  GoalRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  Stream<List<Goal>> watchAll() => db.goalsDao.watchAll();

  Future<List<Goal>> all() => db.goalsDao.all();

  Future<Goal?> find(String id) async {
    for (final row in await all()) {
      if (row.id == id) return row;
    }
    return null;
  }

  /// Creates the goal when [id] is null or unknown, otherwise updates it.
  Future<void> save({
    String? id,
    required String name,
    required int targetCents,
    int savedCents = 0,
    DateTime? targetDate,
    String iconName = 'savings',
  }) async {
    final row = id == null ? null : await find(id);
    if (row == null) {
      await add(
        name: name,
        targetCents: targetCents,
        savedCents: savedCents,
        targetDate: targetDate,
        iconName: iconName,
      );
      return;
    }
    await update(
      row,
      name: name,
      targetCents: targetCents,
      savedCents: savedCents,
      targetDate: targetDate,
      iconName: iconName,
    );
  }

  Future<void> contribute(String id, int deltaCents) async {
    final row = await find(id);
    if (row != null) await addContribution(row, deltaCents);
  }

  Future<void> delete(String id) async {
    final row = await find(id);
    if (row != null) await softDelete(row);
  }

  Future<String> add({
    required String name,
    required int targetCents,
    int savedCents = 0,
    DateTime? targetDate,
    String iconName = 'savings',
  }) async {
    final now = DateTime.now();
    final id = AppUtils.newId();
    final fields = {
      'name': name,
      'targetCents': targetCents,
      'savedCents': savedCents,
      'targetDate': targetDate?.toUtc().toIso8601String(),
      'iconName': iconName,
    };
    await db.goalsDao.upsert(
      GoalsCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        name: Value(name),
        targetCents: Value(targetCents),
        savedCents: Value(savedCents),
        targetDate: Value(targetDate),
        iconName: Value(iconName),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.pendingCreate.name),
        baseSnapshot: const Value('{}'),
        fieldRevisions: Value(sync.revisionsForCreate(fields, now)),
        baseUpdatedAt: const Value(null),
      ),
    );
    await sync.enqueue('goals', id, 'create');
    return id;
  }

  Future<void> update(
    Goal goal, {
    required String name,
    required int targetCents,
    required int savedCents,
    required DateTime? targetDate,
    required String iconName,
  }) async {
    final now = DateTime.now();
    final changed = ConflictResolver.changedFields(
      sync.baseOf(goal.baseSnapshot),
      {
        'name': name,
        'targetCents': targetCents,
        'savedCents': savedCents,
        'targetDate': targetDate?.toUtc().toIso8601String(),
        'iconName': iconName,
      },
    );
    await db.goalsDao.upsert(
      GoalsCompanion(
        id: Value(goal.id),
        userId: Value(goal.userId),
        name: Value(name),
        targetCents: Value(targetCents),
        savedCents: Value(savedCents),
        targetDate: Value(targetDate),
        iconName: Value(iconName),
        createdAt: Value(goal.createdAt),
        updatedAt: Value(now),
        deletedAt: Value(goal.deletedAt),
        syncStatus: Value(
          goal.syncStatus == SyncStatus.pendingCreate.name
              ? SyncStatus.pendingCreate.name
              : SyncStatus.pendingUpdate.name,
        ),
        baseSnapshot: Value(goal.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(goal.fieldRevisions, changed, now),
        ),
        baseUpdatedAt: Value(goal.baseUpdatedAt),
      ),
    );
    await sync.enqueue('goals', goal.id, 'update');
  }

  Future<void> addContribution(Goal goal, int deltaCents) => update(
    goal,
    name: goal.name,
    targetCents: goal.targetCents,
    savedCents: goal.savedCents + deltaCents,
    targetDate: goal.targetDate,
    iconName: goal.iconName,
  );

  Future<void> softDelete(Goal goal) async {
    await db.goalsDao.upsert(
      GoalsCompanion(
        id: Value(goal.id),
        userId: Value(goal.userId),
        name: Value(goal.name),
        targetCents: Value(goal.targetCents),
        savedCents: Value(goal.savedCents),
        targetDate: Value(goal.targetDate),
        iconName: Value(goal.iconName),
        createdAt: Value(goal.createdAt),
        updatedAt: Value(DateTime.now()),
        deletedAt: Value(DateTime.now()),
        syncStatus: Value(SyncStatus.pendingDelete.name),
        baseSnapshot: Value(goal.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(goal.fieldRevisions, {'deletedAt'}),
        ),
        baseUpdatedAt: Value(goal.baseUpdatedAt),
      ),
    );
    await sync.enqueue('goals', goal.id, 'delete');
  }
}
