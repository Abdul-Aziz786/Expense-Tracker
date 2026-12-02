import 'package:flutter/material.dart';

import 'package:expense_manager/data/models/transaction_models.dart';

class FilterSortField extends StatelessWidget {
  const FilterSortField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TransactionSort value;
  final ValueChanged<TransactionSort> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<TransactionSort>(
      isExpanded: true,
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Sort By'),
      items: TransactionSort.values
          .map(
            (sort) => DropdownMenuItem<TransactionSort>(
              value: sort,
              child: Text(sort.label),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}
