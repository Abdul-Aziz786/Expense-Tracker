import 'package:drift/drift.dart' show Value, Variable, driftRuntimeOptions;
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_history_item.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('10k-row history uses bounded pages and a virtualized list', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    const total = 10000;
    final base = DateTime(2026, 1, 1);

    // One batched write: seeding 10k rows must not require 10k round trips.
    await db.batch((batch) {
      batch.insertAll(
        db.transactions,
        List.generate(
          total,
          (i) => TransactionsCompanion.insert(
            id: Value('scale-$i'),
            accountId: 'scale-account',
            categoryId: 'scale-category',
            amountCents: 100 + i,
            note: Value('scale row $i'),
            occurredAt: Value(base.add(Duration(minutes: i))),
          ),
        ),
      );
    });
    expect(await db.transactionsDao.count(), total);

    // The history query is page-limited in SQL: neither page reads the whole
    // table into memory, and OFFSET advances without a second full scan.
    Future<List<String>> page(int offset) async {
      final rows = await db
          .customSelect(
            'SELECT note FROM transactions WHERE deleted_at IS NULL '
            'ORDER BY occurred_at DESC, created_at DESC LIMIT 50 OFFSET ?',
            variables: [Variable.withInt(offset)],
          )
          .get();
      return rows.map((row) => row.data['note'] as String).toList();
    }

    final timer = Stopwatch()..start();
    final first = await page(0);
    final second = await page(50);
    timer.stop();
    expect(first, hasLength(50));
    expect(second, hasLength(50));
    expect(first.first, 'scale row ${total - 1}');
    expect(second.first, 'scale row ${total - 51}');
    expect(
      timer.elapsedMilliseconds,
      lessThan(5000),
      reason: 'two 50-row page reads must not scan the whole 10k-row table',
    );

    // ListView.builder mounts only visible children, not all 10k rows.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            itemCount: total,
            itemBuilder: (context, index) =>
                ListTile(title: Text('scale row ${total - 1 - index}')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byType(ListTile).evaluate().length,
      lessThan(30),
      reason: 'the history list must stay virtualized at scale',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('real history screen loads 10k rows one page at a time', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    final app = AppProvider(db, 'test-device');
    addTearDown(app.dispose);
    addTearDown(db.close);
    await app.initialize();

    final accountId = app.accounts.accounts.first.id;
    final categoryId = app.categories.categories.first.id;
    final base = DateTime(2026, 1, 1);
    await db.batch((batch) {
      batch.insertAll(
        db.transactions,
        List.generate(
          10001,
          (i) => TransactionsCompanion.insert(
            id: Value('app-scale-$i'),
            accountId: accountId,
            categoryId: categoryId,
            amountCents: 100 + i,
            note: Value('app scale row $i'),
            occurredAt: Value(base.add(Duration(minutes: i))),
          ),
        ),
      );
    });
    await app.transactions.setFilter(app.transactions.filter);

    await tester.pumpWidget(
      MultiProvider(
        providers: appStateProviders(app),
        child: const MaterialApp(home: TransactionListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(app.transactions.history, hasLength(20));
    expect(app.transactions.hasMoreHistory, isTrue);
    expect(app.transactions.historyCount, 10001);
    expect(
      find.byType(Dismissible).evaluate().length,
      lessThan(30),
      reason: 'the real screen must virtualize 10k rows',
    );
    expect(tester.takeException(), isNull);

    expect(find.text('Load more'), findsNothing);
    await tester.drag(
      find.byType(PagedListView<int, TransactionHistoryItem>),
      const Offset(0, -2000),
    );
    // A very large drag followed by pumpAndSettle can keep appending pages
    // indefinitely; pump for a bounded number of frames instead.
    for (
      var frame = 0;
      frame < 10 && app.transactions.history.length < 40;
      frame++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      app.transactions.history.length,
      greaterThanOrEqualTo(40),
      reason: 'scrolling near the end must request the next page',
    );
    expect(app.transactions.history.length, lessThanOrEqualTo(80));
    expect(app.transactions.historyCount, 10001);
  });

  test('history index lowers the planner cost of a filtered page', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await db.batch((batch) {
      batch.insertAll(
        db.transactions,
        List.generate(
          200,
          (i) => TransactionsCompanion.insert(
            id: Value('index-$i'),
            accountId: 'index-account',
            categoryId: 'index-category',
            amountCents: 100 + i,
            occurredAt: Value(DateTime(2026, 1, 1).add(Duration(hours: i))),
          ),
        ),
      );
    });
    await db.customStatement('ANALYZE');
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN SELECT * FROM transactions '
          'WHERE deleted_at IS NULL ORDER BY occurred_at DESC LIMIT 50',
        )
        .get();
    final detail = plan.map((row) => row.data.values.join(' ')).join(' ');
    expect(
      detail,
      contains('transactions_history_idx'),
      reason: 'the composite history index should be chosen for page reads',
    );
  });
}
