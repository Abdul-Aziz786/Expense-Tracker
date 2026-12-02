import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/goals_view_model.dart';
import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/goals/widgets/goal_card.dart';
import 'package:expense_manager/features/goals/widgets/goal_contribution_dialog.dart';
import 'package:expense_manager/features/goals/widgets/goal_editor_sheet.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalsViewModel>();
    final currencyCode = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      body: goals.goals.isEmpty
          ? const EmptyState(
              icon: Icons.savings,
              title: 'No Goals Yet',
              message:
                  'Create a goal to track progress towards something you want.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                ...goals.goalProgressList.map(
                  (progress) => GoalCard(
                    progress: progress,
                    currencyCode: currencyCode,
                    onEdit: () => showGoalEditor(
                      context,
                      goals,
                      currencyCode,
                      progress.goal,
                    ),
                    onContribute: () => showGoalContributionDialog(
                      context,
                      goals,
                      currencyCode,
                      progress.goal.id,
                    ),
                    onDelete: () => goals.deleteGoal(progress.goal.id),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'New Savings Goal',
        onPressed: () => showGoalEditor(context, goals, currencyCode, null),
        child: const Icon(Icons.add),
      ),
    );
  }
}
