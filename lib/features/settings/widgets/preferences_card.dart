part of '../settings_screen.dart';

class _SettingsPreferencesCard extends StatelessWidget {
  const _SettingsPreferencesCard({
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
    required this.appLockEnabled,
    required this.appLockSubtitle,
    required this.onAppLockChanged,
  });

  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;
  final bool appLockEnabled;
  final String appLockSubtitle;
  final ValueChanged<bool> onAppLockChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active),
            title: const Text('Budget Notifications'),
            subtitle: const Text('Alerts at 50%, 75%, 90% and over budget'),
            value: notificationsEnabled,
            onChanged: onNotificationsChanged,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.lock),
            title: const Text('App Lock'),
            subtitle: Text(appLockSubtitle),
            value: appLockEnabled,
            onChanged: onAppLockChanged,
          ),
          if (appLockEnabled)
            const ListTile(
              leading: Icon(Icons.verified_user_outlined),
              title: Text('Secured by your device'),
              subtitle: Text(
                'Manage your PIN, pattern, password or biometrics in '
                'Android Settings',
              ),
            ),
        ],
      ),
    );
  }
}
