import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AccountRepository repository;
  late AccountsViewModel viewModel;

  setUp(() {
    db = AppDatabase.memory();
    repository = AccountRepository(db, 'accounts-test-device');
    viewModel = AccountsViewModel(
      repository,
      TransactionRepository(db, 'accounts-test-device'),
    );
  });

  tearDown(() async => db.close());

  test('save without an id creates a queued row', () async {
    await repository.save(
      name: 'Wallet',
      type: AccountType.wallet,
      currencyCode: 'INR',
      note: 'note',
    );

    final row = (await repository.all()).single;
    expect(row.name, 'Wallet');
    expect(row.note, 'note');
    expect(row.syncStatus, SyncStatus.pendingCreate.name);
  });

  test('save with an id updates without losing pending create', () async {
    final id = await repository.add(
      name: 'Before',
      type: AccountType.cash,
      currencyCode: 'INR',
    );

    await repository.save(
      id: id,
      name: 'After',
      type: AccountType.cash,
      currencyCode: 'INR',
    );

    final row = (await repository.all()).single;
    expect(row.name, 'After');
    expect(row.syncStatus, SyncStatus.pendingCreate.name);
  });

  test('delete soft-deletes and queues the removal', () async {
    final id = await repository.add(
      name: 'Gone',
      type: AccountType.cash,
      currencyCode: 'INR',
    );

    await repository.delete(id);

    final row = (await repository.allIncludingDeleted()).single;
    expect(row.deletedAt, isNotNull);
    expect(row.syncStatus, SyncStatus.pendingDelete.name);
  });

  test('view model normalizes currency and refreshes state', () async {
    var changed = 0;
    viewModel.onChanged = () async => changed++;

    await viewModel.saveAccount(
      name: 'Wallet',
      type: AccountType.wallet,
      currencyCode: 'not-a-currency',
    );
    await viewModel.load();
    await viewModel.refreshSummaries();

    final account = viewModel.accounts.single;
    expect(account.currencyCode, defaultCurrency);
    expect(viewModel.accountCurrency(account.id, 'XYZ'), defaultCurrency);
    expect(viewModel.accountSummaries.single.balanceCents, 0);
    expect(changed, 1);
  });
}
