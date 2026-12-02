part of '../settings_screen.dart';

class _SettingsClearDataDialog extends StatelessWidget {
  const _SettingsClearDataDialog({
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return AppAlertDialog(
      icon: Icons.delete_forever_outlined,
      tone: AppDialogTone.danger,
      destructive: true,
      title: 'Clear All Local Data?',
      content: const Text(
        'This permanently deletes every transaction, account, category, '
        'budget and goal stored on this device. Export a backup first if you '
        'may need it later.',
      ),
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete Everything',
      onCancel: onCancel,
      onConfirm: onConfirm,
    );
  }
}
