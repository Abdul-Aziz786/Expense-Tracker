import 'dart:convert';
import 'dart:io';

import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/services/export_file_writer.dart';
import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/core/services/export_share_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  late Directory storageRoot;
  late Directory shareRoot;
  late ShareParams? captured;

  setUp(() async {
    storageRoot = await Directory.systemTemp.createTemp('export_share_test');
    shareRoot = await Directory.systemTemp.createTemp('export_share_copy_test');
    captured = null;
  });

  tearDown(() async {
    if (await storageRoot.exists()) await storageRoot.delete(recursive: true);
    if (await shareRoot.exists()) await shareRoot.delete(recursive: true);
  });

  ExportShareService service() => ExportShareService(
    writer: DocumentsExportFileWriter(baseDirectory: () async => storageRoot),
    sender: (params) async => captured = params,
  );

  test(
    'CSV export is saved first and shared only after the user chooses to share',
    () async {
      final content = StringBuffer('Date,Type,Category,Account,Amount,Note\n');
      for (var i = 1; i <= 10000; i++) {
        content.writeln('2026-07-01,Expense,Food,Cash,1.00,Row $i');
      }
      final csv = content.toString();

      final ExportResult result = await service().prepareExport(
        csv,
        name: 'expense-manager-transactions',
        extension: 'csv',
        contentsLabel: '10000 Transactions in Current Filter',
        subject: 'Expense Manager transactions',
      );

      expect(captured, isNull, reason: 'the share sheet must not open yet');
      expect(result.fileName, startsWith('expense-manager-transactions_'));
      expect(result.fileName, endsWith('.csv'));
      expect(result.locationLabel, 'Documents/$exportFolderName');
      expect(result.contentsLabel, '10000 Transactions in Current Filter');
      expect(result.byteCount, utf8.encode(csv).length);

      final file = result.file;
      expect(await file.exists(), isTrue);
      expect(await file.readAsString(), csv);
      expect(file.parent.path, endsWith(exportFolderName));
      expect(file.parent.parent.path, storageRoot.path);
      expect(await File('${file.path}.part').exists(), isFalse);

      await service().shareExport(result);

      expect(captured, isNotNull);
      expect(captured!.text, isNull, reason: 'large text can be truncated');
      expect(captured!.subject, 'Expense Manager transactions');
      expect(captured!.files, hasLength(1));
      expect(captured!.files!.single.path, file.path);
    },
  );

  test('JSON backup is stored in the app folder with the json extension', () async {
    final content =
        '{"version":1,"notes":[${List.generate(5000, (i) => '"row-$i"').join(',')}]}';

    final result = await service().prepareExport(
      content,
      name: 'expense-manager-backup',
      extension: 'json',
      contentsLabel: '220 Transactions, 26 Supporting Records',
      subject: 'Expense Manager backup',
    );

    expect(captured, isNull);
    expect(result.locationLabel, 'Documents/$exportFolderName');
    expect(result.contentsLabel, '220 Transactions, 26 Supporting Records');
    final file = result.file;
    expect(await file.readAsString(), content);
    expect(file.path, endsWith('.json'));

    await service().shareExport(result);
    expect(captured!.files!.single.path, file.path);
    expect(captured!.text, isNull);
  });

  test('Android writer saves to the app-named Downloads folder and keeps a shareable copy', () async {
    final calls = <Map<String, String>>[];
    final writer = AndroidDownloadsExportFileWriter(
      downloadSaver: (fileName, content, folderName) async {
        calls.add({
          'fileName': fileName,
          'content': content,
          'folderName': folderName,
        });
        return 'content://downloads/$fileName';
      },
      shareDirectory: () async => shareRoot,
    );

    expect(writer.locationLabel, 'Download/$exportFolderName');

    final file = await writer.write(
      'expense-manager-backup_test.json',
      '{"v":1}',
    );

    expect(calls, hasLength(1));
    expect(calls.single['fileName'], 'expense-manager-backup_test.json');
    expect(calls.single['content'], '{"v":1}');
    expect(calls.single['folderName'], exportFolderName);
    expect(await file.readAsString(), '{"v":1}');
    expect(file.parent.path, endsWith('export_share'));
    expect(await File('${file.path}.part').exists(), isFalse);
  });
}
