import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verifies that analytics, account, budget and goal screens receive computed
/// read models instead of calculating domain values during build.
void main() {
  late AppDatabase db;
  late AppProvider app;
  late String accountId;
  late String categoryId;

  setUp(() async {
    db = AppDatabase.memory();
    app = AppProvider(db, 'test-device');
    await app.initialize();
    accountId = app.accounts.accounts.first.id;
    categoryId = app.categories.expenseCategories.first.id;

    await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 1000,
        type: TransactionType.expense,
        categoryId: categoryId,
        accountId: accountId,
        note: 'Read Model Expense',
        occurredAt: DateTime.now(),
      ),
    );
    await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 5000,
        type: TransactionType.income,
        categoryId: app.categories.incomeCategories.first.id,
        accountId: accountId,
        note: 'Read Model Income',
        occurredAt: DateTime.now(),
      ),
    );
  });

  tearDown(() async {
    app.dispose();
    await db.close();
  });

  test(
    'analytics snapshot owns totals, category groups and trend values',
    () async {
      final snapshot = await app.loadAnalytics(AnalyticsRange.month);

      expect(snapshot.incomeCents(TransactionType.income), 5000);
      expect(snapshot.expenseCents, 1000);
      expect(snapshot.balanceCents, 4000);
      expect(snapshot.categoryTotalCents, 1000);
      expect(snapshot.categoryTotals[categoryId], 1000);
      expect(snapshot.trend, isNotEmpty);
      expect(snapshot.savingsRate, 80);
      expect(
        snapshot.trendMax(showIncome: true, showExpense: true),
        greaterThanOrEqualTo(1000),
      );
    },
  );

  test('account summaries carry provider-computed balances', () async {
    final summaries = await app.loadAccountSummaries();

    expect(summaries, hasLength(app.accounts.accounts.length));
    final target = summaries.firstWhere((s) => s.account.id == accountId);
    expect(target.balanceCents, 4000);
  });

  test('budget and goal progress are computed before rendering', () async {
    await app.budgets.setCategoryBudgetFromText(
      categoryId,
      '20.00',
      app.snapshot.currentMonth,
    );
    await app.goals.saveGoalFromText(
      name: 'Emergency Fund',
      targetText: '100.00',
      savedText: '25.00',
      iconName: 'savings',
    );

    final budget = app.budgets
        .progress(app.categories.categories)
        .firstWhere((progress) => progress.category.id == categoryId);
    expect(budget.limitCents, 2000);
    expect(budget.spentCents, 1000);
    expect(budget.fraction, 0.5);

    final goal = app.goals.goalProgressList.single;
    expect(goal.fraction, 0.25);
    expect(app.goals.goalAmountText(goal.goal.targetCents), '100.00');
  });

  test('clear local data is a provider command', () async {
    await app.backup.clearLocalData();

    expect(await db.transactionsDao.allActive(), isEmpty);
    expect(await db.goalsDao.all(), isEmpty);
  });
}
