import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/focus_utils.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/budgets_view_model.dart';
import 'package:expense_manager/features/common/widgets/app_dialog.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/budgets/widgets/budget_summary_card.dart';
import 'package:expense_manager/features/budgets/widgets/category_budget_tile.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final budgets = context.watch<BudgetsViewModel>();
    final categories = context.watch<CategoriesViewModel>();
    final snapshot = context.watch<SnapshotViewModel>();
    final currencyCode = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );
    final budget = budgets.snapshot(snapshot.monthExpense);
    final warning = budgets.warning(snapshot.monthExpense, currencyCode);

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          BudgetSummaryCard(
            title: 'Monthly Budget • ${AppFormatters.month(DateTime.now())}',
            amountText: budgets.amountText,
            currencyCode: currencyCode,
            progressFraction: budget.usedFraction.clamp(0.0, 1.0),
            isOverBudget: budget.isOverBudget,
            summaryText:
                'Spent '
                '${AppFormatters.money(budget.spentCents, currencyCode: currencyCode)} • '
                'Remaining '
                '${AppFormatters.money(budget.remainingCents, currencyCode: currencyCode)} • '
                '${AppFormatters.percent(budget.usedPercent)} used',
            warning: warning,
            onSaveAmount: (text) async {
              await budgets.setBudgetFromText(text, snapshot.currentMonth);
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Budget Saved')));
              }
            },
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Category Budgets'),
          const SizedBox(height: 8),
          if (categories.expenseCategories.isEmpty)
            const Text('No expense categories available.')
          else
            ...budgets
                .progress(categories.categories)
                .map(
                  (progress) => CategoryBudgetTile(
                    category: progress.category,
                    spentCents: progress.spentCents,
                    limitCents: progress.limitCents,
                    fraction: progress.fraction,
                    currencyCode: currencyCode,
                    onEdit: () => _editCategoryBudget(
                      context,
                      budgets,
                      snapshot.currentMonth,
                      currencyCode,
                      progress.category.id,
                      progress.category.name,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Future<void> _editCategoryBudget(
    BuildContext context,
    BudgetsViewModel budgets,
    DateTime month,
    String currencyCode,
    String categoryId,
    String name,
  ) async {
    final controller = TextEditingController(
      text: budgets.categoryAmountText(categoryId),
    );
    final result = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        icon: Icons.edit_outlined,
        tone: AppDialogTone.neutral,
        title: '$name Monthly Budget',
        content: TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Amount ($currencyCode)'),
        ),
        cancelLabel: 'Cancel',
        confirmLabel: 'Save',
        onCancel: () => Navigator.pop(dialogContext, false),
        onConfirm: () => Navigator.pop(dialogContext, true),
      ),
    );
    if (result == true && context.mounted) {
      await budgets.setCategoryBudgetFromText(
        categoryId,
        controller.text,
        month,
      );
    }
  }
}
