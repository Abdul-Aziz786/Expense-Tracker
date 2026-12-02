import 'package:flutter/material.dart';

import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/features/backup/widgets/export_ready_content.dart';

/// Prepares an export through the provider and presents the confirmation sheet.
/// Sharing stays an explicit second action owned by the caller.
Future<void> presentExportResult(
  BuildContext context, {
  required Future<ExportResult> Function() prepare,
  required Future<void> Function(ExportResult result) share,
}) async {
  try {
    final result = await prepare();
    if (!context.mounted) return;
    await showExportReadySheet(
      context,
      result: result,
      onShare: () async {
        try {
          await share(result);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('Share Failed: $e')));
          }
        }
      },
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export Failed: $e')));
    }
  }
}

/// Shows what an export contains, where it was saved, and how large it is.
/// Sharing is an explicit second step so the system share sheet never appears
/// unexpectedly.
Future<void> showExportReadySheet(
  BuildContext context, {
  required ExportResult result,
  required Future<void> Function() onShare,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    builder: (context) => ExportReadySheet(result: result, onShare: onShare),
  );
}

class ExportReadySheet extends StatelessWidget {
  const ExportReadySheet({
    super.key,
    required this.result,
    required this.onShare,
  });

  final ExportResult result;
  final Future<void> Function() onShare;

  @override
  Widget build(BuildContext context) {
    return ExportReadyContent(
      result: result,
      onShare: onShare,
      onClose: () => Navigator.of(context).pop(),
    );
  }
}
