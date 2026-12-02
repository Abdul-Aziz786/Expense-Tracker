import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late TransactionRepository transactions;
  late TransactionFilter range;

  setUp(() async {
    db = AppDatabase.memory();
    final accounts = AccountRepository(db, 'sort-device');
    final categories = CategoryRepository(db, 'sort-device');
    transactions = TransactionRepository(db, 'sort-device');
    await accounts.seedDefaults();
    await categories.seedDefaults();

    final account = (await accounts.all()).first;
    final category = (await categories.all()).firstWhere(
      (row) => row.type == TransactionType.expense.name,
    );

    Future<void> add({
      required int cents,
      required DateTime at,
      required String note,
    }) => transactions.add(
      TransactionInput(
        amountCents: cents,
        type: TransactionType.expense,
        categoryId: category.id,
        accountId: account.id,
        note: note,
        occurredAt: at,
      ),
    );

    await add(cents: 1000, at: DateTime(2026, 7, 1, 10), note: 'Low');
    await add(cents: 3000, at: DateTime(2026, 7, 2, 10), note: 'High');
    await add(cents: 2000, at: DateTime(2026, 7, 2, 11), note: 'Mid');
    await add(cents: 9999, at: DateTime(2026, 6, 30, 10), note: 'Outside');
    await add(cents: 5000, at: DateTime(2026, 7, 3, 10), note: 'After');

    range = TransactionFilter(
      from: DateTime(2026, 7, 1),
      to: DateTime(2026, 7, 2),
    );
  });

  tearDown(() async {
    await db.close();
  });

  List<String> notes(List<Transaction> rows) =>
      rows.map((row) => row.note).toList();

  test('date range excludes rows outside the inclusive bounds', () async {
    final rows = await transactions.page(range, offset: 0, limit: 20);
    expect(notes(rows), containsAll(['Low', 'High', 'Mid']));
    expect(notes(rows), isNot(contains('Outside')));
    expect(notes(rows), isNot(contains('After')));
  });

  test('paged queries honour every sort option', () async {
    expect(
      notes(
        await transactions.page(
          range.copyWith(sort: TransactionSort.amountHighToLow),
          offset: 0,
          limit: 20,
        ),
      ),
      ['High', 'Mid', 'Low'],
    );
    expect(
      notes(
        await transactions.page(
          range.copyWith(sort: TransactionSort.amountLowToHigh),
          offset: 0,
          limit: 20,
        ),
      ),
      ['Low', 'Mid', 'High'],
    );
    expect(
      notes(
        await transactions.page(
          range.copyWith(sort: TransactionSort.oldestFirst),
          offset: 0,
          limit: 20,
        ),
      ),
      ['Low', 'High', 'Mid'],
    );
  });

  test('live watch honours the selected sort', () async {
    final rows = await transactions
        .watch(range.copyWith(sort: TransactionSort.oldestFirst))
        .first;
    expect(notes(rows), ['Low', 'High', 'Mid']);
  });
}
