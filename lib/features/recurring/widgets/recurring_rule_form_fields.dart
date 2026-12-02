import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/focus_utils.dart';
import 'package:expense_manager/core/formatters.dart';

class RecurringRuleFormFields extends StatelessWidget {
  const RecurringRuleFormFields({
    super.key,
    required this.categories,
    required this.accounts,
    required this.currencyCode,
    required this.nameController,
    required this.amountController,
    required this.noteController,
    required this.type,
    required this.frequency,
    required this.categoryId,
    required this.accountId,
    required this.nextRunDate,
    required this.onTypeChanged,
    required this.onCategoryChanged,
    required this.onAccountChanged,
    required this.onFrequencyChanged,
    required this.onPickDate,
    required this.onSubmit,
    this.errorText,
  });

  /// Categories of the selected [type].
  final List<Category> categories;
  final List<Account> accounts;
  final String currencyCode;
  final TextEditingController nameController;
  final TextEditingController amountController;
  final TextEditingController noteController;
  final TransactionType type;
  final Recurrence frequency;
  final String? categoryId;
  final String? accountId;
  final DateTime nextRunDate;
  final ValueChanged<Set<TransactionType>> onTypeChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onAccountChanged;
  final ValueChanged<Recurrence?> onFrequencyChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;

  /// Validation message shown above the submit button. Shown inline because a
  /// SnackBar would render on the page beneath this modal sheet, out of view.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'New Recurring Transaction',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Name',
            helperText: 'e.g. Monthly rent',
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<TransactionType>(
          segments: const [
            ButtonSegment(
              value: TransactionType.expense,
              label: Text('Expense'),
            ),
            ButtonSegment(value: TransactionType.income, label: Text('Income')),
          ],
          selected: {type},
          onSelectionChanged: onTypeChanged,
        ),
        const SizedBox(height: 12),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Amount ($currencyCode)'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: categoryId,
          decoration: const InputDecoration(labelText: 'Category'),
          items: [
            for (final category in categories)
              DropdownMenuItem(value: category.id, child: Text(category.name)),
          ],
          onChanged: onCategoryChanged,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: accountId,
          decoration: const InputDecoration(labelText: 'Account'),
          items: [
            for (final account in accounts)
              DropdownMenuItem(value: account.id, child: Text(account.name)),
          ],
          onChanged: onAccountChanged,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<Recurrence>(
          isExpanded: true,
          initialValue: frequency,
          decoration: const InputDecoration(labelText: 'Frequency'),
          items: [
            for (final value in Recurrence.values)
              DropdownMenuItem(value: value, child: Text(value.label)),
          ],
          onChanged: onFrequencyChanged,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onPickDate,
          icon: const Icon(Icons.event),
          label: Text('First Run: ${AppFormatters.date(nextRunDate)}'),
        ),
        const SizedBox(height: 12),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: noteController,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        const SizedBox(height: 20),
        if (errorText != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              errorText!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(onPressed: onSubmit, child: const Text('Create Rule')),
      ],
    );
  }
}
