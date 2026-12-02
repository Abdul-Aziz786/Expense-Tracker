import 'dart:io';

import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/core/services/backup_file_picker.dart';
import 'package:expense_manager/core/services/export_file_writer.dart';
import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/core/services/export_share_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

class _FakeBackupFilePicker implements BackupFilePicker {
  String? path;
  String contents = '';

  @override
  Future<String?> pickJsonPath() async => path;

  @override
  Future<String> read(String path) async => contents;
}

/// Verifies the Widget -> Provider -> Repository/data boundary for exports:
/// widgets pass only an [ExportKind]; the provider owns content, counts,
/// filenames, labels and the share command.
void main() {
  late AppDatabase db;
  late AppProvider app;
  late Directory storageRoot;
  late ShareParams? captured;
  late _FakeBackupFilePicker picker;

  setUp(() async {
    db = AppDatabase.memory();
    storageRoot = await Directory.systemTemp.createTemp('export_provider_test');
    captured = null;
    picker = _FakeBackupFilePicker();
    app = AppProvider(
      db,
      'test-device',
      backupFilePicker: picker,
      exportShare: ExportShareService(
        writer: DocumentsExportFileWriter(
          baseDirectory: () async => storageRoot,
        ),
        sender: (params) async => captured = params,
      ),
    );
    await app.initialize();

    final account = app.accounts.accounts.first;
    final category = app.categories.expenseCategories.first;
    for (final note in ['Provider Export', 'Other Export']) {
      await app.transactions.addTransaction(
        TransactionInput(
          amountCents: 1250,
          type: TransactionType.expense,
          categoryId: category.id,
          accountId: account.id,
          note: note,
          occurredAt: DateTime(2026, 11, 29),
        ),
      );
    }
  });

  tearDown(() async {
    app.dispose();
    await db.close();
    if (await storageRoot.exists()) await storageRoot.delete(recursive: true);
  });

  test('filtered CSV summary and sharing are owned by the provider', () async {
    await app.transactions.setFilter(
      const TransactionFilter(search: 'Provider Export'),
    );
    await pumpEventQueue(times: 5);

    final result = await app.backup.prepareExport(
      ExportKind.filteredTransactionsCsv,
    );

    expect(captured, isNull, reason: 'preparing must not open the share sheet');
    expect(result.contentsLabel, '1 Transaction in Current Filter');
    expect(result.fileName, startsWith('expense-manager-transactions_'));
    expect(result.fileName, endsWith('.csv'));
    expect(await result.file.readAsString(), contains('Provider Export'));
    expect(await result.file.readAsString(), isNot(contains('Other Export')));

    await app.backup.shareExport(result);
    expect(captured!.files!.single.path, result.file.path);
    expect(captured!.text, isNull);
  });

  test('all-history CSV summary uses the full repository count', () async {
    await app.transactions.setFilter(
      const TransactionFilter(search: 'Provider Export'),
    );
    await pumpEventQueue(times: 5);

    final result = await app.backup.prepareExport(
      ExportKind.allTransactionsCsv,
    );

    expect(result.contentsLabel, '2 Transactions in All History');
    expect(await result.file.readAsString(), contains('Other Export'));
  });

  test(
    'JSON backup summary counts transactions and supporting records',
    () async {
      final result = await app.backup.prepareExport(ExportKind.jsonBackup);

      expect(result.fileName, startsWith('expense-manager-backup_'));
      expect(result.fileName, endsWith('.json'));
      expect(result.contentsLabel, startsWith('2 Transactions, '));
      expect(result.contentsLabel, endsWith('Supporting Records'));
      expect(await result.file.readAsString(), contains('categoryBudgets'));
    },
  );

  test(
    'restore command owns picking, reading, validation and refresh',
    () async {
      final backup = await app.backup.exportJson();
      picker
        ..path = '/tmp/backup.json'
        ..contents = backup;

      final restored = await app.backup.restoreBackupFromPickedFile();

      expect(restored, isTrue);
      expect((await db.transactionsDao.allActive()).length, 2);
    },
  );

  test('cancelling the restore picker is a no-op', () async {
    picker.path = null;

    expect(await app.backup.restoreBackupFromPickedFile(), isFalse);
    expect((await db.transactionsDao.allActive()).length, 2);
  });
}
