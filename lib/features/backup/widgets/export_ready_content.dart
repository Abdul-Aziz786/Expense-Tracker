import 'package:flutter/material.dart';

import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/features/backup/widgets/export_detail_row.dart';

class ExportReadyContent extends StatelessWidget {
  const ExportReadyContent({
    super.key,
    required this.result,
    required this.onShare,
    required this.onClose,
  });

  final ExportResult result;
  final Future<void> Function() onShare;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.check_circle_outline,
                      color: colors.onPrimaryContainer,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Export Ready',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Your file is saved on this device.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ExportDetailRow(
                icon: Icons.insert_drive_file_outlined,
                label: 'File',
                value: result.fileName,
              ),
              const SizedBox(height: 8),
              ExportDetailRow(
                icon: Icons.folder_outlined,
                label: 'Saved In',
                value: result.locationLabel,
              ),
              const SizedBox(height: 8),
              ExportDetailRow(
                icon: Icons.list_alt_outlined,
                label: 'Contains',
                value: result.contentsLabel,
              ),
              const SizedBox(height: 8),
              ExportDetailRow(
                icon: Icons.data_usage_outlined,
                label: 'Size',
                value: result.sizeLabel,
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(88, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: onClose,
                    child: const Text('Done'),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      onClose();
                      await onShare();
                    },
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share File'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
