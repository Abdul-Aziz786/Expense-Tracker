import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/models/account_summary.dart';

class AccountTile extends StatelessWidget {
  const AccountTile({
    super.key,
    required this.summary,
    required this.typeLabel,
    required this.onTap,
  });

  final AccountSummary summary;
  final String typeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final account = summary.account;
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(_iconFor(account.type))),
        title: Text(account.name),
        subtitle: Text('$typeLabel • ${account.currencyCode}'),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                AppFormatters.money(
                  summary.balanceCents,
                  currencyCode: account.currencyCode,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              'balance',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

IconData _iconFor(String type) {
  if (type == AccountType.creditCard.name) return Icons.credit_card;
  if (type == AccountType.bank.name) return Icons.account_balance;
  if (type == AccountType.savings.name) return Icons.savings;
  if (type == AccountType.wallet.name) return Icons.wallet;
  return Icons.money;
}
