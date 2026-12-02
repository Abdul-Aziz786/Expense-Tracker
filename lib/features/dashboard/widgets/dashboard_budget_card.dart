import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/services/budget_service.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';

class DashboardBudgetCard extends StatelessWidget {
  const DashboardBudgetCard({
    super.key,
    required this.budget,
    required this.currency,
    required this.onOpenBudgets,
  });

  final BudgetSnapshot budget;
  final String currency;
  final VoidCallback onOpenBudgets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: SectionHeader(title: 'Monthly Budget')),
                TextButton(
                  onPressed: onOpenBudgets,
                  child: const Text('Budgets'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: budget.usedFraction.clamp(0.0, 1.0),
              minHeight: 12,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              color: budget.isOverBudget
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              budget.hasBudget
                  ? '${AppFormatters.money(budget.spentCents, currencyCode: currency)} of '
                        '${AppFormatters.money(budget.limitCents, currencyCode: currency)} used • '
                        '${AppFormatters.percent(budget.usedPercent)}'
                  : 'Set a monthly budget in Budgets',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              budget.hasBudget
                  ? '${AppFormatters.money(budget.remainingCents, currencyCode: currency)} remaining'
                  : 'Track your spending against a goal',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
