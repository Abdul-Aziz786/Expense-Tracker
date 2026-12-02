import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/services/insights_service.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';

/// Builds the aggregate read models consumed by Dashboard, Analytics, Budgets
/// and Settings. It returns plain data; the provider applies and notifies.
class AppSnapshotService {
  AppSnapshotService({required this.transactions, required this.budgets});

  final TransactionRepository transactions;
  final BudgetRepository budgets;

  Future<AppSnapshotResult> build({
    required DateTime month,
    required TransactionFilter filter,
    required List<Category> categories,
    required String currencyCode,
    required Map<String, double> exchangeRates,
    required Map<String, String> accountCurrencies,
  }) async {
    final from = AppUtils.startOfMonth(month);
    final to = AppUtils.endOfMonth(month);
    final allTotals = await totalsInBase(
      exchangeRates: exchangeRates,
      accountCurrencies: accountCurrencies,
      baseCurrency: currencyCode,
    );
    final monthTotals = await totalsInBase(
      from: from,
      to: to,
      exchangeRates: exchangeRates,
      accountCurrencies: accountCurrencies,
      baseCurrency: currencyCode,
    );
    final categorySpend = await categorySpendInBase(
      from: from,
      to: to,
      exchangeRates: exchangeRates,
      accountCurrencies: accountCurrencies,
      baseCurrency: currencyCode,
    );
    final historyCount = await transactions.count(filter);
    final monthKey = AppUtils.monthKey(month);
    final budget = await budgets.month(monthKey);
    final budgetCents = budget?.amountCents ?? 0;
    final categoryRows = await budgets.allCategoryBudgets();
    final categoryBudgetLimits = {
      for (final row in categoryRows)
        if (row.monthKey == monthKey && row.amountCents > 0)
          row.categoryId: row.amountCents,
    };
    final insights = InsightsService.build(
      transactions: AppPolicies.inBaseTransactions(
        await transactions.allActive(),
        baseCurrency: currencyCode,
        accountCurrencies: accountCurrencies,
        rates: exchangeRates,
      ),
      categorySpend: categorySpend,
      categoryNames: {for (final c in categories) c.id: c.name},
      budgetCents: budgetCents,
      now: DateTime.now(),
      currencyCode: currencyCode,
    );

    return AppSnapshotResult(
      allTotals: allTotals,
      monthTotals: monthTotals,
      categorySpend: categorySpend,
      historyCount: historyCount,
      budgetCents: budgetCents,
      categoryBudgetLimits: categoryBudgetLimits,
      insights: insights,
    );
  }

  Future<Map<TransactionType, int>> totalsInBase({
    DateTime? from,
    DateTime? to,
    required Map<String, double> exchangeRates,
    required Map<String, String> accountCurrencies,
    required String baseCurrency,
  }) async {
    final result = <TransactionType, int>{
      TransactionType.income: 0,
      TransactionType.expense: 0,
    };
    for (final row in await transactions.totalsByAccount(from: from, to: to)) {
      final type = TransactionTypeX.fromWire(row.type);
      final source = accountCurrencies[row.accountId] ?? baseCurrency;
      result[type] =
          (result[type] ?? 0) +
          AppPolicies.inBase(
            row.amountCents,
            source,
            baseCurrency,
            exchangeRates,
          );
    }
    return result;
  }

  Future<Map<String, int>> categorySpendInBase({
    required DateTime from,
    required DateTime to,
    required Map<String, double> exchangeRates,
    required Map<String, String> accountCurrencies,
    required String baseCurrency,
  }) async {
    final result = <String, int>{};
    for (final row in await transactions.totalsByCategoryAndAccount(
      from: from,
      to: to,
    )) {
      final source = accountCurrencies[row.accountId] ?? baseCurrency;
      result[row.categoryId] =
          (result[row.categoryId] ?? 0) +
          AppPolicies.inBase(
            row.amountCents,
            source,
            baseCurrency,
            exchangeRates,
          );
    }
    return result;
  }
}

class AppSnapshotResult {
  const AppSnapshotResult({
    required this.allTotals,
    required this.monthTotals,
    required this.categorySpend,
    required this.historyCount,
    required this.budgetCents,
    required this.categoryBudgetLimits,
    required this.insights,
  });

  final Map<TransactionType, int> allTotals;
  final Map<TransactionType, int> monthTotals;
  final Map<String, int> categorySpend;
  final int historyCount;
  final int budgetCents;
  final Map<String, int> categoryBudgetLimits;
  final List<Insight> insights;
}
