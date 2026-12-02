import 'package:flutter/material.dart';

import 'package:expense_manager/data/local/app_database.dart';

/// Account/wallet dropdown built from the accounts passed by the screen.
class TransactionAccountField extends StatelessWidget {
  const TransactionAccountField({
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
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'Account / Wallet',
        prefixIcon: Icon(Icons.account_balance_wallet),
      ),
      items: [
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              account.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
      validator: (value) => value == null ? 'Choose an Account' : null,
    );
  }
}
