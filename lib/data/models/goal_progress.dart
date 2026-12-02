import 'package:expense_manager/data/local/app_database.dart';

/// Read model for a savings-goal tile.
class GoalProgress {
  const GoalProgress({required this.goal, required this.fraction});

  factory GoalProgress.fromGoal(Goal goal) => GoalProgress(
    goal: goal,
    fraction: goal.targetCents > 0
        ? (goal.savedCents / goal.targetCents).clamp(0.0, 1.0)
        : 0.0,
  );

  final Goal goal;
  final double fraction;

  /// Display-only percentage derived once in the read model.
  double get percent => fraction * 100;
}
