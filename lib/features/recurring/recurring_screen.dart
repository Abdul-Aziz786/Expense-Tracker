import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/recurring_view_model.dart';
import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/recurring/widgets/recurring_info_card.dart';
import 'package:expense_manager/features/recurring/widgets/recurring_rule_card.dart';
import 'package:expense_manager/features/recurring/widgets/recurring_rule_editor.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recurring = context.watch<RecurringViewModel>();
    final currencyCode = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring Transactions'),
        actions: [
          IconButton(
            tooltip: 'Generate Due Transactions Now',
            icon: const Icon(Icons.sync),
            onPressed: () => _generateDue(context, recurring),
          ),
        ],
      ),
      body: recurring.recurringRules.isEmpty
          ? const EmptyState(
              icon: Icons.repeat,
              title: 'No Recurring Rules',
              message:
                  'Set up a rule for rent, subscriptions or salary so '
                  'transactions are created automatically.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                const RecurringInfoCard(),
                const SizedBox(height: 12),
                ...recurring.recurringRules.map(
                  (rule) => RecurringRuleCard(
                    rule: rule,
                    currencyCode: currencyCode,
                    onToggleActive: () =>
                        recurring.setRecurringActive(rule.id, !rule.isActive),
                    onDelete: () => recurring.deleteRecurring(rule.id),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'New Recurring Transaction',
        onPressed: () => showRecurringRuleEditor(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  static Future<void> _generateDue(
    BuildContext context,
    RecurringViewModel recurring,
  ) async {
    final count = await recurring.generateRecurring();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 0
                ? 'Nothing Due Yet'
                : 'Created $count transaction${count == 1 ? '' : 's'}',
          ),
        ),
      );
    }
  }
}
