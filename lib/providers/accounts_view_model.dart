import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';

import 'package:expense_manager/data/models/account_summary.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';

/// State and actions for the Accounts screen and account pickers.
class AccountsViewModel extends ChangeNotifier {
  AccountsViewModel(this._repository, this._transactions, {this.onChanged});

  final AccountRepository _repository;
  final TransactionRepository _transactions;
  Future<void> Function()? onChanged;

  List<Account> _accounts = const [];
  List<AccountSummary> _accountSummaries = const [];
  final Map<String, String> _accountCurrencies = <String, String>{};

  List<Account> get accounts => _accounts;
  List<AccountSummary> get accountSummaries => _accountSummaries;
  Map<String, String> get accountCurrencies => _accountCurrencies;

  /// The account flagged as default; accounts are sorted by name, so the
  /// first row is only a fallback.
  String? get defaultAccountId => _accounts.isEmpty
      ? null
      : _accounts
            .firstWhere((a) => a.isDefault, orElse: () => _accounts.first)
            .id;

  Map<String, String> get historyAccountNames => {
    for (final account in _accounts) account.id: account.name,
  };

  set accounts(List<Account> rows) {
    _accounts = rows;
    notifyListeners();
  }

  String accountName(String id) => AppPolicies.accountName(_accounts, id);

  String accountCurrency(String id, String baseCurrency) =>
      _accountCurrencies[id] ?? baseCurrency;

  Future<void> load() async => accounts = await _repository.all();

  Future<void> reloadAccountCurrencies() async {
    _accountCurrencies.clear();
    for (final account in await _repository.allIncludingDeleted()) {
      _accountCurrencies[account.id] = account.currencyCode;
    }
    notifyListeners();
  }

  Future<void> refreshSummaries() async {
    _accountSummaries = [
      for (final account in _accounts)
        AccountSummary.fromTotals(
          account,
          await _transactions.totals(accountId: account.id),
        ),
    ];
    notifyListeners();
  }

  Future<void> saveAccount({
    String? id,
    required String name,
    required AccountType type,
    required String currencyCode,
    int? colorValue,
    String note = '',
    bool isDefault = false,
  }) async {
    await _repository.save(
      id: id,
      name: name,
      type: type,
      currencyCode: AppPolicies.normalizeCurrencyCode(currencyCode),
      colorValue: colorValue,
      note: note,
      isDefault: isDefault,
    );
    await reloadAccountCurrencies();
    await _changed();
  }

  Future<void> deleteAccount(String id) async {
    await _repository.delete(id);
    await reloadAccountCurrencies();
    await _changed();
  }

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
