import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/features/recurring/widgets/recurring_rule_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Regressions found by the Appium recurring/accounts specs.
void main() {
  late AppDatabase db;
  late AppProvider app;

  // Built inside each testWidgets body (its fake-async zone), like the other
  // widget suites; a database opened in setUp never completes there.
  Future<void> setup() async {
    db = AppDatabase.memory();
    app = AppProvider(db, 'test-device');
    await app.initialize();
  }

  // Matches the other widget suites: disposing the provider's stream bridge
  // inside the fake-async zone never completes, so only the database closes.
  Future<void> teardown() => db.close();

  Future<void> openEditor(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiProvider(
        providers: appStateProviders(app),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showRecurringRuleEditor(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('an incomplete rule shows its error inside the sheet', (
    tester,
  ) async {
    await setup();
    await openEditor(tester);
    await tester.ensureVisible(find.text('Create Rule'));
    await tester.tap(find.text('Create Rule'));
    await tester.pumpAndSettle();

    // Previously a SnackBar on the page beneath the modal sheet: not visible.
    expect(find.byType(SnackBar), findsNothing);
    final error = find.text('Fill in a name, amount, category and account');
    expect(error, findsOneWidget);
    expect(
      find.ancestor(of: error, matching: find.byType(BottomSheet)),
      findsOneWidget,
    );
    expect(await db.recurringDao.all(), isEmpty);
    await teardown();
  });

  testWidgets('a new rule defaults to the default account', (tester) async {
    await setup();
    await app.accounts.saveAccount(
      name: 'Appium Wallet',
      type: AccountType.wallet,
      currencyCode: 'INR',
    );
    expect(app.accounts.accounts.first.name, 'Appium Wallet');

    await openEditor(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Rent');
    await tester.enterText(
      find.widgetWithText(TextField, 'Amount (INR)'),
      '100',
    );
    await tester.ensureVisible(find.text('Create Rule'));
    await tester.tap(find.text('Create Rule'));
    await tester.pumpAndSettle();

    final rules = await db.recurringDao.all();
    final cash = app.accounts.accounts.singleWhere((a) => a.name == 'Cash');
    expect(rules.single.accountId, cash.id);
    await teardown();
  });
}
