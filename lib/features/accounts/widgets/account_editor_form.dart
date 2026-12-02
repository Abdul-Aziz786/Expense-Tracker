import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/focus_utils.dart';

class AccountEditorForm extends StatelessWidget {
  const AccountEditorForm({
    super.key,
    required this.title,
    required this.nameController,
    required this.noteController,
    required this.type,
    required this.currency,
    required this.supportedCurrencyCodes,
    required this.isDefault,
    required this.onTypeChanged,
    required this.onCurrencyChanged,
    required this.onDefaultChanged,
    required this.onSave,
    this.onDelete,
  });

  final String title;
  final TextEditingController nameController;
  final TextEditingController noteController;
  final AccountType type;
  final String currency;
  final List<String> supportedCurrencyCodes;
  final bool isDefault;
  final ValueChanged<AccountType?> onTypeChanged;
  final ValueChanged<String?> onCurrencyChanged;
  final ValueChanged<bool> onDefaultChanged;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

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
          decoration: const InputDecoration(labelText: 'Account Name'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<AccountType>(
          isExpanded: true,
          initialValue: type,
          decoration: const InputDecoration(labelText: 'Type'),
          items: [
            for (final value in AccountType.values)
              DropdownMenuItem(value: value, child: Text(value.label)),
          ],
          onChanged: onTypeChanged,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: currency,
          decoration: const InputDecoration(
            labelText: 'Currency code',
            helperText: 'Cached exchange rates are used when offline',
          ),
          items: [
            for (final code in supportedCurrencyCodes)
              DropdownMenuItem(value: code, child: Text(code)),
          ],
          onChanged: onCurrencyChanged,
        ),
        const SizedBox(height: 12),
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: noteController,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
        ),
        SwitchListTile(
          value: isDefault,
          onChanged: onDefaultChanged,
          title: const Text('Default Account'),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onSave, child: const Text('Save Account')),
        if (onDelete != null)
          TextButton.icon(
            onPressed: onDelete,
            icon: const Icon(Icons.delete),
            label: const Text('Remove Account'),
          ),
      ],
    );
  }
}
