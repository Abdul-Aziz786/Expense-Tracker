import 'package:flutter/material.dart';

class AppDialogActions extends StatelessWidget {
  const AppDialogActions({
    super.key,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    required this.outlineColor,
    required this.primaryColor,
    required this.onPrimaryColor,
  });

  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final Color outlineColor;
  final Color primaryColor;
  final Color onPrimaryColor;

  @override
  Widget build(BuildContext context) {
    final actionShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 12,
      runSpacing: 8,
      children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(88, 48),
            shape: actionShape,
            side: BorderSide(color: outlineColor),
          ),
          onPressed: onCancel,
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(88, 48),
            backgroundColor: primaryColor,
            foregroundColor: onPrimaryColor,
            shape: actionShape,
          ),
          onPressed: onConfirm,
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
