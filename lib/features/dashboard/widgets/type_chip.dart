import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';

class TypeChip extends StatelessWidget {
  const TypeChip({
    super.key,
    required this.type,
    required this.cents,
    required this.color,
    required this.currency,
    required this.selected,
    required this.onPressed,
  });

  final TransactionType type;
  final int cents;
  final Color color;
  final String currency;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = type == TransactionType.income ? 'Income' : 'Expenses';
    return ActionChip(
      avatar: CircleAvatar(radius: 5, backgroundColor: color),
      label: Text(
        '$label · ${AppFormatters.money(cents, currencyCode: currency)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      backgroundColor: selected ? color.withValues(alpha: 0.14) : null,
      side: BorderSide(color: color.withValues(alpha: selected ? 0.6 : 0.25)),
      onPressed: onPressed,
      tooltip: 'Show $label transactions',
    );
  }
}
