import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

typedef _Harness = ({
  AppDatabase db,
  AppProvider app,
  SyncViewModel sync,
  AuthViewModel auth,
  AppLockViewModel lock,
});

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<_Harness> setup() async {
    final db = AppDatabase.memory();
    final app = AppProvider(db, 'test-device');
    await app.initialize();
    final sync = SyncViewModel(db, null);
    await sync.initialize();
    final auth = AuthViewModel(null, SettingsRepository(db), (_) async {});
    await auth.restore();
    final lock = AppLockViewModel(
      SettingsRepository(db),
      LocalAuthentication(),
    );
    return (db: db, app: app, sync: sync, auth: auth, lock: lock);
  }

  Widget wrap(_Harness s, Widget child) => MultiProvider(
    providers: [
      ...appStateProviders(s.app),
      ChangeNotifierProvider<SyncViewModel>.value(value: s.sync),
      ChangeNotifierProvider<AuthViewModel>.value(value: s.auth),
      ChangeNotifierProvider<AppLockViewModel>.value(value: s.lock),
    ],
    child: MaterialApp(
      home: child,
      routes: {'/auth': (_) => const AuthScreen()},
    ),
  );

  Finder amountField() =>
      find.widgetWithText(TextFormField, 'Amount ($defaultCurrency)');

  Finder noteField() => find.widgetWithText(TextFormField, 'Note');

  Future<void> selectDropdownText(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> pumpForm(WidgetTester tester, _Harness s, {String? id}) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(wrap(s, TransactionFormScreen(transactionId: id)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('date defaults to today', (tester) async {
    final s = await setup();
    await pumpForm(tester, s);

    final today = DateTime.now();
    expect(find.text(AppFormatters.date(today)), findsOneWidget);
    expect(find.text('Add Transaction'), findsWidgets);
    await s.db.close();
  });

  for (final invalid in const ['0', '-5', 'abc', '']) {
    testWidgets('amount validator rejects "$invalid"', (tester) async {
      final s = await setup();
      await pumpForm(tester, s);

      await tester.enterText(amountField(), invalid);
      await tester.tap(find.widgetWithText(FilledButton, 'Add Transaction'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a Valid Amount'),
        findsOneWidget,
        reason: 'amount "$invalid" must be rejected',
      );
      expect(
        await s.db.transactionsDao.allActive(),
        isEmpty,
        reason: 'invalid amount must not save',
      );
      await s.db.close();
    });
  }

  testWidgets('income selection swaps categories with expense', (tester) async {
    final s = await setup();
    await pumpForm(tester, s);

    // Expense categories are the default selection.
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Food'), findsNothing);

    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    await s.db.close();
  });

  testWidgets('saving sends cents, type, category, account, note and date', (
    tester,
  ) async {
    final s = await setup();
    await pumpForm(tester, s);

    final incomeCategory = s.app.categories.incomeCategories.firstWhere(
      (c) => c.name == 'Freelance',
    );
    final account = s.app.accounts.accounts.firstWhere(
      (a) => a.name == 'Bank Account',
    );

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await selectDropdownText(tester, 'Freelance');

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await selectDropdownText(tester, 'Bank Account');

    await tester.enterText(amountField(), '123.45');
    await tester.enterText(noteField(), 'Invoice 42');
    await tester.tap(find.widgetWithText(FilledButton, 'Add Transaction'));
    await tester.pumpAndSettle();

    // Assert the persisted row: the form saves through the real controller.
    final rows = await s.db.transactionsDao.allActive();
    expect(rows, hasLength(1));
    final input = rows.single;
    final today = DateTime.now();
    expect(input.amountCents, 12345);
    expect(input.type, TransactionType.income.name);
    expect(input.categoryId, incomeCategory.id);
    expect(input.accountId, account.id);
    expect(input.note, 'Invoice 42');
    expect(input.occurredAt.year, today.year);
    expect(input.occurredAt.month, today.month);
    expect(input.occurredAt.day, today.day);
    await s.db.close();
  });

  testWidgets('recurring toggle creates a linked recurring rule', (
    tester,
  ) async {
    final s = await setup();
    await pumpForm(tester, s);

    await tester.enterText(amountField(), '20.00');
    await tester.enterText(noteField(), 'Gym');
    await tester.tap(
      find.widgetWithText(SwitchListTile, 'Recurring Transaction'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<Recurrence>));
    await tester.pumpAndSettle();
    await selectDropdownText(tester, 'Weekly');

    await tester.tap(find.widgetWithText(FilledButton, 'Add Transaction'));
    await tester.pumpAndSettle();

    final rows = await s.db.transactionsDao.allActive();
    expect(rows, hasLength(1));
    final added = rows.single;
    expect(added.isRecurring, isTrue);
    expect(added.recurringRuleId, isNotNull);
    expect(s.app.recurring.recurringRules, hasLength(1));
    final rule = s.app.recurring.recurringRules.single;
    expect(rule.id, added.recurringRuleId);
    expect(rule.name, 'Gym');
    expect(rule.amountCents, 2000);
    expect(rule.type, TransactionType.expense.name);
    expect(rule.categoryId, added.categoryId);
    expect(rule.accountId, added.accountId);
    expect(rule.frequency, Recurrence.weekly.name);
    await s.db.close();
  });

  testWidgets('edit mode prefills the transaction and updates it', (
    tester,
  ) async {
    final s = await setup();
    final today = DateTime.now();
    final occurredAt = DateTime(today.year, today.month, 1, 9, 15);
    final category = s.app.categories.expenseCategories.firstWhere(
      (c) => c.name == 'Food',
    );
    final account = s.app.accounts.accounts.first;
    final id = await TransactionRepository(s.db, 'test-device').add(
      TransactionInput(
        amountCents: 3456,
        type: TransactionType.expense,
        categoryId: category.id,
        accountId: account.id,
        note: 'Lunch',
        occurredAt: occurredAt,
      ),
    );

    await pumpForm(tester, s, id: id);

    expect(
      tester.widget<TextFormField>(amountField()).controller!.text,
      '34.56',
    );
    expect(tester.widget<TextFormField>(noteField()).controller!.text, 'Lunch');
    expect(find.text(AppFormatters.date(occurredAt)), findsOneWidget);

    await tester.enterText(amountField(), '78.90');
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();

    final rows = await s.db.transactionsDao.allActive();
    expect(rows, hasLength(1), reason: 'editing must update, not insert');
    final input = rows.single;
    expect(input.id, id);
    expect(input.amountCents, 7890);
    expect(input.type, TransactionType.expense.name);
    expect(input.categoryId, category.id);
    expect(input.accountId, account.id);
    expect(input.note, 'Lunch');
    expect(input.occurredAt, occurredAt);
    await s.db.close();
  });

  testWidgets('account is required', (tester) async {
    final s = await setup();
    // A device with no wallet cannot save a transaction.
    s.app.accounts.accounts = <Account>[];
    await pumpForm(tester, s);

    await tester.enterText(amountField(), '10.00');
    await tester.tap(find.widgetWithText(FilledButton, 'Add Transaction'));
    await tester.pumpAndSettle();

    expect(find.text('Choose an Account'), findsOneWidget);
    expect(await s.db.transactionsDao.allActive(), isEmpty);
    await s.db.close();
  });
}
