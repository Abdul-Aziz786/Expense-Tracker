part of '../settings_screen.dart';

class _SettingsAboutCard extends StatelessWidget {
  const _SettingsAboutCard({required this.onClearLocalData});

  final VoidCallback onClearLocalData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'About',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Expense Manager'),
            subtitle: Text('Version 1.0.0 • Offline-first • Encrypted at rest'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever),
            title: const Text('Clear Local Data'),
            subtitle: const Text('Removes everything on this device'),
            onTap: onClearLocalData,
          ),
        ],
      ),
    );
  }
}
