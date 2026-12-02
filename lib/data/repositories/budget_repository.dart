import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/sync/sync_queue.dart';

class BudgetRepository {
  BudgetRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  Stream<Budget?> watchMonth(String monthKey) =>
      db.budgetsDao.watchMonth(monthKey);

  Future<Budget?> month(String monthKey) => db.budgetsDao.month(monthKey);

  Future<List<CategoryBudget>> allCategoryBudgets() =>
      db.budgetsDao.allCategoryBudgetRows();

  Future<int> amountFor(String monthKey) async {
    final budget = await month(monthKey);
    return budget?.amountCents ?? 0;
  }

  Future<void> setMonth(String monthKey, int amountCents) async {
    final existing = await month(monthKey);
    if (existing != null) {
      final changed = ConflictResolver.changedFields(
        sync.baseOf(existing.baseSnapshot),
        {'amountCents': amountCents},
      );
      await db.budgetsDao.upsertBudget(
        BudgetsCompanion(
          id: Value(existing.id),
          userId: Value(existing.userId),
          monthKey: Value(existing.monthKey),
          amountCents: Value(amountCents),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(DateTime.now()),
          deletedAt: Value(existing.deletedAt),
          syncStatus: Value(
            existing.syncStatus == SyncStatus.pendingCreate.name
                ? SyncStatus.pendingCreate.name
                : SyncStatus.pendingUpdate.name,
          ),
          baseSnapshot: Value(existing.baseSnapshot),
          fieldRevisions: Value(
            sync.touchRevisions(existing.fieldRevisions, changed),
          ),
          baseUpdatedAt: Value(existing.baseUpdatedAt),
        ),
      );
      await sync.enqueue('budgets', existing.id, 'update');
      return;
    }
    final now = DateTime.now();
    final id = AppUtils.newId();
    await db.budgetsDao.upsertBudget(
      BudgetsCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        monthKey: Value(monthKey),
        amountCents: Value(amountCents),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.pendingCreate.name),
        baseSnapshot: const Value('{}'),
        fieldRevisions: Value(
          sync.revisionsForCreate({'amountCents': amountCents}, now),
        ),
        baseUpdatedAt: const Value(null),
      ),
    );
    await sync.enqueue('budgets', id, 'create');
  }

  Future<void> setCategoryBudget(
    String monthKey,
    String categoryId,
    int amountCents,
  ) async {
    final rows = await db.budgetsDao.allCategoryBudgetRows();
    CategoryBudget? existing;
    for (final row in rows) {
      if (row.monthKey == monthKey && row.categoryId == categoryId) {
        existing = row;
        break;
      }
    }
    final now = DateTime.now();
    if (existing != null) {
      final changed = ConflictResolver.changedFields(
        sync.baseOf(existing.baseSnapshot),
        {'amountCents': amountCents},
      );
      await db.budgetsDao.upsertCategoryBudget(
        CategoryBudgetsCompanion(
          id: Value(existing.id),
          userId: Value(existing.userId),
          monthKey: Value(existing.monthKey),
          categoryId: Value(existing.categoryId),
          amountCents: Value(amountCents),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(now),
          deletedAt: Value(existing.deletedAt),
          syncStatus: Value(
            existing.syncStatus == SyncStatus.pendingCreate.name
                ? SyncStatus.pendingCreate.name
                : SyncStatus.pendingUpdate.name,
          ),
          baseSnapshot: Value(existing.baseSnapshot),
          fieldRevisions: Value(
            sync.touchRevisions(existing.fieldRevisions, changed, now),
          ),
          baseUpdatedAt: Value(existing.baseUpdatedAt),
        ),
      );
      await sync.enqueue('categoryBudgets', existing.id, 'update');
      return;
    }
    final id = AppUtils.newId();
    await db.budgetsDao.upsertCategoryBudget(
      CategoryBudgetsCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        monthKey: Value(monthKey),
        categoryId: Value(categoryId),
        amountCents: Value(amountCents),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.pendingCreate.name),
        baseSnapshot: const Value('{}'),
        fieldRevisions: Value(
          sync.revisionsForCreate({'amountCents': amountCents}, now),
        ),
        baseUpdatedAt: const Value(null),
      ),
    );
    await sync.enqueue('categoryBudgets', id, 'create');
  }
}
