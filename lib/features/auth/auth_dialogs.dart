import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/features/common/widgets/app_dialog.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';

/// Explains the first-run cloud choice before the sign-in form opens.
Future<bool?> showFirstRunCloudDialog(
  BuildContext context, {
  required bool signUp,
}) {
  return showAppDialog<bool>(
    context: context,
    builder: (context) => AppAlertDialog(
      icon: Icons.cloud_outlined,
      title: signUp
          ? 'Create a Cloud Account?'
          : 'Sign In to Your Cloud Account?',
      content: const Text(
        'Guest data on this device is local only. After sign-in you can sync '
        'it to this account or keep it local only until you sign out.',
      ),
      cancelLabel: 'Cancel',
      confirmLabel: signUp ? 'Yes, Create Account' : 'Yes, Sign In',
      onCancel: () => Navigator.of(context).pop(false),
      onConfirm: () => Navigator.of(context).pop(true),
    ),
  );
}

/// Confirms that the user understands guest mode stays on this device.
Future<bool?> showFirstRunGuestDialog(BuildContext context) {
  return showAppDialog<bool>(
    context: context,
    builder: (context) => AppAlertDialog(
      icon: Icons.smartphone_outlined,
      title: 'Continue as Guest?',
      content: const Text(
        'Everything is saved only on this device and works offline. Cloud '
        'sync is off. If you sign in later, you can choose to sync it or keep '
        'it local only until you sign out.',
      ),
      cancelLabel: 'Cancel',
      confirmLabel: 'Yes, Continue as Guest',
      onCancel: () => Navigator.of(context).pop(false),
      onConfirm: () => Navigator.of(context).pop(true),
    ),
  );
}

/// Stronger warning shown when a guest already has local data and asks to
/// sign in or sign up. Guest rows are never silently uploaded or retagged.
Future<bool?> showGuestToCloudWarningDialog(
  BuildContext context, {
  required bool signUp,
}) {
  return showAppDialog<bool>(
    context: context,
    builder: (context) => AppAlertDialog(
      icon: Icons.warning_amber_rounded,
      tone: AppDialogTone.danger,
      destructive: true,
      title: signUp ? 'Sign Up With Guest Data' : 'Sign In With Guest Data',
      content: const Text(
        'Guest transactions are local only and are never uploaded '
        'automatically. After sign-in you can sync them to this account or '
        'keep them on this device until you sign out.',
      ),
      cancelLabel: 'Cancel',
      confirmLabel: signUp ? 'Create Account' : 'Sign In',
      onCancel: () => Navigator.of(context).pop(false),
      onConfirm: () => Navigator.of(context).pop(true),
    ),
  );
}

/// Asked only after a successful sign-in when guest rows were captured first.
/// Declining keeps them on-device and local-only until the next sign-out.
Future<bool?> showPostSignInSyncDialog(BuildContext context) {
  return showAppDialog<bool>(
    context: context,
    builder: (context) => AppAlertDialog(
      icon: Icons.cloud_upload_outlined,
      title: 'Sync Guest Data?',
      content: const Text(
        'Your guest transactions are still on this device. Sync them to this '
        'account now, or keep them local only until you sign out.',
      ),
      cancelLabel: 'Not Now',
      confirmLabel: 'Sync Now',
      onCancel: () => Navigator.of(context).pop(false),
      onConfirm: () => Navigator.of(context).pop(true),
    ),
  );
}

/// Single entry point for sign-in links outside the first-run chooser.
Future<void> openAuthScreen(BuildContext context, {bool signUp = false}) async {
  final guest = context.read<AuthViewModel>().state == AuthState.guest;
  if (guest) {
    final confirmed = await showGuestToCloudWarningDialog(
      context,
      signUp: signUp,
    );
    if (confirmed != true || !context.mounted) return;
  }
  if (!context.mounted) return;
  await Navigator.of(context)
      .pushNamed('/auth', arguments: AuthScreenArgs(signUp: signUp));
}
