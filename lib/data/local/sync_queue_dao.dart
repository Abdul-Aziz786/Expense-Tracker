import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/sync_queue_table.dart';

part 'sync_queue_dao.g.dart';

@DriftAccessor(tables: [SyncQueue])
class SyncQueueDao extends DatabaseAccessor<AppDatabase>
    with _$SyncQueueDaoMixin {
  SyncQueueDao(super.db);

  Future<List<SyncQueueData>> all() => select(syncQueue).get();

  Stream<int> watchCount() =>
      select(syncQueue).watch().map((rows) => rows.length);

  Future<void> enqueue({
    required String entity,
    required String entityId,
    required String operation,
  }) async {
    final existing =
        await (select(syncQueue)..where(
              (q) => q.entity.equals(entity) & q.entityId.equals(entityId),
            ))
            .get();
    if (existing.isNotEmpty) {
      await (update(
        syncQueue,
      )..where((q) => q.id.equals(existing.first.id))).write(
        SyncQueueCompanion(
          operation: Value(operation),
          createdAt: Value(DateTime.now()),
          lastError: const Value(null),
        ),
      );
      return;
    }
    await into(syncQueue).insert(
      SyncQueueCompanion(
        entity: Value(entity),
        entityId: Value(entityId),
        operation: Value(operation),
      ),
    );
  }

  Future<void> dequeue(String id) =>
      (delete(syncQueue)..where((q) => q.id.equals(id))).go();

  Future<void> dequeueEntity(String entity, String entityId) => (delete(
    syncQueue,
  )..where((q) => q.entity.equals(entity) & q.entityId.equals(entityId))).go();

  Future<void> recordFailure(String id, String error) =>
      (update(syncQueue)..where((q) => q.id.equals(id))).write(
        SyncQueueCompanion(attempts: const Value(1), lastError: Value(error)),
      );

  Future<void> clear() => delete(syncQueue).go();
}
