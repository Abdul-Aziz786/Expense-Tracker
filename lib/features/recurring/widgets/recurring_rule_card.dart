import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';

class RecurringRuleCard extends StatelessWidget {
  const RecurringRuleCard({
    super.key,
    required this.rule,
    required this.currencyCode,
    required this.onToggleActive,
    required this.onDelete,
  });

  final RecurringRule rule;
  final String currencyCode;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = rule.type == TransactionType.income.name;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (isIncome ? Colors.green : theme.colorScheme.error)
              .withValues(alpha: 0.14),
          child: Icon(isIncome ? Icons.arrow_downward : Icons.repeat),
        ),
        title: Text(
          rule.name.isEmpty ? 'Untitled Rule' : rule.name,
          style: rule.isActive
              ? null
              : const TextStyle(fontStyle: FontStyle.italic),
        ),
        subtitle: Text(
          '${AppFormatters.money(rule.amountCents, currencyCode: currencyCode)} • '
          '${RecurrenceX.fromWire(rule.frequency).label} • '
          'Next: ${AppFormatters.date(rule.nextRunDate)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Actions for ${rule.name}',
          onSelected: (value) {
            if (value == 'toggle') {
              onToggleActive();
            } else if (value == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'toggle',
              child: Text(rule.isActive ? 'Pause' : 'Resume'),
            ),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}
