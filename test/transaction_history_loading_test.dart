import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Delays every history page read so the loader state is observable.
class _SlowTransactionRepository extends TransactionRepository {
  _SlowTransactionRepository(super.db, super.deviceId);

  @override
  Future<List<Transaction>> page(
    TransactionFilter filter, {
    required int offset,
    required int limit,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return super.page(filter, offset: offset, limit: limit);
  }
}

AppProvider _slowHistoryApp(AppDatabase db) => AppProvider(
  db,
  'test-device',
  transactionRepository: _SlowTransactionRepository(db, 'test-device'),
);

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('history shows an animated loader while a page loads', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    final app = _slowHistoryApp(db);
    addTearDown(() async {
      app.dispose();
      await db.close();
    });
    await app.initialize();
    await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 1234,
        type: TransactionType.expense,
        categoryId: app.categories.categories.first.id,
        accountId: app.accounts.accounts.first.id,
        note: 'Loader row',
        occurredAt: DateTime(2026, 1, 1),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: appStateProviders(app),
        child: const MaterialApp(home: TransactionListScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading…'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Loader row'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a reset during an in-flight page fetch still loads page one', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    final app = _slowHistoryApp(db);
    addTearDown(app.dispose);
    await app.initialize();
    await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 1234,
        type: TransactionType.expense,
        categoryId: app.categories.categories.first.id,
        accountId: app.accounts.accounts.first.id,
        note: 'Loader row',
        occurredAt: DateTime(2026, 1, 1),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: appStateProviders(app),
        child: const MaterialApp(home: TransactionListScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Changing the filter while the first request is in flight invalidates its
    // generation; the list must kick a fresh request instead of spinning.
    await tester.runAsync(
      () =>
          app.transactions.setFilter(const TransactionFilter(search: 'Loader')),
    );
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Loader row'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
