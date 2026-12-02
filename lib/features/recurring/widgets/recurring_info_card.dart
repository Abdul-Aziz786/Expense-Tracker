import 'package:flutter/material.dart';

class RecurringInfoCard extends StatelessWidget {
  const RecurringInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Due transactions are generated locally on launch and when you '
          'tap refresh. Each occurrence is created exactly once and then '
          'synced like any other transaction.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
