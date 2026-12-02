import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';

enum AnalyticsRange { week, month, threeMonths, year }

extension AnalyticsRangeX on AnalyticsRange {
  String get label => switch (this) {
    AnalyticsRange.week => 'Week',
    AnalyticsRange.month => 'Month',
    AnalyticsRange.threeMonths => '3 Months',
    AnalyticsRange.year => 'Year',
  };

  DateTime start(DateTime now) => switch (this) {
    AnalyticsRange.week => AppUtils.startOfWeek(now),
    AnalyticsRange.month => AppUtils.startOfMonth(now),
    AnalyticsRange.threeMonths => AppUtils.startOfMonth(
      AppUtils.addMonths(now, -2),
    ),
    AnalyticsRange.year => DateTime(now.year, 1, 1),
  };
}

class TrendPoint {
  const TrendPoint(this.label, this.income, this.expense);

  final String label;
  final int income;
  final int expense;
}

class AnalyticsService {
  const AnalyticsService();

  static int balance(Map<TransactionType, int> totals) =>
      (totals[TransactionType.income] ?? 0) -
      (totals[TransactionType.expense] ?? 0);

  static List<TrendPoint> trend(
    List<Transaction> transactions,
    AnalyticsRange range,
    DateTime now,
  ) {
    final grouped = <String, TrendPoint>{};
    for (final tx in transactions) {
      if (tx.deletedAt != null) continue;
      final bucket = switch (range) {
        AnalyticsRange.week ||
        AnalyticsRange.month => AppUtils.startOfDay(tx.occurredAt),
        AnalyticsRange.threeMonths => AppUtils.startOfWeek(tx.occurredAt),
        AnalyticsRange.year => AppUtils.startOfMonth(tx.occurredAt),
      };
      final label = switch (range) {
        AnalyticsRange.week || AnalyticsRange.month => '${bucket.day}',
        AnalyticsRange.threeMonths => 'W${((bucket.day - 1) ~/ 7) + 1}',
        AnalyticsRange.year => '${bucket.month}',
      };
      final point = grouped.putIfAbsent(
        bucket.toIso8601String(),
        () => TrendPoint(label, 0, 0),
      );
      if (tx.type == TransactionType.income.name) {
        grouped[bucket.toIso8601String()] = TrendPoint(
          label,
          point.income + tx.amountCents,
          point.expense,
        );
      } else {
        grouped[bucket.toIso8601String()] = TrendPoint(
          label,
          point.income,
          point.expense + tx.amountCents,
        );
      }
    }
    final keys = grouped.keys.toList()..sort();
    return [for (final key in keys) grouped[key]!];
  }

  /// Net savings rate as a percentage of income.
  static double savingsRate(Map<TransactionType, int> totals) {
    final income = totals[TransactionType.income] ?? 0;
    if (income <= 0) return 0;
    return balance(totals) / income * 100;
  }

  /// Share of a category total, rounded for display.
  static int percentOf(int value, int total) {
    if (total <= 0) return 0;
    return (value / total * 100).round();
  }
}
