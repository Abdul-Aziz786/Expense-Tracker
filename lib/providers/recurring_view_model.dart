import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/money_input.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';

import 'package:expense_manager/data/repositories/recurring_repository.dart';

/// State and actions for recurring rules.
class RecurringViewModel extends ChangeNotifier {
  RecurringViewModel(this._repository, this._transactions, {this.onChanged});

  final RecurringRepository _repository;
  final TransactionRepository _transactions;
  Future<void> Function()? onChanged;

  List<RecurringRule> _recurringRules = const [];

  List<RecurringRule> get recurringRules => _recurringRules;

  set recurringRules(List<RecurringRule> rows) {
    _recurringRules = rows;
    notifyListeners();
  }

  DateTime defaultNextRunDate() => AppPolicies.defaultRecurringNextRunDate();

  Future<String> saveRecurring(RecurringInput input) => _repository.add(input);

  bool isRecurringInputValid({
    required String name,
    required String amountText,
    required String? categoryId,
    required String? accountId,
  }) => AppPolicies.isRecurringInputValid(
    name: name,
    amountText: amountText,
    categoryId: categoryId,
    accountId: accountId,
  );

  Future<void> saveRecurringFromText({
    required String name,
    required String amountText,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    required Recurrence frequency,
    required DateTime nextRunDate,
    required String note,
  }) => saveRecurring(
    RecurringInput(
      name: name.trim(),
      amountCents: MoneyInput.parseCents(amountText),
      type: type,
      categoryId: categoryId,
      accountId: accountId,
      frequency: frequency,
      nextRunDate: nextRunDate,
      note: note.trim(),
    ),
  );

  Future<void> setRecurringActive(String id, bool active) async {
    await _repository.setActiveById(id, active);
    notifyListeners();
  }

  Future<void> deleteRecurring(String id) async {
    await _repository.delete(id);
    notifyListeners();
  }

  Future<int> generateRecurring() async {
    final count = await _repository.generateDue(_transactions);
    if (count > 0) await _changed();
    return count;
  }

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
