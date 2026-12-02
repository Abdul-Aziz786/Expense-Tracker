import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/backup_view_model.dart';
import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/features/backup/export_ready_sheet.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _presentExport(ExportKind kind) async {
    final backup = context.read<BackupViewModel>();
    setState(() => _busy = true);
    await presentExportResult(
      context,
      prepare: () => backup.prepareExport(kind),
      share: backup.shareExport,
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _exportJson() => _presentExport(ExportKind.jsonBackup);

  Future<void> _exportCsv({required bool filtered}) => _presentExport(
    filtered
        ? ExportKind.filteredTransactionsCsv
        : ExportKind.allTransactionsCsv,
  );

  Future<void> _importJson() async {
    final backup = context.read<BackupViewModel>();
    setState(() => _busy = true);
    try {
      final restored = await backup.restoreBackupFromPickedFile();
      if (restored && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup Restored Successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Export')),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Backups are plain JSON files containing all transactions, '
                      'accounts, categories, budgets and goals. Restore validates '
                      'the whole file before replacing any local data.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'Backup'),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.backup),
                        title: const Text('Export JSON Backup'),
                        subtitle: const Text(
                          'Full Backup for Restore or Transfer',
                        ),
                        onTap: _exportJson,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.restore),
                        title: const Text('Restore from JSON'),
                        subtitle: const Text('Replaces All Local Data'),
                        onTap: _importJson,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'Export'),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.table_chart),
                        title: const Text('All Transactions as CSV'),
                        subtitle: const Text(
                          'Open in Excel, Sheets or Numbers',
                        ),
                        onTap: () => _exportCsv(filtered: false),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.filter_alt),
                        title: const Text('Filtered Transactions as CSV'),
                        subtitle: const Text(
                          'Exports the current history filters',
                        ),
                        onTap: () => _exportCsv(filtered: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
