import 'package:flutter/material.dart';

import 'package:expense_manager/providers/goals_view_model.dart';
import 'package:expense_manager/core/focus_utils.dart';
import 'package:expense_manager/features/common/widgets/app_dialog.dart';

Future<void> showGoalContributionDialog(
  BuildContext context,
  GoalsViewModel goals,
  String currencyCode,
  String goalId,
) async {
  final controller = TextEditingController();
  final ok = await showAppDialog<bool>(
    context: context,
    builder: (dialogContext) => AppAlertDialog(
      icon: Icons.savings_outlined,
      tone: AppDialogTone.neutral,
      title: 'Add to Goal',
      content: TextField(
        onTapOutside: unfocusOnTapOutside,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: 'Amount ($currencyCode)'),
      ),
      cancelLabel: 'Cancel',
      confirmLabel: 'Add',
      onCancel: () => Navigator.pop(dialogContext, false),
      onConfirm: () => Navigator.pop(dialogContext, true),
    ),
  );
  if (ok == true) {
    await goals.contributeToGoalFromText(goalId, controller.text);
  }
}
