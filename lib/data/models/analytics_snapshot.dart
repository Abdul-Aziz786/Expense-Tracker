import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/services/analytics_service.dart';

/// Precomputed analytics read model. The screen renders these values; it does
/// not sum rows, group categories or build trend series itself.
class AnalyticsSnapshot {
  AnalyticsSnapshot({
    required this.totals,
    required this.categoryTotals,
    required this.trend,
  });

  factory AnalyticsSnapshot.fromTransactions({
    required List<Transaction> transactions,
    required AnalyticsRange range,
    required DateTime now,
  }) {
    final totals = <TransactionType, int>{
      TransactionType.income: 0,
      TransactionType.expense: 0,
    };
    final categoryTotals = <String, int>{};
    for (final tx in transactions) {
      if (tx.deletedAt != null) continue;
      final type = TransactionTypeX.fromWire(tx.type);
      totals[type] = (totals[type] ?? 0) + tx.amountCents;
      if (type == TransactionType.expense) {
        categoryTotals[tx.categoryId] =
            (categoryTotals[tx.categoryId] ?? 0) + tx.amountCents;
      }
    }
    return AnalyticsSnapshot(
      totals: totals,
      categoryTotals: categoryTotals,
      trend: AnalyticsService.trend(transactions, range, now),
    );
  }

  final Map<TransactionType, int> totals;
  final Map<String, int> categoryTotals;
  final List<TrendPoint> trend;

  int incomeCents(TransactionType type) => totals[type] ?? 0;

  int get expenseCents => incomeCents(TransactionType.expense);

  int get categoryTotalCents =>
      categoryTotals.values.fold<int>(0, (sum, value) => sum + value);

  int get balanceCents => AnalyticsService.balance(totals);

  double get savingsRate => AnalyticsService.savingsRate(totals);

  int get labelEvery => trend.isEmpty ? 1 : (trend.length / 5).ceil();

  double trendMax({required bool showIncome, required bool showExpense}) {
    var max = 1.0;
    for (final point in trend) {
      if (showExpense && point.expense > max) max = point.expense.toDouble();
      if (showIncome && point.income > max) max = point.income.toDouble();
    }
    return max;
  }
}
