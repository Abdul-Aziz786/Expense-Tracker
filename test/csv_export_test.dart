import 'package:csv/csv.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Spec §14: CSV header/format, major-unit amounts, and filtered exports that
/// include every matching row (not only the currently loaded page).
void main() {
  late AppDatabase db;
  late AccountRepository accounts;
  late CategoryRepository categories;
  late TransactionRepository transactions;
  late BackupService backup;
  late String cashId;
  late String bankId;
  late String foodId;
  late String salaryId;

  setUp(() async {
    db = AppDatabase.memory();
    accounts = AccountRepository(db, 'test-device');
    categories = CategoryRepository(db, 'test-device');
    transactions = TransactionRepository(db, 'test-device');
    backup = BackupService(db, 'test-device');
    cashId = await accounts.add(name: 'Cash', type: AccountType.cash);
    bankId = await accounts.add(name: 'Bank', type: AccountType.bank);
    foodId = await categories.add(name: 'Food', type: TransactionType.expense);
    salaryId = await categories.add(
      name: 'Salary',
      type: TransactionType.income,
    );
  });

  tearDown(() async {
    await db.close();
  });

  List<List<dynamic>> rowsOf(String csv) => Csv().decode(csv);

  Future<TransactionInput> input({
    required String note,
    required int amountCents,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    required DateTime occurredAt,
  }) async {
    return TransactionInput(
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      accountId: accountId,
      note: note,
      occurredAt: occurredAt,
    );
  }

  Future<AppProvider> providerWithFilter(TransactionFilter filter) async {
    final provider = AppProvider(db, 'test-device');
    addTearDown(provider.dispose);
    await provider.initialize();
    await provider.transactions.setFilter(filter);
    // Let the replaced history stream deliver its first value.
    await pumpEventQueue(times: 5);
    return provider;
  }

  test('CSV uses the exact header from the spec', () async {
    final csv = await backup.exportTransactionsCsv();

    expect(csv.split('\n').first, 'Date,Type,Category,Account,Amount,Note');
    expect(rowsOf(csv).first, [
      'Date',
      'Type',
      'Category',
      'Account',
      'Amount',
      'Note',
    ]);
  });

  test('CSV rows use ISO dates, labels and major-unit amounts', () async {
    await transactions.add(
      await input(
        note: 'Lunch',
        amountCents: 2500,
        type: TransactionType.expense,
        categoryId: foodId,
        accountId: cashId,
        occurredAt: DateTime.utc(2026, 7, 1, 10, 30),
      ),
    );
    await transactions.add(
      await input(
        note: 'Monthly Salary',
        amountCents: 250000,
        type: TransactionType.income,
        categoryId: salaryId,
        accountId: bankId,
        occurredAt: DateTime.utc(2026, 7, 2, 9),
      ),
    );

    final rows = rowsOf(await backup.exportTransactionsCsv());
    expect(rows, hasLength(3));

    final lunch = rows.firstWhere((r) => r[5] == 'Lunch');
    expect(lunch[0], '2026-07-01');
    expect(lunch[1], 'Expense');
    expect(lunch[2], 'Food');
    expect(lunch[3], 'Cash');
    expect(double.parse(lunch[4] as String), 25.0);
    expect(lunch[4].toString(), isNot(contains('2500')));

    final salary = rows.firstWhere((r) => r[5] == 'Monthly Salary');
    expect(salary[0], '2026-07-02');
    expect(salary[1], 'Income');
    expect(salary[2], 'Salary');
    expect(salary[3], 'Bank');
    expect(double.parse(salary[4] as String), 2500.0);
  });

  test('filtered export applies the active transaction filters', () async {
    await transactions.add(
      await input(
        note: 'Lunch',
        amountCents: 2500,
        type: TransactionType.expense,
        categoryId: foodId,
        accountId: cashId,
        occurredAt: DateTime.utc(2026, 7, 1),
      ),
    );
    await transactions.add(
      await input(
        note: 'Dinner',
        amountCents: 4000,
        type: TransactionType.expense,
        categoryId: foodId,
        accountId: cashId,
        occurredAt: DateTime.utc(2026, 7, 2),
      ),
    );
    await transactions.add(
      await input(
        note: 'Monthly Salary',
        amountCents: 250000,
        type: TransactionType.income,
        categoryId: salaryId,
        accountId: bankId,
        occurredAt: DateTime.utc(2026, 7, 3),
      ),
    );

    final provider = await providerWithFilter(
      const TransactionFilter().copyWith(
        type: TransactionType.expense,
        categoryId: foodId,
        limit: 50,
      ),
    );
    final rows = rowsOf(await provider.backup.exportCsv(filtered: true));

    expect(rows, hasLength(3));
    expect(rows.skip(1).map((r) => r[5]), containsAll(['Lunch', 'Dinner']));
    expect(rows.skip(1).map((r) => r[5]), isNot(contains('Monthly Salary')));
  });

  test(
    'filtered export includes ALL matching rows, not just one page',
    () async {
      for (var i = 0; i < 60; i++) {
        await transactions.add(
          await input(
            note: 'Food row ${i + 1}',
            amountCents: 1000 + i,
            type: TransactionType.expense,
            categoryId: foodId,
            accountId: cashId,
            occurredAt: DateTime.utc(2026, 7, 1).add(Duration(hours: i)),
          ),
        );
      }
      expect(
        await transactions.count(
          const TransactionFilter().copyWith(
            type: TransactionType.expense,
            categoryId: foodId,
          ),
        ),
        60,
      );

      final provider = await providerWithFilter(
        const TransactionFilter().copyWith(
          type: TransactionType.expense,
          categoryId: foodId,
          limit: 50,
        ),
      );
      final rows = rowsOf(await provider.backup.exportCsv(filtered: true));

      expect(
        rows.length - 1,
        60,
        reason:
            'a filtered CSV export must contain every matching transaction, '
            'even when more than one page of history exists',
      );
      for (var i = 1; i <= 60; i++) {
        expect(rows.any((r) => r[5] == 'Food row $i'), isTrue);
      }
    },
  );
}
