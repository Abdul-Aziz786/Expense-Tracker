import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/features/common/widgets/app_dialog.dart';
import 'package:expense_manager/features/common/widgets/transaction_tile.dart';
import 'package:expense_manager/data/models/transaction_history_item.dart';

/// Renders one projected history row and forwards edit/delete/undo intents.
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onUndoDelete,
  });

  final TransactionHistoryItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUndoDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            if (context.mounted) onEdit();
            return false;
          }
          return showAppDialog<bool>(
            context: context,
            builder: (dialogContext) => AppAlertDialog(
              icon: Icons.delete_outline,
              tone: AppDialogTone.danger,
              destructive: true,
              title: 'Delete Transaction?',
              content: Text(
                '${item.title} '
                '(${AppFormatters.money(item.amountCents, currencyCode: item.currencyCode)}) '
                'will be moved to the trash and synced as a deletion.',
              ),
              cancelLabel: 'Cancel',
              confirmLabel: 'Delete',
              onCancel: () => Navigator.pop(dialogContext, false),
              onConfirm: () => Navigator.pop(dialogContext, true),
            ),
          );
        },
        background: Container(
          color: Colors.blue.shade700,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 24),
          child: const Icon(Icons.edit, color: Colors.white),
        ),
        secondaryBackground: Container(
          color: Theme.of(context).colorScheme.error,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        onDismissed: (direction) {
          onDelete();
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Transaction Deleted'),
              action: SnackBarAction(label: 'Undo', onPressed: onUndoDelete),
            ),
          );
        },
        child: TransactionTile(
          title: item.title,
          type: item.type,
          amountCents: item.amountCents,
          occurredAt: item.occurredAt,
          categoryName: item.categoryName,
          accountName: item.accountName,
          iconName: item.iconName,
          colorValue: item.colorValue,
          currencyCode: item.currencyCode,
          onTap: () {
            if (context.mounted) onEdit();
          },
        ),
      ),
    );
  }
}
