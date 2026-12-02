import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';

class FilterTypeChips extends StatelessWidget {
  const FilterTypeChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final TransactionType? selected;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('All'),
          selected: selected == null,
          onSelected: (_) => onChanged(null),
        ),
        ...TransactionType.values.map(
          (type) => ChoiceChip(
            label: Text(type.label),
            selected: selected == type,
            onSelected: (_) => onChanged(type),
          ),
        ),
      ],
    );
  }
}
