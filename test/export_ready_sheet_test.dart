import 'dart:io';

import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/features/backup/export_ready_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late ExportResult result;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('export_ready_sheet_test');
    final file = File('${tempDir.path}${Platform.pathSeparator}backup.json')
      ..writeAsStringSync('{"version":1}');
    result = ExportResult(
      file: file,
      fileName: 'expense-manager-backup_2026-11-28.json',
      locationLabel: 'Download/Expense Manager',
      contentsLabel: '220 Transactions, 26 Supporting Records',
      byteCount: await file.length(),
      subject: 'Expense Manager backup',
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Widget harness({required Future<void> Function() onShare}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showExportReadySheet(
                context,
                result: result,
                onShare: onShare,
              ),
              child: const Text('Open Export Details'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows what was saved before opening any share sheet', (
    tester,
  ) async {
    var shared = 0;
    await tester.pumpWidget(harness(onShare: () async => shared++));

    await tester.tap(find.text('Open Export Details'));
    await tester.pumpAndSettle();

    expect(find.text('Export Ready'), findsOneWidget);
    expect(find.text('Your file is saved on this device.'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('expense-manager-backup_2026-11-28.json'), findsOneWidget);
    expect(find.text('Saved In'), findsOneWidget);
    expect(find.text('Download/Expense Manager'), findsOneWidget);
    expect(find.text('Contains'), findsOneWidget);
    expect(
      find.text('220 Transactions, 26 Supporting Records'),
      findsOneWidget,
    );
    expect(find.text('Size'), findsOneWidget);
    expect(find.text('13 B'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Share File'), findsOneWidget);
    expect(shared, 0, reason: 'opening details must not share immediately');
  });

  testWidgets('Done closes the sheet without sharing', (tester) async {
    var shared = 0;
    await tester.pumpWidget(harness(onShare: () async => shared++));
    await tester.tap(find.text('Open Export Details'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Export Ready'), findsNothing);
    expect(shared, 0);
  });

  testWidgets('Share File is an explicit second action', (tester) async {
    var shared = 0;
    await tester.pumpWidget(harness(onShare: () async => shared++));
    await tester.tap(find.text('Open Export Details'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share File'));
    await tester.pumpAndSettle();

    expect(find.text('Export Ready'), findsNothing);
    expect(shared, 1);
  });

  testWidgets('presentExportResult only forwards provider commands', (
    tester,
  ) async {
    var prepared = 0;
    var shared = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => FilledButton(
                onPressed: () => presentExportResult(
                  context,
                  prepare: () async {
                    prepared++;
                    return result;
                  },
                  share: (export) async {
                    expect(export, result);
                    shared++;
                  },
                ),
                child: const Text('Prepare Export'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Prepare Export'));
    await tester.pumpAndSettle();

    expect(prepared, 1);
    expect(shared, 0);
    expect(find.text('Export Ready'), findsOneWidget);

    await tester.tap(find.text('Share File'));
    await tester.pumpAndSettle();
    expect(shared, 1);
  });
}
