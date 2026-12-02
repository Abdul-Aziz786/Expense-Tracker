part of '../analytics_screen.dart';

class _AnalyticsSummaryCards extends StatelessWidget {
  const _AnalyticsSummaryCards({
    required this.income,
    required this.expenses,
    required this.savings,
    required this.savingsRate,
  });

  final String income;
  final String expenses;
  final String savings;
  final String savingsRate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SummaryCardGrid(
      cards: [
        SummaryCard(
          title: 'Income',
          value: income,
          icon: Icons.arrow_downward,
          color: Colors.green.shade600,
        ),
        SummaryCard(
          title: 'Expenses',
          value: expenses,
          icon: Icons.arrow_upward,
          color: theme.colorScheme.error,
        ),
        SummaryCard(
          title: 'Net Savings',
          value: savings,
          icon: Icons.savings,
          color: Colors.teal,
        ),
        SummaryCard(
          title: 'Savings Rate',
          value: savingsRate,
          icon: Icons.percent,
          color: theme.colorScheme.primary,
        ),
      ],
    );
  }
}
