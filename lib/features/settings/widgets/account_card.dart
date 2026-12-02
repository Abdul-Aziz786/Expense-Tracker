part of '../settings_screen.dart';

class _SettingsAccountCard extends StatelessWidget {
  const _SettingsAccountCard({
    required this.cloudAvailable,
    required this.signedIn,
    required this.userIdLabel,
    required this.onSignIn,
    required this.onSignOut,
    required this.onOpenAccount,
    required this.syncSubtitle,
    required this.onSyncNow,
    required this.budgetSubtitle,
    required this.budgetLabel,
    required this.onOpenBudget,
  });

  final bool cloudAvailable;
  final bool signedIn;
  final String userIdLabel;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenAccount;
  final String syncSubtitle;
  final VoidCallback onSyncNow;
  final String budgetSubtitle;
  final String budgetLabel;
  final VoidCallback onOpenBudget;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.manage_accounts),
            title: const Text('Cloud Account'),
            subtitle: Text(
              !cloudAvailable
                  ? 'Guest Mode — Cloud Not Configured in This Build'
                  : signedIn
                  ? userIdLabel
                  : 'Sign In to Enable Sync',
            ),
            trailing: cloudAvailable
                ? (signedIn
                      ? TextButton(
                          onPressed: onSignOut,
                          child: const Text('Sign Out'),
                        )
                      : TextButton(
                          onPressed: onSignIn,
                          child: const Text('Sign In'),
                        ))
                : const Chip(label: Text('Guest Mode')),
            onTap: onOpenAccount,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cloud_sync),
            title: const Text('Synchronization'),
            subtitle: Text(syncSubtitle),
            trailing: IconButton(
              tooltip: 'Sync Now',
              icon: const Icon(Icons.refresh),
              onPressed: onSyncNow,
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Monthly Budget'),
            subtitle: Text(budgetSubtitle),
            trailing: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                budgetLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            onTap: onOpenBudget,
          ),
        ],
      ),
    );
  }
}
