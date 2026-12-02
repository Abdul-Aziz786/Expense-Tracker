import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/constants/categories.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AccountRepository accounts;
  late CategoryRepository categories;
  late TransactionRepository transactions;

  setUp(() async {
    db = AppDatabase.memory();
    await db.transaction(() async {
      await db.delete(db.transactions).go();
      await db.delete(db.accounts).go();
      await db.delete(db.categories).go();
    });
    accounts = AccountRepository(db, 'test-device');
    categories = CategoryRepository(db, 'test-device');
    transactions = TransactionRepository(db, 'test-device');
    await accounts.seedDefaults();
    await categories.seedDefaults();
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default accounts and categories once with stable ids', () async {
    final accountRows = await accounts.all();
    final categoryRows = await categories.all();
    expect(accountRows, hasLength(5));
    expect(categoryRows, hasLength(16));

    expect(accountRows.map((row) => row.id).toSet(), {
      AppUtils.stableId('default-account:Cash'),
      AppUtils.stableId('default-account:Bank Account'),
      AppUtils.stableId('default-account:Credit Card'),
      AppUtils.stableId('default-account:Wallet'),
      AppUtils.stableId('default-account:Savings Account'),
    });
    expect(categoryRows.map((row) => row.id).toSet(), {
      for (final spec in [
        ...defaultExpenseCategories,
        ...defaultIncomeCategories,
      ])
        AppUtils.stableId('default-category:${spec.type.name}:${spec.name}'),
    });
    expect(
      AppUtils.stableId('default-account:Cash'),
      'df5202d8-4f04-558d-9f78-702f108df052',
    );
    expect(
      AppUtils.stableId('default-category:expense:Food'),
      '3e9600f4-48f9-5350-b207-48b19094cdd7',
    );

    final queueBefore = await db.syncQueueDao.all();
    expect(
      queueBefore,
      isEmpty,
      reason:
          'defaults stay unsynced until the first pull proves what the '
          'account already has',
    );

    await accounts.seedDefaults();
    await categories.seedDefaults();

    expect(await accounts.all(), hasLength(5));
    expect(await categories.all(), hasLength(16));
    expect(await db.syncQueueDao.all(), queueBefore);
  });

  test('seeding defaults never overwrites a customized default', () async {
    final id = defaultAccountIds.first;
    final cash = (await accounts.find(id))!;
    await accounts.update(
      cash,
      name: 'My Cash',
      type: AccountType.cash,
      currencyCode: cash.currencyCode,
      colorValue: cash.colorValue,
      note: cash.note,
      isDefault: cash.isDefault,
    );

    await accounts.seedDefaults();

    expect((await accounts.find(id))!.name, 'My Cash');

    final categoryId = defaultCategoryIds.first;
    final food = (await categories.find(categoryId))!;
    await categories.update(
      food,
      name: 'Groceries',
      type: TransactionType.expense,
      iconName: food.iconName,
      colorValue: food.colorValue,
      archived: food.archived,
    );
    await categories.seedDefaults();
    expect((await categories.find(categoryId))!.name, 'Groceries');
  });

  test(
    'explicit ids are honored but user-created rows get random ids',
    () async {
      const stableKey = 'default-account:Petty Cash';
      final explicitId = await accounts.add(
        name: 'Petty Cash',
        type: AccountType.cash,
        id: AppUtils.stableId(stableKey),
      );
      expect(explicitId, AppUtils.stableId(stableKey));
      expect(await accounts.find(explicitId), isNotNull);

      final randomId = await accounts.add(
        name: 'Holiday Fund',
        type: AccountType.savings,
      );
      expect(
        randomId,
        isNot(AppUtils.stableId('default-account:Holiday Fund')),
      );
      expect(randomId, isNot(explicitId));
    },
  );

  test('new transactions are pending and recorded in the outbox', () async {
    final account = (await accounts.all()).first;
    final category = (await categories.all()).first;
    final id = await transactions.add(
      TransactionInput(
        amountCents: 1550,
        type: TransactionType.expense,
        accountId: account.id,
        categoryId: category.id,
        note: 'Lunch',
        occurredAt: DateTime.now(),
      ),
    );

    final row = await transactions.find(id);
    expect(row, isNotNull);
    expect(row!.syncStatus, SyncStatus.pendingCreate.name);
    expect(row.amountCents, 1550);
    expect(
      (await db.syncQueueDao.all()).any((entry) => entry.entityId == id),
      isTrue,
    );
  });

  test('totals use integer cents and exclude soft-deleted rows', () async {
    final account = (await accounts.all()).first;
    final category = (await categories.all()).first;
    final id = await transactions.add(
      TransactionInput(
        amountCents: 10000,
        type: TransactionType.expense,
        accountId: account.id,
        categoryId: category.id,
        note: 'Groceries',
        occurredAt: DateTime.now(),
      ),
    );

    var totals = await transactions.totals();
    expect(totals[TransactionType.expense], 10000);

    await transactions.softDelete(id);
    totals = await transactions.totals();
    expect(totals[TransactionType.expense], 0);

    await transactions.restore(id);
    totals = await transactions.totals();
    expect(totals[TransactionType.expense], 10000);
  });

  test('search resolves category names to ids', () async {
    final account = (await accounts.all()).first;
    final category = (await categories.all()).firstWhere(
      (c) => c.name == 'Food',
    );
    await transactions.add(
      TransactionInput(
        amountCents: 500,
        type: TransactionType.expense,
        accountId: account.id,
        categoryId: category.id,
        note: 'hidden note',
        occurredAt: DateTime.now(),
      ),
    );

    final byName = await transactions
        .watch(const TransactionFilter(search: 'Food'))
        .first;
    expect(byName, hasLength(1));

    final byAmount = await transactions
        .watch(const TransactionFilter(search: '5.00'))
        .first;
    expect(byAmount, hasLength(1));

    final noMatch = await transactions
        .watch(const TransactionFilter(search: 'nothing-matches'))
        .first;
    expect(noMatch, isEmpty);
  });

  test('soft delete records a tombstone and keeps the row', () async {
    final account = (await accounts.all()).first;
    final category = (await categories.all()).first;
    final id = await transactions.add(
      TransactionInput(
        amountCents: 100,
        type: TransactionType.expense,
        accountId: account.id,
        categoryId: category.id,
        note: 'To delete',
        occurredAt: DateTime.now(),
      ),
    );
    await transactions.softDelete(id);

    final row = await transactions.find(id);
    expect(row, isNotNull);
    expect(row!.deletedAt, isNotNull);
    expect(row.syncStatus, SyncStatus.pendingDelete.name);
  });
}
