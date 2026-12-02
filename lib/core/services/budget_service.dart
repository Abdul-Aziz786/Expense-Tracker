import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/formatters.dart';

class BudgetSnapshot {
  const BudgetSnapshot({required this.limitCents, required this.spentCents});

  final int limitCents;
  final int spentCents;

  int get remainingCents => limitCents - spentCents;
  bool get hasBudget => limitCents > 0;

  double get usedFraction => hasBudget ? spentCents / limitCents : 0;

  double get usedPercent => usedFraction * 100;

  bool get isOverBudget => hasBudget && spentCents > limitCents;

  /// Highest threshold actually crossed, or null below 50%.
  int? get crossedThreshold {
    if (!hasBudget) return null;
    int? crossed;
    for (final threshold in budgetWarningThresholds) {
      if (usedPercent >= threshold) crossed = threshold;
    }
    return crossed;
  }

  String? warningMessage(
    String monthLabel, {
    String currencyCode = defaultCurrency,
  }) {
    final threshold = crossedThreshold;
    if (threshold == null) return null;
    if (isOverBudget) {
      return 'Budget exceeded by '
          '${AppFormatters.money(spentCents - limitCents, currencyCode: currencyCode)}.';
    }
    if (threshold == 100) {
      return 'You have used 100% of your $monthLabel budget.';
    }
    return 'You have used $threshold% of your $monthLabel budget.';
  }
}

class BudgetService {
  const BudgetService();

  static BudgetSnapshot snapshot({
    required int budgetCents,
    required int spentCents,
  }) => BudgetSnapshot(limitCents: budgetCents, spentCents: spentCents);

  /// True only when a threshold has just been crossed and not yet notified.
  static bool shouldNotify(BudgetSnapshot snapshot, Set<int> alreadyNotified) {
    final crossed = snapshot.crossedThreshold;
    return crossed != null && !alreadyNotified.contains(crossed);
  }
}
