import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';

class Insight {
  const Insight(this.icon, this.title, this.detail);

  final String icon;
  final String title;
  final String detail;
}

/// All insights are derived from local transaction data. No AI/API calls and
/// no hard-coded numbers.
class InsightsService {
  const InsightsService();

  static List<Insight> build({
    required List<Transaction> transactions,
    required Map<String, int> categorySpend,
    required Map<String, String> categoryNames,
    required int budgetCents,
    required DateTime now,
    required String currencyCode,
  }) {
    final insights = <Insight>[];
    final active = transactions
        .where(
          (tx) =>
              tx.deletedAt == null && tx.type == TransactionType.expense.name,
        )
        .toList();

    int sumBetween(DateTime from, DateTime to) => active
        .where(
          (tx) => !tx.occurredAt.isBefore(from) && !tx.occurredAt.isAfter(to),
        )
        .fold(0, (sum, tx) => sum + tx.amountCents);

    final weekStart = AppUtils.startOfWeek(now);
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));
    final thisWeek = sumBetween(weekStart, now);
    final lastWeek = sumBetween(
      lastWeekStart,
      weekStart.subtract(const Duration(microseconds: 1)),
    );
    if (lastWeek > 0) {
      final change = ((thisWeek - lastWeek) / lastWeek * 100).round();
      insights.add(
        Insight(
          change >= 0 ? 'trending_up' : 'trending_down',
          change >= 0 ? 'Spending is up' : 'Spending is down',
          'You spent ${change.abs()}% ${change >= 0 ? 'more' : 'less'} this week than last week '
          '(${AppFormatters.money(thisWeek, currencyCode: currencyCode)} vs '
          '${AppFormatters.money(lastWeek, currencyCode: currencyCode)}).',
        ),
      );
    }

    if (categorySpend.isNotEmpty) {
      final top = categorySpend.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      final monthSpend = sumBetween(AppUtils.startOfMonth(now), now);
      if (monthSpend > 0) {
        insights.add(
          Insight(
            'category',
            'Top category',
            '${categoryNames[top.key] ?? 'Other'} is your highest expense category '
                'this month (${AppFormatters.money(top.value, currencyCode: currencyCode)}).',
          ),
        );
      }
    }

    if (budgetCents > 0) {
      final spent = sumBetween(AppUtils.startOfMonth(now), now);
      final percent = (spent / budgetCents * 100).round();
      insights.add(
        Insight(
          percent >= 100 ? 'warning' : 'savings',
          percent >= 100 ? 'Budget exceeded' : 'Budget usage',
          'You have spent $percent% of your monthly budget '
          '(${AppFormatters.money(spent, currencyCode: currencyCode)} of '
          '${AppFormatters.money(budgetCents, currencyCode: currencyCode)}).',
        ),
      );
    }

    final thisMonthStart = AppUtils.startOfMonth(now);
    final lastMonthStart = AppUtils.addMonths(now, -1);
    final thisMonth = sumBetween(thisMonthStart, now);
    final lastMonth = sumBetween(
      lastMonthStart,
      thisMonthStart.subtract(const Duration(microseconds: 1)),
    );
    if (lastMonth > 0) {
      final change = ((thisMonth - lastMonth) / lastMonth * 100).round();
      insights.add(
        Insight(
          change >= 0 ? 'trending_up' : 'trending_down',
          'Monthly comparison',
          'Your spending ${change >= 0 ? 'increased' : 'decreased'} by '
              '${change.abs()}% compared with last month.',
        ),
      );
    }

    final elapsedDays = now.day;
    if (elapsedDays > 0 && thisMonth > 0) {
      insights.add(
        Insight(
          'calendar_month',
          'Daily average',
          'Your average daily spending this month is '
              '${AppFormatters.money(thisMonth ~/ elapsedDays, currencyCode: currencyCode)}.',
        ),
      );
    }

    return insights;
  }
}
