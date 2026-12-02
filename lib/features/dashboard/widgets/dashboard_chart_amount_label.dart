import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';

/// Animated description of the bar currently touched by the user.
class DashboardChartAmountLabel extends StatelessWidget {
  const DashboardChartAmountLabel({
    super.key,
    required this.touchedBar,
    required this.monthIncome,
    required this.monthExpense,
    required this.currency,
  });

  final int? touchedBar;
  final int monthIncome;
  final int monthExpense;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Text(
        switch (touchedBar) {
          0 =>
            'Income · ${AppFormatters.money(monthIncome, currencyCode: currency)}',
          1 =>
            'Expenses · ${AppFormatters.money(monthExpense, currencyCode: currency)}',
          _ => 'Tap a bar for the exact amount',
        },
        key: ValueKey(touchedBar),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
