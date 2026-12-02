import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/budgets/budget_screen.dart';
import 'package:expense_manager/features/categories/categories_screen.dart';
import 'package:expense_manager/features/settings/settings_screen.dart';
import 'package:expense_manager/features/transactions/filter_sheet.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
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

  /// Mirrors main.dart so theme changes are observable through MaterialApp.
  Widget themedWrap(_Harness s, Widget child) => MultiProvider(
    providers: [
      ...appStateProviders(s.app),
      ChangeNotifierProvider<SyncViewModel>.value(value: s.sync),
      ChangeNotifierProvider<AuthViewModel>.value(value: s.auth),
      ChangeNotifierProvider<AppLockViewModel>.value(value: s.lock),
    ],
    child: Consumer<PreferencesViewModel>(
      builder: (context, preferences, _) => MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: preferences.themeMode.themeMode,
        home: child,
        routes: {'/auth': (_) => const AuthScreen()},
      ),
    ),
  );

  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byType(FilterSheet), matching: finder);

  Finder menuItem<T>(T value) => find.byWidgetPredicate(
    (w) => w is DropdownMenuItem<T> && w.value == value,
  );

  Future<void> selectDropdownText(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> useTallSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Future<void> seedTransaction(
    _Harness s, {
    required TransactionType type,
    required String categoryName,
    required String accountName,
    required int amountCents,
    required String note,
    required DateTime occurredAt,
  }) async {
    final category = s.app.categories.categories.firstWhere(
      (c) => c.name == categoryName,
    );
    final account = s.app.accounts.accounts.firstWhere(
      (a) => a.name == accountName,
    );
    await TransactionRepository(s.db, 'test-device').add(
      TransactionInput(
        amountCents: amountCents,
        type: type,
        categoryId: category.id,
        accountId: account.id,
        note: note,
        occurredAt: occurredAt,
      ),
    );
  }

  group('transaction filters', () {
    testWidgets('Apply combines chips, dropdowns, range and amounts', (
      tester,
    ) async {
      await useTallSurface(tester);
      final s = await setup();
      final today = DateTime.now();
      final day = DateTime(today.year, today.month, 1, 9);

      await seedTransaction(
        s,
        type: TransactionType.expense,
        categoryName: 'Food',
        accountName: 'Cash',
        amountCents: 3000,
        note: 'Keep me',
        occurredAt: day,
      );
      await seedTransaction(
        s,
        type: TransactionType.expense,
        categoryName: 'Food',
        accountName: 'Cash',
        amountCents: 15000,
        note: 'Too large',
        occurredAt: day,
      );
      await seedTransaction(
        s,
        type: TransactionType.income,
        categoryName: 'Salary',
        accountName: 'Cash',
        amountCents: 10000,
        note: 'Wrong type',
        occurredAt: day,
      );
      await seedTransaction(
        s,
        type: TransactionType.expense,
        categoryName: 'Travel',
        accountName: 'Bank Account',
        amountCents: 5000,
        note: 'Wrong account',
        occurredAt: day,
      );

      final food = s.app.categories.categories.firstWhere(
        (c) => c.name == 'Food',
      );
      final cash = s.app.accounts.accounts.firstWhere((a) => a.name == 'Cash');

      await tester.pumpWidget(wrap(s, const TransactionListScreen()));
      await tester.pumpAndSettle();
      expect(s.app.transactions.historyCount, 4);

      await tester.tap(find.widgetWithText(FilterChip, 'Filters'));
      await tester.pumpAndSettle();
      expect(find.byType(FilterSheet), findsOneWidget);

      await tester.tap(inSheet(find.widgetWithText(ChoiceChip, 'Expense')));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String?>).at(0));
      await tester.pumpAndSettle();
      await selectDropdownText(tester, 'Food');

      await tester.tap(find.byType(DropdownButtonFormField<String?>).at(1));
      await tester.pumpAndSettle();
      await selectDropdownText(tester, 'Cash');

      // Pick an inclusive range inside the current month via the real picker.
      await tester.tap(
        inSheet(find.widgetWithText(OutlinedButton, 'Choose Date Range')),
      );
      await tester.pumpAndSettle();
      final localizations = DefaultMaterialLocalizations();
      final from = DateTime(today.year, today.month, 1);
      final to = DateTime(today.year, today.month, 2);
      await tester.tap(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(localizations.formatFullDate(from))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(localizations.formatFullDate(to))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        inSheet(find.text('1/${today.month} – 2/${today.month}')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'Min Amount',
        ),
        '20.00',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'Max Amount',
        ),
        '40.00',
      );
      await tester.tap(
        inSheet(find.widgetWithText(FilledButton, 'Apply Filters')),
      );
      await tester.pumpAndSettle();
      // The replaced history stream delivers its first value off-frame.
      await tester.runAsync(() => pumpEventQueue(times: 5));
      await tester.pumpAndSettle();

      final filter = s.app.transactions.filter;
      expect(filter.type, TransactionType.expense);
      expect(filter.categoryId, food.id);
      expect(filter.accountId, cash.id);
      expect(filter.from, from);
      expect(filter.to, to);
      expect(filter.minAmountCents, 2000);
      expect(filter.maxAmountCents, 4000);

      expect(s.app.transactions.history.map((t) => t.note), ['Keep me']);
      expect(s.app.transactions.historyCount, 1);
      expect(find.text('Keep me'), findsOneWidget);
      expect(find.text('Too large'), findsNothing);
      await s.db.close();
    });

    testWidgets('Clear resets every filter and restores history', (
      tester,
    ) async {
      await useTallSurface(tester);
      final s = await setup();
      final today = DateTime.now();
      await seedTransaction(
        s,
        type: TransactionType.expense,
        categoryName: 'Food',
        accountName: 'Cash',
        amountCents: 1000,
        note: 'One',
        occurredAt: DateTime(today.year, today.month, 1, 9),
      );
      await seedTransaction(
        s,
        type: TransactionType.income,
        categoryName: 'Salary',
        accountName: 'Bank Account',
        amountCents: 2000,
        note: 'Two',
        occurredAt: DateTime(today.year, today.month, 1, 10),
      );

      final food = s.app.categories.categories.firstWhere(
        (c) => c.name == 'Food',
      );
      s.app.transactions.replaceFilter(
        TransactionFilter(type: TransactionType.expense, categoryId: food.id),
      );
      await tester.pumpWidget(wrap(s, const TransactionListScreen()));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Filters (2)'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilterChip, 'Filters (2)'));
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.widgetWithText(OutlinedButton, 'Clear')));
      await tester.pumpAndSettle();
      await tester.runAsync(() => pumpEventQueue(times: 5));
      await tester.pumpAndSettle();

      final filter = s.app.transactions.filter;
      expect(filter.type, isNull);
      expect(filter.categoryId, isNull);
      expect(filter.accountId, isNull);
      expect(filter.from, isNull);
      expect(filter.to, isNull);
      expect(filter.minAmountCents, isNull);
      expect(filter.maxAmountCents, isNull);
      expect(filter.isActive, isFalse);
      await s.db.close();
    });
  });

  group('default currency', () {
    testWidgets('new installs use INR across accounts, budgets and settings', (
      tester,
    ) async {
      await useTallSurface(tester);
      final s = await setup();
      await s.app.budgets.setBudget(8000, s.app.snapshot.currentMonth);

      expect(defaultCurrency, 'INR');
      expect(s.app.preferences.currencyCode, defaultCurrency);
      expect(await SettingsRepository(s.db).currency(), defaultCurrency);
      expect(
        s.app.accounts.accounts.every((a) => a.currencyCode == defaultCurrency),
        isTrue,
      );

      await tester.pumpWidget(wrap(s, const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Display Currency'), findsOneWidget);
      expect(find.text(defaultCurrency), findsWidgets);
      expect(
        find.textContaining(
          AppFormatters.money(8000, currencyCode: defaultCurrency),
        ),
        findsWidgets,
      );
      await s.db.close();
    });
  });

  group('theme switching', () {
    testWidgets('SegmentedButton changes, persists and updates themeMode', (
      tester,
    ) async {
      await useTallSurface(tester);
      final s = await setup();
      await tester.pumpWidget(themedWrap(s, const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(s.app.preferences.themeMode, ThemeModePreference.system);
      expect(
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
        Brightness.light,
      );

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(s.app.preferences.themeMode, ThemeModePreference.dark);
      expect(
        await SettingsRepository(s.db).themeMode(),
        ThemeModePreference.dark,
      );
      expect(
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(s.app.preferences.themeMode, ThemeModePreference.light);
      expect(
        await SettingsRepository(s.db).themeMode(),
        ThemeModePreference.light,
      );
      expect(
        Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
        Brightness.light,
      );
      await s.db.close();
    });

    testWidgets('theme labels stay on one line on narrow screens', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(
        () => tester.platformDispatcher.textScaleFactorTestValue = 0.0,
      );

      final s = await setup();
      addTearDown(s.db.close);
      await tester.pumpWidget(themedWrap(s, const SettingsScreen()));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Appearance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final systemLabel = tester.widget<Text>(find.text('System Default'));
      expect(systemLabel.maxLines, 1);
      expect(systemLabel.softWrap, false);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('System Default'));
      await tester.pumpAndSettle();
      expect(s.app.preferences.themeMode, ThemeModePreference.system);
    });
  });

  group('budget warnings', () {
    testWidgets('renders 50, 75, 90, 100 percent and over-budget text', (
      tester,
    ) async {
      final cases = <({int spent, int limit, String? warning})>[
        (spent: 5000, limit: 10000, warning: 'You have used 50% of your '),
        (spent: 7500, limit: 10000, warning: 'You have used 75% of your '),
        (spent: 9000, limit: 10000, warning: 'You have used 90% of your '),
        (spent: 10000, limit: 10000, warning: 'You have used 100% of your '),
        (
          spent: 12000,
          limit: 10000,
          warning: 'Budget exceeded by ${AppFormatters.money(2000)}.',
        ),
        (spent: 4999, limit: 10000, warning: null),
        (spent: 5000, limit: 0, warning: null),
      ];

      for (final testCase in cases) {
        await useTallSurface(tester);
        final s = await setup();
        final today = DateTime.now();
        if (testCase.spent > 0) {
          await seedTransaction(
            s,
            type: TransactionType.expense,
            categoryName: 'Food',
            accountName: 'Cash',
            amountCents: testCase.spent,
            note: 'Spend',
            occurredAt: DateTime(today.year, today.month, 1, 9),
          );
        }
        await s.app.budgets.setBudget(
          testCase.limit,
          s.app.snapshot.currentMonth,
        );

        await tester.pumpWidget(wrap(s, const BudgetScreen()));
        await tester.pumpAndSettle();

        final month = AppFormatters.month(today);
        if (testCase.warning == null) {
          expect(
            find.textContaining('You have used'),
            findsNothing,
            reason: 'spent=${testCase.spent} limit=${testCase.limit}',
          );
          expect(find.textContaining('Budget exceeded'), findsNothing);
        } else {
          final warning = testCase.warning!;
          final expected = warning.startsWith('Budget exceeded')
              ? warning
              : '$warning$month budget.';
          expect(
            find.text(expected),
            findsOneWidget,
            reason: 'spent=${testCase.spent} limit=${testCase.limit}',
          );
        }
        expect(tester.takeException(), isNull);
        await s.db.close();
      }
    });
  });

  group('custom categories', () {
    testWidgets('create, edit and archive is reflected in the form picker', (
      tester,
    ) async {
      await useTallSurface(tester);
      final s = await setup();
      await tester.pumpWidget(wrap(s, const SettingsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ListTile, 'Custom Categories'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoriesScreen), findsOneWidget);

      // Create a custom expense category.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Board Games');
      await tester.tap(find.widgetWithText(FilledButton, 'Save Category'));
      await tester.pumpAndSettle();

      final created = find.widgetWithText(ListTile, 'Board Games');
      expect(created, findsOneWidget);
      expect(
        find.descendant(of: created, matching: find.text('Custom Category')),
        findsOneWidget,
      );

      final createdId = s.app.categories.categories
          .firstWhere((c) => c.name == 'Board Games')
          .id;

      // Rename and archive it.
      await tester.tap(created);
      await tester.pumpAndSettle();
      expect(find.text('Edit Board Games'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Archived Games');
      await tester.tap(find.widgetWithText(SwitchListTile, 'Archived'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save Category'));
      await tester.pumpAndSettle();

      final renamed = find.widgetWithText(ListTile, 'Archived Games');
      expect(renamed, findsOneWidget);
      expect(
        find.descendant(of: renamed, matching: find.text('Archived')),
        findsOneWidget,
      );
      expect(
        s.app.categories.expenseCategories.map((c) => c.id),
        isNot(contains(createdId)),
      );

      // The archived category is hidden from new-transaction pickers.
      Navigator.of(
        tester.element(find.byType(CategoriesScreen)),
      ).push(MaterialPageRoute(builder: (_) => const TransactionFormScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
      await tester.pumpAndSettle();
      expect(menuItem<String>(createdId), findsNothing);
      expect(find.text('Food'), findsWidgets);
      await s.db.close();
    });

    testWidgets('editor scrolls on short surfaces with large text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(
        () => tester.platformDispatcher.textScaleFactorTestValue = 0.0,
      );

      final s = await setup();
      addTearDown(s.db.close);
      await tester.pumpWidget(wrap(s, const CategoriesScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('New Category'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Short surface');
      final save = find.widgetWithText(FilledButton, 'Save Category');
      expect(save, findsOneWidget);
      // Drag from the sheet's right padding so the scroll gesture is not
      // consumed by an icon button or chip in the content.
      for (var i = 0; i < 3; i++) {
        await tester.dragFrom(const Offset(590, 250), const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        s.app.categories.categories.map((c) => c.name),
        contains('Short surface'),
      );
    });
  });
}
