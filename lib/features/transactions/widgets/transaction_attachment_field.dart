import 'package:flutter/material.dart';

/// Attachment row; the display name is derived by the screen so this widget
/// only renders state and forwards pick/clear intents.
class TransactionAttachmentField extends StatelessWidget {
  const TransactionAttachmentField({
    super.key,
    required this.attachmentName,
    required this.onPick,
    required this.onClear,
  });

  final String? attachmentName;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.attach_file),
      title: Text(
        attachmentName ?? 'Add Attachment (Optional)',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: attachmentName == null
          ? null
          : IconButton(icon: const Icon(Icons.close), onPressed: onClear),
      onTap: onPick,
    );
  }
}
