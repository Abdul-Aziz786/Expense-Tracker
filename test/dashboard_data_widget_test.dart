import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/features/analytics/analytics_screen.dart';
import 'package:expense_manager/features/analytics/widgets/pie_center.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/common/widgets/summary_card.dart';
import 'package:expense_manager/features/common/widgets/transaction_tile.dart';
import 'package:expense_manager/features/dashboard/dashboard_screen.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/sync/sync_service.dart' show SyncState;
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

  Widget wrap(_Harness s, Widget child, {Map<String, WidgetBuilder>? routes}) =>
      MultiProvider(
        providers: [
          ...appStateProviders(s.app),
          ChangeNotifierProvider<SyncViewModel>.value(value: s.sync),
          ChangeNotifierProvider<AuthViewModel>.value(value: s.auth),
          ChangeNotifierProvider<AppLockViewModel>.value(value: s.lock),
        ],
        child: MaterialApp(
          home: child,
          routes: {'/auth': (_) => const AuthScreen(), ...?routes},
        ),
      );

  Future<String> seed(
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
    final id = await TransactionRepository(s.db, 'test-device').add(
      TransactionInput(
        amountCents: amountCents,
        type: type,
        categoryId: category.id,
        accountId: account.id,
        note: note,
        occurredAt: occurredAt,
      ),
    );
    await s.app.refreshAll();
    return id;
  }

  Future<void> pumpDashboard(WidgetTester tester, _Harness s) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(wrap(s, const DashboardScreen()));
    await s.app.refreshAll();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Finder valueInSummaryCard(String title, String value) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(SummaryCard)),
    matching: find.text(value),
  );

  testWidgets('dashboard shows balance, income, expense and budget percent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, 1, 9);
    await seed(
      s,
      type: TransactionType.income,
      categoryName: 'Salary',
      accountName: 'Bank Account',
      amountCents: 10000,
      note: 'Payday',
      occurredAt: day,
    );
    await seed(
      s,
      type: TransactionType.expense,
      categoryName: 'Food',
      accountName: 'Cash',
      amountCents: 4000,
      note: 'Groceries',
      occurredAt: day,
    );
    await s.app.budgets.setBudget(8000, s.app.snapshot.currentMonth);

    await pumpDashboard(tester, s);

    expect(
      valueInSummaryCard('Total Balance', AppFormatters.money(6000)),
      findsOneWidget,
    );
    expect(
      valueInSummaryCard('Total Income', AppFormatters.money(10000)),
      findsOneWidget,
    );
    expect(
      valueInSummaryCard('Total Expenses', AppFormatters.money(4000)),
      findsOneWidget,
    );
    expect(
      find.text(
        '${AppFormatters.money(4000)} of ${AppFormatters.money(8000)} used • '
        '${AppFormatters.percent(50)}',
      ),
      findsOneWidget,
    );
    expect(find.text('${AppFormatters.money(4000)} remaining'), findsOneWidget);
    await s.db.close();
  });

  for (final (title, type) in [
    ('Total Income', TransactionType.income),
    ('Total Expenses', TransactionType.expense),
  ]) {
    testWidgets('tapping $title opens transactions filtered to ${type.name}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final s = await setup();
      await tester.pumpWidget(
        wrap(
          s,
          const DashboardScreen(),
          routes: {'/transactions': (_) => const TransactionListScreen()},
        ),
      );
      await s.app.refreshAll();
      await tester.pumpAndSettle();

      await tester.tap(
        find.ancestor(of: find.text(title), matching: find.byType(SummaryCard)),
      );
      // The tap awaits a provider refresh before navigating.
      await tester.runAsync(() => pumpEventQueue(times: 5));
      await tester.pumpAndSettle();

      expect(find.byType(TransactionListScreen), findsOneWidget);
      expect(s.app.transactions.filter.type, type);
      await s.db.close();
    });
  }

  testWidgets('recent transactions show icon, category, note, date, account '
      'and signed amount', (tester) async {
    final s = await setup();
    final today = DateTime.now();
    final rows =
        <
          ({
            TransactionType type,
            String category,
            IconData icon,
            String account,
            int cents,
            String note,
            int hour,
          })
        >[
          (
            type: TransactionType.expense,
            category: 'Food',
            icon: Icons.restaurant,
            account: 'Cash',
            cents: 1250,
            note: 'Coffee',
            hour: 9,
          ),
          (
            type: TransactionType.income,
            category: 'Salary',
            icon: Icons.payments,
            account: 'Bank Account',
            cents: 30000,
            note: 'Payday',
            hour: 10,
          ),
          (
            type: TransactionType.expense,
            category: 'Travel',
            icon: Icons.flight_takeoff,
            account: 'Credit Card',
            cents: 8800,
            note: 'Train ticket',
            hour: 11,
          ),
          (
            type: TransactionType.expense,
            category: 'Shopping',
            icon: Icons.shopping_bag,
            account: 'Wallet',
            cents: 4500,
            note: 'Notebook',
            hour: 12,
          ),
          (
            type: TransactionType.income,
            category: 'Freelance',
            icon: Icons.work,
            account: 'Bank Account',
            cents: 15000,
            note: 'Side project',
            hour: 13,
          ),
          (
            type: TransactionType.expense,
            category: 'Bills',
            icon: Icons.receipt_long,
            account: 'Cash',
            cents: 2200,
            note: 'Phone bill',
            hour: 14,
          ),
        ];

    for (final row in rows) {
      await seed(
        s,
        type: row.type,
        categoryName: row.category,
        accountName: row.account,
        amountCents: row.cents,
        note: row.note,
        occurredAt: DateTime(today.year, today.month, 1, row.hour),
      );
    }

    await pumpDashboard(tester, s);

    expect(find.byType(TransactionTile), findsNWidgets(6));
    for (final row in rows) {
      final occurredAt = DateTime(today.year, today.month, 1, row.hour);
      final tile = find.ancestor(
        of: find.text(row.note),
        matching: find.byType(TransactionTile),
      );
      expect(tile, findsOneWidget, reason: row.note);
      expect(
        find.descendant(
          of: tile,
          matching: find.text(
            '${row.category} • ${AppFormatters.dateShort(occurredAt)} • '
            '${row.account}',
          ),
        ),
        findsOneWidget,
        reason: row.note,
      );
      expect(
        find.descendant(of: tile, matching: find.byIcon(row.icon)),
        findsOneWidget,
        reason: row.note,
      );
      final sign = row.type == TransactionType.income ? '+' : '−';
      expect(
        find.descendant(
          of: tile,
          matching: find.text('$sign${AppFormatters.money(row.cents)}'),
        ),
        findsOneWidget,
        reason: row.note,
      );
    }
    await s.db.close();
  });

  testWidgets('dashboard has no legacy Add Transaction FAB', (tester) async {
    final s = await setup();
    await pumpDashboard(tester, s);

    expect(find.byType(FloatingActionButton), findsNothing);
    await s.db.close();
  });

  testWidgets('sync chip shows pending-change count when offline', (
    tester,
  ) async {
    final s = await setup();
    s.sync.state = SyncState.offline;
    s.sync.pendingChanges = 3;
    s.sync.notifyListeners();

    await pumpDashboard(tester, s);

    expect(
      find.widgetWithText(ActionChip, 'Offline • 3 changes will sync later'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    await s.db.close();
  });

  testWidgets('editing a transaction refreshes the analytics screen (§4)', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, 1, 9);
    await seed(
      s,
      type: TransactionType.income,
      categoryName: 'Salary',
      accountName: 'Bank Account',
      amountCents: 10000,
      note: 'Payday',
      occurredAt: day,
    );
    final editedId = await seed(
      s,
      type: TransactionType.expense,
      categoryName: 'Food',
      accountName: 'Cash',
      amountCents: 4000,
      note: 'Groceries',
      occurredAt: day,
    );

    await tester.pumpWidget(
      wrap(
        s,
        const AnalyticsScreen(),
        routes: {
          '/edit': (_) => TransactionFormScreen(transactionId: editedId),
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      valueInSummaryCard('Expenses', AppFormatters.money(4000)),
      findsOneWidget,
    );

    Navigator.of(tester.element(find.byType(AnalyticsScreen)))
        .pushNamed('/edit');
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount ($defaultCurrency)'),
      '90.00',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();
    // The refreshed analytics future resolves off-frame.
    await tester.runAsync(() => pumpEventQueue(times: 5));
    await tester.pumpAndSettle();

    expect(
      s.app.snapshot.monthExpense,
      9000,
      reason: 'provider must apply the edit',
    );
    expect(
      valueInSummaryCard('Expenses', AppFormatters.money(9000)),
      findsOneWidget,
      reason: 'spec §4: editing a transaction must refresh analytics',
    );
    await s.db.close();
  });

  testWidgets('analytics pull-to-refresh does not use async setState (§5)', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    final today = DateTime.now();
    await seed(
      s,
      type: TransactionType.income,
      categoryName: 'Salary',
      accountName: 'Bank Account',
      amountCents: 10000,
      note: 'Payday',
      occurredAt: DateTime(today.year, today.month, 1, 9),
    );

    await tester.pumpWidget(wrap(s, const AnalyticsScreen()));
    await tester.pumpAndSettle();
    expect(
      valueInSummaryCard('Income', AppFormatters.money(10000)),
      findsOneWidget,
    );

    // Invoke the same callback the pull gesture uses. Driving
    // RefreshIndicator.show() here would wait on animation frames that a
    // widget test cannot advance while awaiting its future.
    final indicator = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await indicator.onRefresh();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      valueInSummaryCard('Income', AppFormatters.money(10000)),
      findsOneWidget,
    );
    await s.db.close();
  });

  testWidgets('dashboard chart has touch tooltip and tappable legend (§1)', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    await seed(
      s,
      type: TransactionType.income,
      categoryName: 'Salary',
      accountName: 'Bank Account',
      amountCents: 10000,
      note: 'Payday',
      occurredAt: DateTime.now(),
    );

    await tester.pumpWidget(
      wrap(
        s,
        const DashboardScreen(),
        routes: {'/transactions': (_) => const TransactionListScreen()},
      ),
    );
    await s.app.refreshAll();
    await tester.pumpAndSettle();

    final chart = tester.widget<BarChart>(find.byType(BarChart));
    expect(chart.data.barTouchData.enabled, isTrue);
    expect(chart.data.barTouchData.touchCallback, isNotNull);
    expect(chart.data.barTouchData.touchTooltipData.getTooltipItem, isNotNull);
    expect(chart.data.barGroups.first.barRods.first.gradient, isNotNull);
    final gridInterval = chart.data.gridData.horizontalInterval;
    expect(gridInterval, isNotNull);
    expect(
      gridInterval!,
      greaterThan(100),
      reason:
          'cent amounts must not use a 1-unit grid interval '
          '(that draws hundreds of thousands of lines and freezes the app)',
    );
    expect(gridInterval, lessThanOrEqualTo(10000));

    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is ActionChip &&
            widget.tooltip == 'Show Income transactions',
      ),
    );
    // The chip callback awaits a provider refresh before navigating.
    await tester.runAsync(() => pumpEventQueue(times: 5));
    await tester.pumpAndSettle();

    expect(find.byType(TransactionListScreen), findsOneWidget);
    expect(s.app.transactions.filter.type, TransactionType.income);
    await s.db.close();
  });

  testWidgets('analytics charts expose tooltips and toggleable series (§5)', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = await setup();
    final today = DateTime.now();
    await seed(
      s,
      type: TransactionType.income,
      categoryName: 'Salary',
      accountName: 'Bank Account',
      amountCents: 10000,
      note: 'Payday',
      occurredAt: DateTime(today.year, today.month, 1, 9),
    );
    await seed(
      s,
      type: TransactionType.expense,
      categoryName: 'Food',
      accountName: 'Cash',
      amountCents: 4000,
      note: 'Groceries',
      occurredAt: DateTime(today.year, today.month, 1, 12),
    );

    await tester.pumpWidget(wrap(s, const AnalyticsScreen()));
    await tester.pumpAndSettle();

    final pie = tester.widget<PieChart>(find.byType(PieChart));
    expect(pie.data.pieTouchData.enabled, isTrue);
    expect(pie.data.pieTouchData.touchCallback, isNotNull);
    expect(pie.data.sections.first.gradient, isNotNull);
    expect(pie.data.sections.first.cornerRadius, greaterThan(0));

    final pieSwitcher = find.byWidgetPredicate(
      (widget) => widget is AnimatedSwitcher && widget.child is PieCenter,
    );
    expect(
      tester.widget<AnimatedSwitcher>(pieSwitcher).child?.key,
      const ValueKey('Total'),
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Food'));
    await tester.pump();
    expect(
      tester.widget<AnimatedSwitcher>(pieSwitcher).child?.key,
      const ValueKey('Food'),
      reason: 'pie centre key must change so AnimatedSwitcher cross-fades',
    );
    expect(
      find.byType(PieCenter),
      findsNWidgets(2),
      reason: 'outgoing and incoming centres overlap during the fade',
    );
    await tester.pumpAndSettle();
    expect(find.byType(PieCenter), findsOneWidget);

    final line = tester.widget<LineChart>(find.byType(LineChart));
    expect(line.data.lineTouchData.enabled, isTrue);
    expect(line.data.lineTouchData.touchTooltipData.getTooltipItems, isNotNull);
    expect(line.data.lineBarsData, hasLength(2));
    expect(line.data.lineBarsData.first.belowBarData.gradient, isNotNull);
    expect(line.data.titlesData.bottomTitles.sideTitles.showTitles, isTrue);

    final expense = find.widgetWithText(FilterChip, 'Expenses');
    expect(tester.widget<FilterChip>(expense).selected, isTrue);
    await tester.tap(expense);
    await tester.pumpAndSettle();

    expect(
      tester.widget<LineChart>(find.byType(LineChart)).data.lineBarsData,
      hasLength(1),
      reason: 'tapping the legend should hide that series',
    );
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Expenses'))
          .selected,
      isFalse,
    );
    await s.db.close();
  });
}
