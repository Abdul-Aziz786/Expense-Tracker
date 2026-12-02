import 'package:flutter/material.dart';

import 'package:expense_manager/features/common/widgets/app_dialog_actions.dart';
import 'package:expense_manager/features/common/widgets/app_dialog_header.dart';

/// Visual role of a dialog. Controls the tinted icon badge and primary action.
enum AppDialogTone { primary, danger, neutral }

extension _AppDialogToneX on AppDialogTone {
  ({Color container, Color foreground}) palette(ColorScheme colors) =>
      switch (this) {
        AppDialogTone.primary => (
          container: colors.primaryContainer,
          foreground: colors.onPrimaryContainer,
        ),
        AppDialogTone.danger => (
          container: colors.errorContainer,
          foreground: colors.onErrorContainer,
        ),
        AppDialogTone.neutral => (
          container: colors.secondaryContainer,
          foreground: colors.onSecondaryContainer,
        ),
      };
}

/// Shows a dialog with the app's modal scrim.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required Widget Function(BuildContext context) builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.56),
    builder: builder,
  );
}

/// A compact, action-first dialog used for confirmations and short inputs.
///
/// Keeps the two actions on the same row when space allows, with a clearly
/// subordinate secondary action and one filled primary action.
class AppAlertDialog extends StatelessWidget {
  const AppAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.icon,
    this.tone = AppDialogTone.primary,
    this.destructive = false,
  });

  final String title;
  final Widget content;
  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final IconData? icon;
  final AppDialogTone tone;

  /// Uses the error colour for the primary action, not just the icon badge.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = tone.palette(colors);
    final primaryColor = destructive ? colors.error : colors.primary;
    final onPrimaryColor = destructive ? colors.onError : colors.onPrimary;

    return Dialog(
      backgroundColor: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: colors.shadow.withValues(alpha: 0.24),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDialogHeader(
                        title: title,
                        icon: icon,
                        iconContainerColor: palette.container,
                        iconForegroundColor: palette.foreground,
                      ),
                      const SizedBox(height: 20),
                      DefaultTextStyle(
                        style:
                            theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ) ??
                            const TextStyle(),
                        child: content,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppDialogActions(
                cancelLabel: cancelLabel,
                confirmLabel: confirmLabel,
                onCancel: onCancel,
                onConfirm: onConfirm,
                outlineColor: colors.outlineVariant,
                primaryColor: primaryColor,
                onPrimaryColor: onPrimaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
