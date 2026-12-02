import 'dart:convert';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/models/transaction_models.dart';

import 'package:expense_manager/core/services/backup_file_picker.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/core/services/export_share_service.dart';

/// Actions for backup, export, import and local reset.
class BackupViewModel extends ChangeNotifier {
  BackupViewModel(
    this._backup,
    this._transactions,
    this._settings,
    this._share,
    this._picker, {
    required TransactionFilter Function() filterSource,
    this.onAfterImport,
  }) : _currentFilter = filterSource;

  final BackupService _backup;
  final TransactionRepository _transactions;
  final SettingsRepository _settings;
  final ExportShareService _share;
  final BackupFilePicker _picker;
  final TransactionFilter Function() _currentFilter;
  Future<void> Function()? onAfterImport;

  static const _supportingKeys = <String>[
    'accounts',
    'categories',
    'budgets',
    'categoryBudgets',
    'recurringRules',
    'goals',
  ];

  Future<JsonExport> exportJsonWithCounts() async {
    final data = await _backup.exportJson();
    return JsonExport(
      content: const JsonEncoder.withIndent('  ').convert(data),
      transactionCount: (data['transactions'] as List).length,
      supportingCount: _supportingKeys.fold<int>(
        0,
        (sum, key) => sum + (data[key] as List).length,
      ),
    );
  }

  Future<String> exportJson() async => (await exportJsonWithCounts()).content;

  Future<CsvExport> exportCsvWithCount({bool filtered = false}) async {
    final rows = filtered
        ? await _transactions.allMatching(_currentFilter())
        : await _transactions.allActive();
    return CsvExport(
      content: await _backup.exportCsv(rows),
      rowCount: rows.length,
    );
  }

  Future<String> exportCsv({bool filtered = false}) async =>
      (await exportCsvWithCount(filtered: filtered)).content;

  Future<ExportResult> prepareExportFile(
    String content, {
    required String name,
    required String extension,
    required String contentsLabel,
    String? subject,
  }) => _share.prepareExport(
    content,
    name: name,
    extension: extension,
    contentsLabel: contentsLabel,
    subject: subject,
  );

  Future<ExportResult> prepareExport(ExportKind kind) async {
    switch (kind) {
      case ExportKind.jsonBackup:
        final export = await exportJsonWithCounts();
        return prepareExportFile(
          export.content,
          name: 'expense-manager-backup',
          extension: 'json',
          subject: 'Expense Manager backup',
          contentsLabel:
              '${exportCountLabel(export.transactionCount, 'Transaction')}, '
              '${exportCountLabel(export.supportingCount, 'Supporting Record')}',
        );
      case ExportKind.allTransactionsCsv:
      case ExportKind.filteredTransactionsCsv:
        final filtered = kind == ExportKind.filteredTransactionsCsv;
        final export = await exportCsvWithCount(filtered: filtered);
        return prepareExportFile(
          export.content,
          name: 'expense-manager-transactions',
          extension: 'csv',
          subject: 'Expense Manager transactions',
          contentsLabel:
              '${exportCountLabel(export.rowCount, 'Transaction')} '
              '${filtered ? 'in Current Filter' : 'in All History'}',
        );
    }
  }

  Future<void> shareExport(ExportResult result) => _share.shareExport(result);

  Future<void> importJson(String raw) async {
    await _backup.importJson(raw);
    await onAfterImport?.call();
    notifyListeners();
  }

  Future<bool> restoreBackupFromPickedFile() async {
    final path = await _picker.pickJsonPath();
    if (path == null) return false;
    await importJson(await _picker.read(path));
    return true;
  }

  Future<void> clearLocalData() async {
    await _settings.resetLocalData();
    await onAfterImport?.call();
    notifyListeners();
  }
}
