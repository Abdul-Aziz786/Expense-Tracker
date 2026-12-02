import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/features/shell/app_shell.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/features/accounts/accounts_screen.dart';
import 'package:expense_manager/features/analytics/analytics_screen.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/backup/backup_screen.dart';
import 'package:expense_manager/features/budgets/budget_screen.dart';
import 'package:expense_manager/features/categories/categories_screen.dart';
import 'package:expense_manager/features/common/widgets/summary_card.dart';
import 'package:expense_manager/features/dashboard/dashboard_screen.dart';
import 'package:expense_manager/features/goals/goals_screen.dart';
import 'package:expense_manager/features/recurring/recurring_screen.dart';
import 'package:expense_manager/features/settings/settings_screen.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<
    ({
      AppDatabase db,
      AppProvider app,
      SyncViewModel sync,
      AuthViewModel auth,
      AppLockViewModel lock,
    })
  >
  setup() async {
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

  Widget wrap(
    AppProvider app,
    SyncViewModel sync,
    AuthViewModel auth,
    AppLockViewModel lock,
    Widget child,
  ) => MultiProvider(
    providers: [
      ...appStateProviders(app),
      ChangeNotifierProvider<SyncViewModel>.value(value: sync),
      ChangeNotifierProvider<AuthViewModel>.value(value: auth),
      ChangeNotifierProvider<AppLockViewModel>.value(value: lock),
    ],
    child: MaterialApp(
      home: child,
      routes: {'/auth': (_) => const AuthScreen()},
    ),
  );

  Future<void> checkScreen(String name, Widget Function() build) async {
    testWidgets('$name fits a narrow screen with large text', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(
        () => tester.platformDispatcher.textScaleFactorTestValue = 0.0,
      );
      final s = await setup();
      await tester.pumpWidget(wrap(s.app, s.sync, s.auth, s.lock, build()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull, reason: name);
      await s.db.close();
    });
  }

  checkScreen('dashboard', () => const DashboardScreen());
  checkScreen('analytics', () => const AnalyticsScreen());
  checkScreen('transactions', () => const TransactionListScreen());
  checkScreen('transaction form', () => const TransactionFormScreen());
  checkScreen('budgets', () => const BudgetScreen());
  checkScreen('accounts', () => const AccountsScreen());
  checkScreen('categories', () => const CategoriesScreen());
  checkScreen('goals', () => const GoalsScreen());
  checkScreen('recurring', () => const RecurringScreen());
  checkScreen('backup', () => const BackupScreen());
  checkScreen('auth', () => const AuthScreen());
  checkScreen('settings', () => const SettingsScreen());

  testWidgets('dashboard provides a visible path to sign in', (tester) async {
    final s = await setup();
    await tester.pumpWidget(
      wrap(s.app, s.sync, s.auth, s.lock, const DashboardScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Cloud Not Configured'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Cloud Not Configured'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In With Guest Data'), findsOneWidget);
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Cloud Sign In'), findsOneWidget);
    await s.db.close();
  });

  testWidgets('AppShell navigation labels stay on one line at 360x640 with '
      'large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() => tester.platformDispatcher.textScaleFactorTestValue = 0.0);
    final s = await setup();
    await tester.pumpWidget(
      wrap(s.app, s.sync, s.auth, s.lock, const AppShell()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    for (final label in const [
      'Dashboard',
      'Analytics',
      'Transactions',
      'Settings',
    ]) {
      final semanticsFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == label &&
            widget.properties.button == true,
      );
      expect(semanticsFinder, findsOneWidget, reason: label);
      final paragraphs = tester
          .renderObjectList<RenderParagraph>(
            find.descendant(
              of: semanticsFinder,
              matching: find.byType(RichText),
            ),
          )
          .where((candidate) => candidate.text.toPlainText() == label)
          .toList();
      expect(paragraphs, hasLength(1), reason: label);
      expect(paragraphs.single.maxLines, 1, reason: label);
    }
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'New Transaction' &&
            widget.properties.button == true,
      ),
      findsOneWidget,
      reason: 'centre add action',
    );
    expect(tester.takeException(), isNull);
    await s.db.close();
  });

  testWidgets('dashboard summary amounts stay on one line for a large '
      'transaction', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() => tester.platformDispatcher.textScaleFactorTestValue = 0.0);
    final s = await setup();
    await s.app.transactions.addTransaction(
      TransactionInput(
        amountCents: 98765432100,
        type: TransactionType.expense,
        categoryId: s.app.categories.expenseCategories.first.id,
        accountId: s.app.accounts.accounts.first.id,
        note: 'Large purchase',
        occurredAt: DateTime.now(),
      ),
    );
    await tester.pumpWidget(
      wrap(s.app, s.sync, s.auth, s.lock, const DashboardScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final card = tester
        .widgetList<SummaryCard>(find.byType(SummaryCard))
        .firstWhere((card) => card.title == 'Total Expenses');
    expect(card.value, contains('987,654,321'));
    final paragraph = tester
        .renderObjectList<RenderParagraph>(
          find.descendant(
            of: find.byWidget(card),
            matching: find.byType(RichText),
          ),
        )
        .firstWhere((candidate) => candidate.text.toPlainText() == card.value);
    expect(paragraph.maxLines, 1);
    expect(tester.takeException(), isNull);
    await s.db.close();
  });

  testWidgets('centre add action opens the transaction form', (tester) async {
    final s = await setup();
    await tester.pumpWidget(
      wrap(s.app, s.sync, s.auth, s.lock, const AppShell()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'New Transaction' &&
            widget.properties.button == true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await s.db.close();
  });

  testWidgets('saving a new transaction lands on the Transactions tab', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    await tester.pumpWidget(
      wrap(s.app, s.sync, s.auth, s.lock, const AppShell()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    int tab() =>
        tester.widget<IndexedStack>(find.byType(IndexedStack).first).index!;
    expect(tab(), 0);
    // A filter left over from a dashboard total must not hide the new row.
    await s.app.transactions.setFilter(
      s.app.transactions.filter.copyWith(type: TransactionType.income),
    );

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'New Transaction' &&
            widget.properties.button == true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount ($defaultCurrency)'),
      '12.50',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add Transaction'));
    await tester.pumpAndSettle();

    expect(find.byType(TransactionFormScreen), findsNothing);
    expect(tab(), 2);
    expect(s.app.transactions.filter.type, isNull);
    expect(await s.db.transactionsDao.allActive(), hasLength(1));
    await s.db.close();
  });
}
