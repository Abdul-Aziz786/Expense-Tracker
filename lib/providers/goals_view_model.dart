import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/money_input.dart';

import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/models/goal_progress.dart';

/// State and actions for the Savings Goals screen.
class GoalsViewModel extends ChangeNotifier {
  GoalsViewModel(this._repository, {this.onChanged});

  final GoalRepository _repository;
  Future<void> Function()? onChanged;

  List<Goal> _goals = const [];

  List<Goal> get goals => _goals;

  List<GoalProgress> get goalProgressList =>
      _goals.map(GoalProgress.fromGoal).toList();

  void replaceGoals(List<Goal> rows) {
    _goals = rows;
    notifyListeners();
  }

  String goalAmountText(int cents) => MoneyInput.displayText(cents);

  Future<void> saveGoal({
    String? id,
    required String name,
    required int targetCents,
    int savedCents = 0,
    DateTime? targetDate,
    String iconName = 'savings',
  }) async {
    await _repository.save(
      id: id,
      name: name,
      targetCents: targetCents,
      savedCents: savedCents,
      targetDate: targetDate,
      iconName: iconName,
    );
    await _changed();
  }

  Future<void> saveGoalFromText({
    String? id,
    required String name,
    required String targetText,
    required String savedText,
    DateTime? targetDate,
    required String iconName,
  }) => saveGoal(
    id: id,
    name: name,
    targetCents: MoneyInput.centsOrZero(targetText),
    savedCents: MoneyInput.centsOrZero(savedText),
    targetDate: targetDate,
    iconName: iconName,
  );

  Future<void> contributeToGoal(String id, int deltaCents) async {
    await _repository.contribute(id, deltaCents);
    await _changed();
  }

  Future<void> contributeToGoalFromText(String id, String text) =>
      contributeToGoal(id, MoneyInput.centsOrZero(text));

  Future<void> deleteGoal(String id) async {
    await _repository.delete(id);
    await _changed();
  }

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
