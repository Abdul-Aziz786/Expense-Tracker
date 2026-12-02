import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
    'a local write keeps its row and outbox entry after reopening',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'expense-outbox-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });
      final file = File('${directory.path}/expense.sqlite');
      const note = 'Offline Restart Note';
      late String transactionId;

      final first = AppDatabase(NativeDatabase(file));
      try {
        final accounts = AccountRepository(first, 'restart-device');
        final categories = CategoryRepository(first, 'restart-device');
        final transactions = TransactionRepository(first, 'restart-device');
        await accounts.seedDefaults();
        await categories.seedDefaults();

        final account = (await accounts.all()).first;
        final category = (await categories.all()).first;
        transactionId = await transactions.add(
          TransactionInput(
            amountCents: 1250,
            type: TransactionType.expense,
            categoryId: category.id,
            accountId: account.id,
            note: note,
            occurredAt: DateTime(2026, 11, 29, 10, 30),
          ),
        );

        final queued = (await first.syncQueueDao.all())
            .where((row) => row.entityId == transactionId)
            .toList();
        expect(
          queued,
          isNotEmpty,
          reason: 'the local write must enter the outbox',
        );
      } finally {
        await first.close();
      }

      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);

      final restored = await (reopened.select(
        reopened.transactions,
      )..where((row) => row.id.equals(transactionId))).getSingle();
      expect(restored.note, note);

      final requeued = (await reopened.syncQueueDao.all())
          .where((row) => row.entityId == transactionId)
          .toList();
      expect(requeued, isNotEmpty, reason: 'the outbox must survive a restart');
    },
  );
}
