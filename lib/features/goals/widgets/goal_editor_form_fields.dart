import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';

class GoalEditorFormFields extends StatelessWidget {
  const GoalEditorFormFields({
    super.key,
    required this.currencyCode,
    required this.goal,
    required this.nameController,
    required this.targetController,
    required this.savedController,
    required this.targetDate,
    required this.iconName,
    required this.goalIcons,
    required this.onPickDate,
    required this.onIconChanged,
    required this.onSave,
  });

  final String currencyCode;
  final Goal? goal;
  final TextEditingController nameController;
  final TextEditingController targetController;
  final TextEditingController savedController;
  final DateTime? targetDate;
  final String iconName;
  final Map<String, IconData> goalIcons;
  final VoidCallback onPickDate;
  final ValueChanged<String> onIconChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          goal == null ? 'New Savings Goal' : 'Edit Goal',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Goal Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: targetController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Target ($currencyCode)'),
        ),
        const SizedBox(height: 12),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: savedController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Saved So Far ($currencyCode)',
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onPickDate,
          icon: const Icon(Icons.event),
          label: Text(
            targetDate == null
                ? 'Choose Target Date'
                : AppFormatters.date(targetDate!),
          ),
        ),
        const SizedBox(height: 12),
        Text('Icon', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(
          children: [
            for (final entry in goalIcons.entries)
              IconButton(
                icon: Icon(
                  entry.value,
                  color: entry.key == iconName
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                onPressed: () => onIconChanged(entry.key),
              ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: onSave, child: const Text('Save Goal')),
      ],
    );
  }
}
