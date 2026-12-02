import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/constants/icons.dart';
import 'package:expense_manager/core/focus_utils.dart';

class CategoryEditorForm extends StatelessWidget {
  const CategoryEditorForm({
    super.key,
    required this.title,
    required this.nameController,
    required this.type,
    required this.iconName,
    required this.colorValue,
    required this.archived,
    required this.onTypeChanged,
    required this.onIconSelected,
    required this.onColorSelected,
    required this.onArchivedChanged,
    required this.onSave,
  });

  static const swatches = <int?>[
    null,
    0xFF2563EB,
    0xFF16A34A,
    0xFFDC2626,
    0xFF9333EA,
    0xFFF59E0B,
  ];

  final String title;
  final TextEditingController nameController;
  final TransactionType type;
  final String iconName;
  final int? colorValue;
  final bool archived;
  final ValueChanged<Set<TransactionType>> onTypeChanged;
  final ValueChanged<String> onIconSelected;
  final ValueChanged<int?> onColorSelected;
  final ValueChanged<bool> onArchivedChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Name'),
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
        Text('Icon', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(
          children: [
            for (final entry in categoryIcons.entries)
              IconButton(
                icon: Icon(
                  entry.value,
                  color: entry.key == iconName
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                onPressed: () => onIconSelected(entry.key),
              ),
          ],
        ),
        Text('Color', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final swatch in swatches)
              ChoiceChip(
                label: const SizedBox(width: 18, height: 18),
                selected: colorValue == swatch,
                avatar: CircleAvatar(
                  backgroundColor: swatch == null
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : Color(swatch),
                  radius: 10,
                ),
                onSelected: (_) => onColorSelected(swatch),
              ),
          ],
        ),
        SwitchListTile(
          value: archived,
          onChanged: onArchivedChanged,
          title: const Text('Archived'),
          subtitle: const Text('Hidden from new transactions'),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onSave, child: const Text('Save Category')),
      ],
    );
  }
}
