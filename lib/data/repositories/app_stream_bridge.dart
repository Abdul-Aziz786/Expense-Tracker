import 'dart:async';

import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';

/// Owns live-query subscriptions so the ChangeNotifier facade only applies
/// emitted values and notifies listeners.
class AppStreamBridge {
  AppStreamBridge({
    required this.accounts,
    required this.categories,
    required this.goals,
    required this.recurring,
    required this.transactions,
    required this.budgets,
    required this.db,
  });

  final AccountRepository accounts;
  final CategoryRepository categories;
  final GoalRepository goals;
  final RecurringRepository recurring;
  final TransactionRepository transactions;
  final BudgetRepository budgets;
  final AppDatabase db;

  final List<StreamSubscription> _subscriptions = [];
  StreamSubscription<int>? _historyCountSubscription;

  void start({
    required void Function(List<Account> rows) onAccounts,
    required void Function(List<Category> rows) onCategories,
    required void Function(List<Goal> rows) onGoals,
    required void Function(List<RecurringRule> rows) onRecurring,
    required void Function(List<Transaction> rows) onRecent,
    required void Function(Budget? budget) onBudget,
  }) {
    _subscriptions.addAll([
      accounts.watchAll().listen(onAccounts),
      categories.watchAll().listen(onCategories),
      goals.watchAll().listen(onGoals),
      recurring.watchAll().listen(onRecurring),
      db.transactionsDao.watchPage(limit: 10).listen(onRecent),
      budgets.watchMonth(AppUtils.monthKey(DateTime.now())).listen(onBudget),
    ]);
  }

  void listenHistoryCount(
    TransactionFilter filter, {
    required int generation,
    required int Function() currentGeneration,
    required void Function(int count) onCount,
  }) {
    _historyCountSubscription?.cancel();
    _historyCountSubscription = transactions.watchCount(filter).listen((count) {
      if (generation != currentGeneration()) return;
      onCount(count);
    });
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _historyCountSubscription?.cancel();
  }
}
