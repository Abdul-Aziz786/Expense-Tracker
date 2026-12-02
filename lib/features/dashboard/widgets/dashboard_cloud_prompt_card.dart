import 'package:flutter/material.dart';

/// Local-only prompt shown until the user signs in or cloud is configured.
class DashboardCloudPromptCard extends StatelessWidget {
  const DashboardCloudPromptCard({
    super.key,
    required this.cloudAvailable,
    required this.onOpen,
  });

  final bool cloudAvailable;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: ListTile(
        leading: Icon(Icons.cloud, color: theme.colorScheme.onPrimaryContainer),
        title: Text(
          cloudAvailable ? 'Sign In to Sync' : 'Cloud Not Configured',
          style: TextStyle(
            color: theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          cloudAvailable
              ? 'Back up your data and sync across devices.'
              : 'This build is local only. Tap for details.',
          style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onPrimaryContainer,
        ),
        onTap: onOpen,
      ),
    );
  }
}
