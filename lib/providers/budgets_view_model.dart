import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/money_input.dart';
import 'package:expense_manager/core/utils.dart';

import 'package:expense_manager/data/models/budget_progress.dart';
import 'package:expense_manager/core/services/budget_service.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';

/// State and actions for monthly and per-category budgets.
class BudgetsViewModel extends ChangeNotifier {
  BudgetsViewModel(this._repository, {this.onChanged});

  final BudgetRepository _repository;
  Future<void> Function()? onChanged;

  int _budgetCents = 0;
  Map<String, int> _categorySpend = const {};
  Map<String, int> _categoryBudgetLimits = const {};

  int get budgetCents => _budgetCents;
  Map<String, int> get categorySpend => _categorySpend;
  Map<String, int> get categoryBudgetLimits => _categoryBudgetLimits;

  set budgetCents(int value) {
    _budgetCents = value;
    notifyListeners();
  }

  set categorySpend(Map<String, int> value) {
    _categorySpend = value;
    notifyListeners();
  }

  set categoryBudgetLimits(Map<String, int> value) {
    _categoryBudgetLimits = value;
    notifyListeners();
  }

  BudgetSnapshot snapshot(int monthExpenseCents) => BudgetService.snapshot(
    budgetCents: _budgetCents,
    spentCents: monthExpenseCents,
  );

  String? warning(int monthExpenseCents, String currencyCode) =>
      AppPolicies.budgetWarning(_budgetCents, monthExpenseCents, currencyCode);

  String get amountText => AppPolicies.budgetAmountText(_budgetCents);

  List<CategoryBudgetProgress> progress(List<Category> categories) =>
      AppPolicies.categoryBudgetProgress(
        categories: categories,
        spend: _categorySpend,
        limits: _categoryBudgetLimits,
      );

  String categoryAmountText(String categoryId) =>
      AppPolicies.categoryBudgetAmountText(_categoryBudgetLimits, categoryId);

  Future<void> setBudget(int amountCents, DateTime currentMonth) async {
    await _repository.setMonth(
      AppUtils.monthKey(currentMonth),
      amountCents < 0 ? 0 : amountCents,
    );
    await _changed();
  }

  Future<void> setBudgetFromText(String text, DateTime currentMonth) =>
      setBudget(MoneyInput.centsOrZero(text), currentMonth);

  Future<void> setCategoryBudget(
    String categoryId,
    int amountCents,
    DateTime currentMonth,
  ) async {
    await _repository.setCategoryBudget(
      AppUtils.monthKey(currentMonth),
      categoryId,
      amountCents < 0 ? 0 : amountCents,
    );
    await _changed();
  }

  Future<void> setCategoryBudgetFromText(
    String categoryId,
    String text,
    DateTime currentMonth,
  ) =>
      setCategoryBudget(categoryId, MoneyInput.centsOrZero(text), currentMonth);

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
