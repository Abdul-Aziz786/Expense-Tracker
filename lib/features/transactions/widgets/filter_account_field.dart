import 'package:flutter/material.dart';

import 'package:expense_manager/data/local/app_database.dart';

class FilterAccountField extends StatelessWidget {
  const FilterAccountField({
    super.key,
    required this.accounts,
    required this.value,
    required this.onChanged,
  });

  final List<Account> accounts;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Account'),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Any Account'),
        ),
        ...accounts.map(
          (a) => DropdownMenuItem<String?>(value: a.id, child: Text(a.name)),
        ),
      ],
      onChanged: onChanged,
    );
  }
}
