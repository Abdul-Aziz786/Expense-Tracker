import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/models/goal_progress.dart';
import 'package:expense_manager/features/goals/widgets/goal_icons.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.progress,
    required this.currencyCode,
    required this.onEdit,
    required this.onContribute,
    required this.onDelete,
  });

  final GoalProgress progress;
  final String currencyCode;
  final VoidCallback onEdit;
  final VoidCallback onContribute;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final goal = progress.goal;
    final fraction = progress.fraction;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(child: Icon(goalIconForName(goal.iconName))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    goal.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Goal',
                  icon: const Icon(Icons.edit),
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: fraction,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${AppFormatters.money(goal.savedCents, currencyCode: currencyCode)} of '
                '${AppFormatters.money(goal.targetCents, currencyCode: currencyCode)} '
                '(${AppFormatters.percent(progress.percent)})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (goal.targetDate != null)
              Text(
                'Target: ${AppFormatters.date(goal.targetDate!)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onContribute,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Money'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
