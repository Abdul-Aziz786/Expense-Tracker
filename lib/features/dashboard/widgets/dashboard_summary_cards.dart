import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/features/common/widgets/summary_card.dart';

/// Four headline cards derived from the Dashboard read model.
class DashboardSummaryCards extends StatelessWidget {
  const DashboardSummaryCards({
    super.key,
    required this.balanceCents,
    required this.allIncome,
    required this.allExpense,
    required this.currency,
    this.onOpenType,
  });

  final int balanceCents;
  final int allIncome;
  final int allExpense;
  final String currency;

  /// Opens transactions filtered to income or expense.
  final ValueChanged<TransactionType>? onOpenType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SummaryCardGrid(
      cards: [
        SummaryCard(
          title: 'Total Balance',
          value: AppFormatters.money(balanceCents, currencyCode: currency),
          icon: Icons.account_balance_wallet,
          color: theme.colorScheme.primary,
          subtitle: 'All Accounts Combined',
        ),
        SummaryCard(
          title: 'Total Income',
          value: AppFormatters.money(allIncome, currencyCode: currency),
          icon: Icons.arrow_downward,
          color: Colors.green.shade600,
          subtitle: 'All Time',
          onTap: onOpenType == null
              ? null
              : () => onOpenType!(TransactionType.income),
        ),
        SummaryCard(
          title: 'Total Expenses',
          value: AppFormatters.money(allExpense, currencyCode: currency),
          icon: Icons.arrow_upward,
          color: theme.colorScheme.error,
          subtitle: 'All Time',
          onTap: onOpenType == null
              ? null
              : () => onOpenType!(TransactionType.expense),
        ),
        SummaryCard(
          title: 'Net Savings',
          value: AppFormatters.money(balanceCents, currencyCode: currency),
          icon: Icons.savings,
          color: Colors.teal,
          subtitle: 'Income − Expenses',
        ),
      ],
    );
  }
}
