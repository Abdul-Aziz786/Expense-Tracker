import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/core/services/budget_service.dart';
import 'package:expense_manager/core/services/insights_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minimal real row for the pure domain calculations.
Transaction _tx(
  String id,
  String type,
  int amountCents,
  DateTime occurredAt, {
  String categoryId = 'food',
  DateTime? deletedAt,
}) {
  return Transaction(
    id: id,
    userId: 'local',
    createdAt: occurredAt,
    updatedAt: occurredAt,
    deletedAt: deletedAt,
    syncStatus: SyncStatus.synced.name,
    baseSnapshot: '{}',
    fieldRevisions: '{}',
    accountId: 'cash',
    categoryId: categoryId,
    type: type,
    amountCents: amountCents,
    note: id,
    occurredAt: occurredAt,
    isRecurring: false,
  );
}

List<String> _titles(List<Insight> insights) =>
    insights.map((insight) => insight.title).toList();

String _detail(List<Insight> insights, String title) =>
    insights.firstWhere((insight) => insight.title == title).detail;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('AnalyticsService.balance (section 1)', () {
    test('balance is total income minus total expenses', () {
      expect(
        AnalyticsService.balance({
          TransactionType.income: 250000,
          TransactionType.expense: 87500,
        }),
        162500,
      );
    });

    test('balance can be negative', () {
      expect(
        AnalyticsService.balance({
          TransactionType.income: 40000,
          TransactionType.expense: 90000,
        }),
        -50000,
      );
      expect(
        AnalyticsService.balance({TransactionType.expense: 12500}),
        -12500,
      );
    });

    test('missing keys and empty totals count as zero', () {
      expect(AnalyticsService.balance(const {}), 0);
      expect(AnalyticsService.balance({TransactionType.income: 10000}), 10000);
    });
  });

  group('AnalyticsService.savingsRate (section 5)', () {
    test('net savings is a percentage of income', () {
      expect(
        AnalyticsService.savingsRate({
          TransactionType.income: 200000,
          TransactionType.expense: 50000,
        }),
        closeTo(75, 0.0001),
      );
    });

    test('zero income has no savings rate', () {
      expect(AnalyticsService.savingsRate(const {}), 0);
      expect(AnalyticsService.savingsRate({TransactionType.expense: 5000}), 0);
      expect(
        AnalyticsService.savingsRate({
          TransactionType.income: 0,
          TransactionType.expense: 5000,
        }),
        0,
      );
    });

    test('negative net savings produces a negative rate', () {
      expect(
        AnalyticsService.savingsRate({
          TransactionType.income: 100000,
          TransactionType.expense: 150000,
        }),
        closeTo(-50, 0.0001),
      );
    });
  });

  group('AnalyticsRange.start (section 5)', () {
    final now = DateTime(2026, 7, 15, 12, 34, 56);

    test('Week starts on Monday of the current week', () {
      expect(AnalyticsRange.week.start(now), DateTime(2026, 7, 13));
    });

    test('Month starts on the first of the current month', () {
      expect(AnalyticsRange.month.start(now), DateTime(2026, 7, 1));
    });

    test('3 Months starts on the first two months back', () {
      expect(AnalyticsRange.threeMonths.start(now), DateTime(2026, 5, 1));
    });

    test('Year starts on January 1', () {
      expect(AnalyticsRange.year.start(now), DateTime(2026, 1, 1));
    });
  });

  group('AnalyticsService.trend (section 5)', () {
    final now = DateTime(2026, 7, 15, 12);

    test('Week and Month bucket by day and aggregate both directions', () {
      // Deliberately out of order: the service must return sorted buckets.
      final rows = [
        _tx('wed', TransactionType.income.name, 7000, DateTime(2026, 7, 15, 8)),
        _tx(
          'deleted',
          TransactionType.expense.name,
          999999,
          DateTime(2026, 7, 15, 9),
          deletedAt: DateTime(2026, 7, 15, 10),
        ),
        _tx(
          'tue-expense',
          TransactionType.expense.name,
          1500,
          DateTime(2026, 7, 14, 10),
        ),
        _tx(
          'mon-expense',
          TransactionType.expense.name,
          2500,
          DateTime(2026, 7, 13, 18),
        ),
        _tx(
          'tue-income',
          TransactionType.income.name,
          5000,
          DateTime(2026, 7, 14, 12),
        ),
        _tx(
          'mon-income',
          TransactionType.income.name,
          10000,
          DateTime(2026, 7, 13, 9),
        ),
      ];

      for (final range in [AnalyticsRange.week, AnalyticsRange.month]) {
        final points = AnalyticsService.trend(rows, range, now);
        expect(points.map((point) => point.label), ['13', '14', '15']);
        expect(points[0].income, 10000);
        expect(points[0].expense, 2500);
        expect(points[1].income, 5000);
        expect(points[1].expense, 1500);
        expect(points[2].income, 7000);
        expect(points[2].expense, 0);
      }
    });

    test('3 Months buckets by week, excludes tombstones and stays sorted', () {
      final rows = [
        _tx('june', TransactionType.expense.name, 800, DateTime(2026, 6, 15)),
        _tx(
          'deleted',
          TransactionType.expense.name,
          99999,
          DateTime(2026, 6, 16),
          deletedAt: DateTime(2026, 6, 17),
        ),
        _tx('week-2', TransactionType.expense.name, 700, DateTime(2026, 5, 11)),
        _tx(
          'week-1-income',
          TransactionType.income.name,
          1000,
          DateTime(2026, 5, 4),
        ),
        _tx(
          'week-1-expense',
          TransactionType.expense.name,
          400,
          DateTime(2026, 5, 5),
        ),
      ];

      final points = AnalyticsService.trend(
        rows,
        AnalyticsRange.threeMonths,
        now,
      );
      expect(points.map((point) => point.label), ['W1', 'W2', 'W3']);
      expect(points[0].income, 1000);
      expect(points[0].expense, 400);
      expect(points[1].income, 0);
      expect(points[1].expense, 700);
      expect(points[2].income, 0);
      expect(points[2].expense, 800);
    });

    test('Year buckets by month and aggregates repeated months', () {
      final rows = [
        _tx('dec', TransactionType.income.name, 70000, DateTime(2026, 12, 25)),
        _tx(
          'deleted',
          TransactionType.expense.name,
          99999,
          DateTime(2026, 3, 1),
          deletedAt: DateTime(2026, 3, 2),
        ),
        _tx('feb-2', TransactionType.expense.name, 2000, DateTime(2026, 2, 28)),
        _tx('jan', TransactionType.income.name, 50000, DateTime(2026, 1, 5)),
        _tx('feb-1', TransactionType.expense.name, 3000, DateTime(2026, 2, 10)),
      ];

      final points = AnalyticsService.trend(rows, AnalyticsRange.year, now);
      expect(points.map((point) => point.label), ['1', '2', '12']);
      expect(points[0].income, 50000);
      expect(points[0].expense, 0);
      expect(points[1].income, 0);
      expect(points[1].expense, 5000);
      expect(points[2].income, 70000);
      expect(points[2].expense, 0);
    });
  });

  group('InsightsService.build (section 6)', () {
    final now = DateTime(2026, 7, 15, 12);

    test('builds all five documented insights from real transaction data', () {
      final rows = [
        // Last week: 7/6-7/12. This week: 7/13-7/15.
        _tx(
          'last-week',
          TransactionType.expense.name,
          10000,
          DateTime(2026, 7, 8),
          categoryId: 'travel',
        ),
        _tx(
          'early-month-other',
          TransactionType.expense.name,
          15000,
          DateTime(2026, 7, 2),
          categoryId: 'other',
        ),
        _tx(
          'early-month-food',
          TransactionType.expense.name,
          112500,
          DateTime(2026, 7, 3),
          categoryId: 'food',
        ),
        _tx(
          'this-week',
          TransactionType.expense.name,
          12500,
          DateTime(2026, 7, 14),
          categoryId: 'travel',
        ),
        _tx(
          'last-month',
          TransactionType.expense.name,
          200000,
          DateTime(2026, 6, 20),
        ),
        _tx(
          'income',
          TransactionType.income.name,
          999999,
          DateTime(2026, 7, 14),
        ),
        _tx(
          'deleted',
          TransactionType.expense.name,
          888888,
          DateTime(2026, 7, 14),
          deletedAt: DateTime(2026, 7, 15),
        ),
      ];

      final insights = InsightsService.build(
        transactions: rows,
        categorySpend: const {'food': 112500, 'travel': 22500, 'other': 15000},
        categoryNames: const {
          'food': 'Food',
          'travel': 'Travel',
          'other': 'Other',
        },
        budgetCents: 200000,
        now: now,
        currencyCode: 'USD',
      );

      expect(_titles(insights), [
        'Spending is up',
        'Top category',
        'Budget usage',
        'Monthly comparison',
        'Daily average',
      ]);
      expect(
        _detail(insights, 'Spending is up'),
        allOf(
          contains('25% more this week than last week'),
          contains('USD125.00'),
          contains('USD100.00'),
        ),
      );
      expect(
        _detail(insights, 'Top category'),
        allOf(
          contains('Food is your highest expense category this month'),
          contains('USD1,125.00'),
        ),
      );
      expect(
        _detail(insights, 'Budget usage'),
        allOf(
          contains('75% of your monthly budget'),
          contains('USD1,500.00'),
          contains('USD2,000.00'),
        ),
      );
      expect(
        _detail(insights, 'Monthly comparison'),
        contains('decreased by 25% compared with last month'),
      );
      expect(
        _detail(insights, 'Daily average'),
        contains('average daily spending this month is USD100.00'),
      );
    });

    test('no prior week or month data suppresses those comparisons', () {
      final insights = InsightsService.build(
        transactions: [
          _tx(
            'current',
            TransactionType.expense.name,
            5000,
            DateTime(2026, 7, 14),
          ),
        ],
        categorySpend: const {'food': 5000},
        categoryNames: const {'food': 'Food'},
        budgetCents: 0,
        now: now,
        currencyCode: 'USD',
      );

      expect(_titles(insights), isNot(contains('Spending is up')));
      expect(_titles(insights), isNot(contains('Spending is down')));
      expect(_titles(insights), isNot(contains('Monthly comparison')));
      expect(_titles(insights), contains('Daily average'));
    });

    test('a previous week with less spend reports a decrease', () {
      final insights = InsightsService.build(
        transactions: [
          _tx(
            'last-week',
            TransactionType.expense.name,
            10000,
            DateTime(2026, 7, 8),
          ),
          _tx(
            'this-week',
            TransactionType.expense.name,
            7500,
            DateTime(2026, 7, 14),
          ),
        ],
        categorySpend: const {'food': 17500},
        categoryNames: const {'food': 'Food'},
        budgetCents: 0,
        now: now,
        currencyCode: 'USD',
      );

      expect(_titles(insights), contains('Spending is down'));
      expect(
        _detail(insights, 'Spending is down'),
        contains('25% less this week than last week'),
      );
    });

    test('zero budget produces no budget insight', () {
      final insights = InsightsService.build(
        transactions: [
          _tx(
            'current',
            TransactionType.expense.name,
            5000,
            DateTime(2026, 7, 14),
          ),
        ],
        categorySpend: const {'food': 5000},
        categoryNames: const {'food': 'Food'},
        budgetCents: 0,
        now: now,
        currencyCode: 'USD',
      );

      expect(_titles(insights), isNot(contains('Budget usage')));
      expect(_titles(insights), isNot(contains('Budget exceeded')));
    });

    test('income and soft-deleted rows never affect insight amounts', () {
      final insights = InsightsService.build(
        transactions: [
          _tx(
            'active',
            TransactionType.expense.name,
            5000,
            DateTime(2026, 7, 14),
            categoryId: 'food',
          ),
          _tx(
            'income',
            TransactionType.income.name,
            999999,
            DateTime(2026, 7, 14),
          ),
          _tx(
            'deleted',
            TransactionType.expense.name,
            777777,
            DateTime(2026, 7, 14),
            deletedAt: DateTime(2026, 7, 15),
          ),
        ],
        categorySpend: const {'food': 5000},
        categoryNames: const {'food': 'Food'},
        budgetCents: 10000,
        now: now,
        currencyCode: 'USD',
      );

      final budgetDetail = _detail(insights, 'Budget usage');
      expect(budgetDetail, contains('50% of your monthly budget'));
      expect(budgetDetail, contains('USD50.00 of USD100.00'));
      for (final insight in insights) {
        expect(insight.detail, isNot(contains('9,999.99')));
        expect(insight.detail, isNot(contains('7,777.77')));
      }
    });
  });

  group('BudgetSnapshot boundaries (section 7)', () {
    test('50/75/90/100% thresholds are inclusive', () {
      for (final entry in {
        50: 50000,
        75: 75000,
        90: 90000,
        100: 100000,
      }.entries) {
        final snapshot = BudgetService.snapshot(
          budgetCents: 100000,
          spentCents: entry.value,
        );
        expect(snapshot.crossedThreshold, entry.key);
        expect(
          snapshot.warningMessage('July'),
          'You have used ${entry.key}% of your July budget.',
        );
        expect(snapshot.isOverBudget, isFalse);
      }
    });

    test('below 50% has no warning and spent equal to limit is not over', () {
      final below = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 49999,
      );
      expect(below.crossedThreshold, isNull);
      expect(below.warningMessage('July'), isNull);

      final exact = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 100000,
      );
      expect(exact.isOverBudget, isFalse);
      expect(exact.remainingCents, 0);
      expect(exact.usedPercent, closeTo(100, 0.0001));
      expect(exact.warningMessage('July'), contains('100%'));
    });

    test('over-budget warning uses user-facing currency, not raw cents', () {
      final snapshot = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 112500, // $1,125 spent against a $1,000 budget.
      );
      final message = snapshot.warningMessage('July');

      expect(snapshot.isOverBudget, isTrue);
      expect(message, contains(AppFormatters.money(12500)));
      expect(message, isNot(contains('cents')));
    });

    test('dedupe notifies once per threshold as spending climbs', () {
      final notified = <int>{};
      for (final threshold in budgetWarningThresholds) {
        final snapshot = BudgetService.snapshot(
          budgetCents: 100000,
          spentCents: threshold * 1000,
        );
        expect(snapshot.crossedThreshold, threshold);
        expect(
          BudgetService.shouldNotify(snapshot, notified),
          isTrue,
          reason: 'crossing $threshold% should notify',
        );
        expect(
          BudgetService.shouldNotify(snapshot, {...notified, threshold}),
          isFalse,
          reason: 'the same $threshold% must not notify twice',
        );
        notified.add(threshold);
      }
      expect(notified, {50, 75, 90, 100});
    });
  });

  group('database-backed calculations', () {
    late AppDatabase db;
    late AccountRepository accounts;
    late CategoryRepository categories;
    late TransactionRepository transactions;
    late BudgetRepository budgets;

    setUp(() async {
      db = AppDatabase.memory();
      accounts = AccountRepository(db, 'test-device');
      categories = CategoryRepository(db, 'test-device');
      transactions = TransactionRepository(db, 'test-device');
      budgets = BudgetRepository(db, 'test-device');
      await accounts.seedDefaults();
      await categories.seedDefaults();
    });

    tearDown(() async {
      await db.close();
    });

    Future<Category> category(String name) async => (await categories.all())
        .firstWhere((category) => category.name == name);

    Future<void> addExpense(Category category, int cents, DateTime at) async =>
        await transactions.add(
          TransactionInput(
            amountCents: cents,
            type: TransactionType.expense,
            categoryId: category.id,
            accountId: (await accounts.all()).first.id,
            note: category.name,
            occurredAt: at,
          ),
        );

    test('totalsByCategory aggregates category-wise expense totals', () async {
      final food = await category('Food');
      final travel = await category('Travel');
      final from = DateTime(2026, 7, 1);
      final to = DateTime(2026, 7, 31, 23, 59, 59, 999);

      await addExpense(food, 25000, DateTime(2026, 7, 3));
      await addExpense(food, 15000, DateTime(2026, 7, 10));
      await addExpense(travel, 22000, DateTime(2026, 7, 12));
      final deleted = await transactions.add(
        TransactionInput(
          amountCents: 990000,
          type: TransactionType.expense,
          categoryId: food.id,
          accountId: (await accounts.all()).first.id,
          note: 'deleted',
          occurredAt: DateTime(2026, 7, 13),
        ),
      );
      await transactions.add(
        TransactionInput(
          amountCents: 500000,
          type: TransactionType.income,
          categoryId: food.id,
          accountId: (await accounts.all()).first.id,
          note: 'salary',
          occurredAt: DateTime(2026, 7, 14),
        ),
      );
      await addExpense(food, 333333, DateTime(2026, 6, 30));
      await transactions.softDelete(deleted);

      final result = await transactions.totalsByCategory(from: from, to: to);
      expect(result, {food.id: 40000, travel.id: 22000});
      expect(
        await transactions.totalsByCategory(
          from: from,
          to: to,
          type: TransactionType.income,
        ),
        {food.id: 500000},
      );
    });

    test('category budgets are computed independently (section 8)', () async {
      final food = await category('Food');
      final travel = await category('Travel');
      const monthKey = '2026-07';

      await budgets.setCategoryBudget(monthKey, food.id, 40000);
      await budgets.setCategoryBudget(monthKey, travel.id, 15000);

      Future<List<CategoryBudget>> rowsForMonth() async =>
          (await db.budgetsDao.allCategoryBudgetRows())
              .where((row) => row.monthKey == monthKey)
              .toList();

      final rows = await rowsForMonth();
      expect(rows, hasLength(2));
      final foodRow = rows.firstWhere((row) => row.categoryId == food.id);
      final travelRow = rows.firstWhere((row) => row.categoryId == travel.id);

      final foodSnapshot = BudgetService.snapshot(
        budgetCents: foodRow.amountCents,
        spentCents: 30000,
      );
      final travelSnapshot = BudgetService.snapshot(
        budgetCents: travelRow.amountCents,
        spentCents: 9000,
      );
      expect(foodSnapshot.crossedThreshold, 75);
      expect(travelSnapshot.crossedThreshold, 50);
      expect(foodSnapshot.warningMessage('July'), contains('75%'));
      expect(travelSnapshot.warningMessage('July'), contains('50%'));

      await budgets.setCategoryBudget(monthKey, food.id, 60000);
      final updated = await rowsForMonth();
      expect(
        updated.firstWhere((row) => row.categoryId == food.id).amountCents,
        60000,
      );
      expect(
        updated.firstWhere((row) => row.categoryId == travel.id).amountCents,
        15000,
      );
    });
  });
}
