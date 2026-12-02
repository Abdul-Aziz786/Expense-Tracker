import 'package:expense_manager/core/services/budget_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetSnapshot', () {
    test('computes remaining and usage', () {
      final snapshot = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 40000,
      );
      expect(snapshot.remainingCents, 60000);
      expect(snapshot.usedFraction, closeTo(0.4, 0.0001));
      expect(snapshot.usedPercent, closeTo(40, 0.0001));
      expect(snapshot.isOverBudget, isFalse);
    });

    test('reports the highest threshold crossed', () {
      expect(
        BudgetService.snapshot(
          budgetCents: 100000,
          spentCents: 60000,
        ).crossedThreshold,
        50,
      );
      expect(
        BudgetService.snapshot(
          budgetCents: 100000,
          spentCents: 76000,
        ).crossedThreshold,
        75,
      );
      expect(
        BudgetService.snapshot(
          budgetCents: 100000,
          spentCents: 130000,
        ).crossedThreshold,
        100,
      );
    });

    test('over-budget warning includes overage', () {
      final snapshot = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 112500,
      );
      expect(snapshot.isOverBudget, isTrue);
      expect(
        snapshot.warningMessage('January', currencyCode: 'USD'),
        contains('USD125.00'),
      );
    });

    test('no budget means no warning', () {
      final snapshot = BudgetService.snapshot(budgetCents: 0, spentCents: 100);
      expect(snapshot.crossedThreshold, isNull);
      expect(snapshot.warningMessage('January'), isNull);
    });
  });

  group('notification dedupe', () {
    test('only notifies when a new threshold is crossed', () {
      final snapshot = BudgetService.snapshot(
        budgetCents: 100000,
        spentCents: 60000,
      );
      expect(BudgetService.shouldNotify(snapshot, const {}), isTrue);
      expect(BudgetService.shouldNotify(snapshot, {50}), isFalse);
    });
  });
}
