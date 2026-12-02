import 'package:flutter/material.dart';

import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/budgets/widgets/budget_amount_field.dart';

class BudgetSummaryCard extends StatelessWidget {
  const BudgetSummaryCard({
    super.key,
    required this.title,
    required this.amountText,
    required this.currencyCode,
    required this.progressFraction,
    required this.isOverBudget,
    required this.summaryText,
    required this.warning,
    required this.onSaveAmount,
  });

  final String title;
  final String amountText;
  final String currencyCode;
  final double progressFraction;
  final bool isOverBudget;
  final String summaryText;
  final String? warning;
  final Future<void> Function(String text) onSaveAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: title),
            const SizedBox(height: 12),
            BudgetAmountField(
              initialText: amountText,
              currencyCode: currencyCode,
              onSaved: onSaveAmount,
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progressFraction,
              minHeight: 12,
              borderRadius: BorderRadius.circular(8),
              color: isOverBudget
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                summaryText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (warning != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  warning!,
                  style: TextStyle(
                    color: isOverBudget
                        ? theme.colorScheme.error
                        : Colors.orange.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
