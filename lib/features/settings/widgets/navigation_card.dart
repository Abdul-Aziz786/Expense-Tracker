part of '../settings_screen.dart';

class _SettingsNavigationCard extends StatelessWidget {
  const _SettingsNavigationCard({
    required this.onOpenAccounts,
    required this.onOpenGoals,
    required this.onOpenCategories,
    required this.onOpenRecurring,
    required this.onOpenBackup,
  });

  final VoidCallback onOpenAccounts;
  final VoidCallback onOpenGoals;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenRecurring;
  final VoidCallback onOpenBackup;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.account_balance_wallet),
            title: const Text('Accounts & Wallets'),
            subtitle: const Text('Balances, Currencies and Defaults'),
            onTap: onOpenAccounts,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.savings),
            title: const Text('Savings Goals'),
            subtitle: const Text('Track progress and contributions'),
            onTap: onOpenGoals,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Custom Categories'),
            subtitle: const Text('Add, rename or archive categories'),
            onTap: onOpenCategories,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.repeat),
            title: const Text('Recurring Rules'),
            subtitle: const Text('Manage automatic transactions'),
            onTap: onOpenRecurring,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Export'),
            subtitle: const Text('JSON backup, restore and CSV export'),
            onTap: onOpenBackup,
          ),
        ],
      ),
    );
  }
}
