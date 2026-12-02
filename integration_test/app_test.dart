// Full CRUD integration flow.
//
// Device variant: replace `createMemoryDatabase()` with `AppDatabase.open()`
// (after Supabase/keystore initialization in `main()`), call `app.main()` in
// the test body and drive the same widgets on a connected device/emulator.
// This host-safe variant builds the production provider tree with an in-memory
// encrypted-schema database so it also passes without credentials or a device.
//
// Run: flutter test integration_test/app_test.dart

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/integration_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('create, view, edit and delete a transaction through the UI', (
    tester,
  ) async {
    final db = createMemoryDatabase();
    final harnesses = <IntegrationHarness>[];
    var harness = await createHarness(db: db, closeDatabaseOnDispose: false);
    harnesses.add(harness);

    Future<void> pumpFreshApp(IntegrationHarness next) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      harnesses.add(next);
      await tester.pumpWidget(next.buildApp());
      await tester.pumpAndSettle();
    }

    Future<void> goTo(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(BottomAppBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> selectDropdown(int index, String option) async {
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(index));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    Future<String> rowIdFor(String note) async {
      final rows = await harness.transactions.allActive();
      return rows.singleWhere((row) => row.note == note).id;
    }

    Future<void> tapPrimaryButton(String label) async {
      // Text selection handles sit in an overlay above the form and can
      // intercept taps aimed at the save button. Dismiss focus first.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      // The form pops only after the async save finishes; wait for that rather
      // than assuming a single pumpAndSettle is enough on a real device.
      for (var i = 0; i < 20 && tester.any(button); i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
    }

    try {
      await tester.pumpWidget(harness.buildApp());
      await tester.pumpAndSettle();

      // 1. Launch app, wait for dashboard.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Dashboard'),
        ),
        findsOneWidget,
      );
      expect(harness.app.initialized, isTrue);
      expect(harness.app.snapshot.monthExpense, 0);
      expect(harness.app.snapshot.balanceCents, 0);
      expect(harness.app.transactions.recent, isEmpty);
      expect(find.text('Total balance'), findsOneWidget);

      // 2. Create through the dashboard FAB.
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsNWidgets(2));

      // Exercise the type selector explicitly (Expense is the default).
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expense'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '12.34');
      await selectDropdown(0, 'Food');
      await selectDropdown(1, 'Bank Account');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Integration lunch',
      );
      await tapPrimaryButton('Add transaction');

      final createdId = await rowIdFor('Integration lunch');

      // 3. View: dashboard totals/insights and history both reflect the row.
      expect(
        harness.app.transactions.recent.map((row) => row.id),
        contains(createdId),
      );
      expect(
        harness.app.transactions.history.map((row) => row.note),
        contains('Integration lunch'),
      );
      expect(harness.app.snapshot.monthExpense, 1234);
      expect(harness.app.snapshot.balanceCents, -1234);
      expect(
        harness.app.snapshot.insights.map((insight) => insight.title),
        contains('Top category'),
      );
      expect(find.textContaining(AppFormatters.money(1234)), findsWidgets);

      await goTo('Transactions');
      final createdTile = find.ancestor(
        of: find.text('Integration lunch'),
        matching: find.byType(ListTile),
      );
      expect(createdTile, findsOneWidget);
      expect(
        find.descendant(of: createdTile, matching: find.textContaining('Food')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: createdTile,
          matching: find.textContaining('Bank Account'),
        ),
        findsOneWidget,
      );

      // 4. Edit: amount, category, account and note change everywhere.
      await tester.tap(createdTile);
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), '27.80');
      await selectDropdown(0, 'Travel');
      await selectDropdown(1, 'Wallet');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Integration dinner',
      );
      await tapPrimaryButton('Save changes');

      expect(find.text('Integration lunch'), findsNothing);
      final editedTile = find.ancestor(
        of: find.text('Integration dinner'),
        matching: find.byType(ListTile),
      );
      expect(editedTile, findsOneWidget);
      expect(
        find.descendant(
          of: editedTile,
          matching: find.textContaining('Wallet'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: editedTile, matching: find.textContaining('27.80')),
        findsOneWidget,
      );

      final edited = await harness.transactions.find(createdId);
      expect(edited, isNotNull);
      expect(edited!.amountCents, 2780);
      expect(edited.type, TransactionType.expense.name);
      expect(harness.app.categories.categoryName(edited.categoryId), 'Travel');
      expect(harness.app.accounts.accountName(edited.accountId), 'Wallet');

      await goTo('Dashboard');
      expect(harness.app.snapshot.monthExpense, 2780);
      expect(harness.app.snapshot.balanceCents, -2780);
      expect(find.textContaining(AppFormatters.money(2780)), findsWidgets);
      expect(
        harness.app.snapshot.insights
            .map((insight) => insight.detail)
            .join(' '),
        contains('Travel is your highest expense category'),
      );

      // 6a. Persistence: pump a fresh app/providers over the same database.
      final restarted = await createHarness(
        db: db,
        closeDatabaseOnDispose: false,
      );
      await pumpFreshApp(restarted);
      harness = restarted;
      expect(
        harness.app.transactions.recent.map((row) => row.note),
        contains('Integration dinner'),
      );
      expect(harness.app.snapshot.monthExpense, 2780);
      expect(harness.app.snapshot.balanceCents, -2780);
      await goTo('Transactions');
      expect(
        find.ancestor(
          of: find.text('Integration dinner'),
          matching: find.byType(ListTile),
        ),
        findsOneWidget,
      );
      await goTo('Dashboard');

      // 5. Delete via swipe + confirmation dialog.
      await goTo('Transactions');
      final dismissible = find.ancestor(
        of: find.text('Integration dinner'),
        matching: find.byType(Dismissible),
      );
      await tester.drag(dismissible, const Offset(-360, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete transaction?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Integration dinner'), findsNothing);
      final deleted = await harness.transactions.find(createdId);
      expect(deleted, isNotNull);
      expect(deleted!.deletedAt, isNotNull);
      expect(deleted.syncStatus, SyncStatus.pendingDelete.name);

      await goTo('Dashboard');
      expect(harness.app.snapshot.monthExpense, 0);
      expect(harness.app.snapshot.balanceCents, 0);
      expect(harness.app.snapshot.insights, isEmpty);

      // 6b. The deletion and restored totals also survive a fresh app pump.
      final afterDelete = await createHarness(
        db: db,
        closeDatabaseOnDispose: false,
      );
      await pumpFreshApp(afterDelete);
      harness = afterDelete;
      expect(harness.app.snapshot.monthExpense, 0);
      expect(harness.app.snapshot.balanceCents, 0);
      expect(find.text('Integration dinner'), findsNothing);
      await goTo('Transactions');
      expect(find.text('Nothing here yet'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      for (final opened in harnesses) {
        opened.disposeProviders();
      }
      await db.close();
    }
  });
}
