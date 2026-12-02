import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('swipe delete removes the row without a Dismissible error', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    final app = AppProvider(db, 'test-device');
    addTearDown(app.dispose);
    addTearDown(db.close);
    await app.initialize();
    await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 1999,
        type: TransactionType.expense,
        categoryId: app.categories.categories.first.id,
        accountId: app.accounts.accounts.first.id,
        note: 'Swipe delete me',
        occurredAt: DateTime(2026, 1, 1),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: appStateProviders(app),
        child: const MaterialApp(home: TransactionListScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Swipe delete me'), findsOneWidget);

    await tester.drag(find.byType(Dismissible).first, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete Transaction?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Swipe delete me'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Swipe delete me'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
