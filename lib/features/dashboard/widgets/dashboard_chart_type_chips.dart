import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/features/dashboard/widgets/type_chip.dart';

/// Tappable income/expense chips below the Dashboard chart.
class DashboardChartTypeChips extends StatelessWidget {
  const DashboardChartTypeChips({
    super.key,
    required this.monthIncome,
    required this.monthExpense,
    required this.currency,
    required this.selectedIndex,
    required this.onOpenType,
  });

  final int monthIncome;
  final int monthExpense;
  final String currency;
  final int? selectedIndex;
  final ValueChanged<TransactionType> onOpenType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        TypeChip(
          type: TransactionType.income,
          cents: monthIncome,
          color: Colors.green.shade600,
          currency: currency,
          selected: selectedIndex == 0,
          onPressed: () => onOpenType(TransactionType.income),
        ),
        TypeChip(
          type: TransactionType.expense,
          cents: monthExpense,
          color: theme.colorScheme.error,
          currency: currency,
          selected: selectedIndex == 1,
          onPressed: () => onOpenType(TransactionType.expense),
        ),
      ],
    );
  }
}
