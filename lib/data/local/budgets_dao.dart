import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/budgets_table.dart';
import 'package:expense_manager/data/local/category_budgets_table.dart';

part 'budgets_dao.g.dart';

@DriftAccessor(tables: [Budgets, CategoryBudgets])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  Stream<Budget?> watchMonth(String monthKey) =>
      (select(budgets)
            ..where((b) => b.monthKey.equals(monthKey) & b.deletedAt.isNull()))
          .watchSingleOrNull();

  Future<Budget?> month(String monthKey) =>
      (select(budgets)
            ..where((b) => b.monthKey.equals(monthKey) & b.deletedAt.isNull()))
          .getSingleOrNull();

  Future<List<CategoryBudget>> allCategoryBudgetRows() =>
      (select(categoryBudgets)..where((b) => b.deletedAt.isNull())).get();

  Future<int> upsertBudget(BudgetsCompanion value) =>
      into(budgets).insert(value, mode: InsertMode.insertOrReplace);

  Future<int> upsertCategoryBudget(CategoryBudgetsCompanion value) =>
      into(categoryBudgets).insert(value, mode: InsertMode.insertOrReplace);
}
