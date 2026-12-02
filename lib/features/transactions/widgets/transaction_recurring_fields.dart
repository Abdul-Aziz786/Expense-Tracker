import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';

/// Recurring toggle, kept separate so the body can place it exactly where the
/// original form had it.
class TransactionRecurringSwitch extends StatelessWidget {
  const TransactionRecurringSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: const Text('Recurring Transaction'),
      subtitle: const Text('Repeat This Automatically'),
    );
  }
}

/// Frequency dropdown shown only for new recurring transactions.
class TransactionFrequencyField extends StatelessWidget {
  const TransactionFrequencyField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Recurrence value;
  final ValueChanged<Recurrence?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<Recurrence>(
      isExpanded: true,
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Frequency'),
      items: [
        for (final frequency in Recurrence.values)
          DropdownMenuItem(
            value: frequency,
            child: Text(
              frequency.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
