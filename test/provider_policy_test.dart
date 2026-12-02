import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/providers/history_item_projector.dart';
import 'package:expense_manager/providers/history_paging_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Covers the last policy seams moved out of widgets: currency fallback,
/// recurring defaults and bounded history paging orchestration.
void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<AppProvider> buildApp(AppDatabase db) async {
    final app = AppProvider(db, 'test-device');
    addTearDown(app.dispose);
    await app.initialize();
    return app;
  }

  test(
    'unsupported account currencies are normalized in the provider',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final app = await buildApp(db);

      expect(app.preferences.normalizeCurrencyCode('ZZZ'), defaultCurrency);
      expect(app.preferences.normalizeCurrencyCode('USD'), 'USD');

      await app.accounts.saveAccount(
        name: 'Odd Currency',
        type: AccountType.cash,
        currencyCode: 'ZZZ',
      );

      final rows = await db.accountsDao.all();
      expect(rows.last.currencyCode, defaultCurrency);
    },
  );

  test('recurring default date is a provider policy', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);

    final expected = AppUtils.addMonths(DateTime.now(), 1);
    final actual = app.recurring.defaultNextRunDate();
    expect(actual.year, expected.year);
    expect(actual.month, expected.month);
    expect(actual.day, expected.day);
  });

  test('undo is serialized after an in-flight swipe deletion', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);
    final id = await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 500,
        type: TransactionType.expense,
        categoryId: app.categories.expenseCategories.first.id,
        accountId: app.accounts.accounts.first.id,
        note: 'Undo race',
        occurredAt: DateTime(2026, 11, 28),
      ),
    );

    final deletion = app.transactions.deleteTransaction(id);
    final undo = app.transactions.undoDelete(id);
    await Future.wait([deletion, undo]);

    final rows = await db.transactionsDao.allActive();
    expect(rows, hasLength(1));
    expect(rows.single.id, id);
  });

  test(
    'history paging controller fetches one bounded page from the provider',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final app = await buildApp(db);
      final id = await app.transactions.addTransaction(
        TransactionInput(
          amountCents: 1250,
          type: TransactionType.expense,
          categoryId: app.categories.expenseCategories.first.id,
          accountId: app.accounts.accounts.first.id,
          note: 'Paged row',
          occurredAt: DateTime(2026, 11, 29),
        ),
      );

      final controller = HistoryPagingController(
        app.transactions,
        HistoryItemProjector(
          categories: {
            for (final label in app.categories.historyCategoryLabels)
              label.id: label,
          },
          accountNames: app.accounts.historyAccountNames,
          currencyCodeFor: (accountId) => app.accounts.accountCurrency(
            accountId,
            app.preferences.currencyCode,
          ),
        ),
        app.transactions.filter,
        app.snapshot.dataRevision,
      );
      addTearDown(controller.dispose);

      await controller.fetchNextPage();

      final state = controller.state;
      expect(state.pages, hasLength(1));
      expect(state.pages.single, hasLength(1));
      expect(state.pages.single.single.id, id);
      expect(state.keys, [0]);
      expect(state.hasNextPage, isFalse);
      expect(state.isLoading, isFalse);
      expect(state.error, isNull);
    },
  );

  test(
    'a data refresh keeps rows on screen instead of emptying the list',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final app = await buildApp(db);
      TransactionInput input(String note) => TransactionInput(
        amountCents: 500,
        type: TransactionType.expense,
        categoryId: app.categories.expenseCategories.first.id,
        accountId: app.accounts.accounts.first.id,
        note: note,
        occurredAt: DateTime(2026, 11, 29),
      );
      final first = await app.transactions.addTransaction(input('first'));
      final second = await app.transactions.addTransaction(input('second'));

      final controller = HistoryPagingController(
        app.transactions,
        HistoryItemProjector(
          categories: {
            for (final label in app.categories.historyCategoryLabels)
              label.id: label,
          },
          accountNames: app.accounts.historyAccountNames,
          currencyCodeFor: (_) => app.preferences.currencyCode,
        ),
        app.transactions.filter,
        app.snapshot.dataRevision,
      );
      addTearDown(controller.dispose);
      await controller.fetchNextPage();

      // A swipe hides `second`; its delete lands later, then data refreshes.
      controller.dismiss(second);
      await controller.fetchNextPage();
      var emptied = false;
      controller.addListener(() {
        if (controller.state.pages.isEmpty) emptied = true;
      });
      await app.transactions.deleteTransaction(second);
      controller.updateQuery(
        app.transactions.filter,
        app.snapshot.dataRevision,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emptied, isFalse, reason: 'tiles must survive a data refresh');
      final ids = controller.state.pages.expand((p) => p).map((i) => i.id);
      expect(ids, [first]);
    },
  );
}
