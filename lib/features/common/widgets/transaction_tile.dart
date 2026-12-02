import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/constants/icons.dart';
import 'package:expense_manager/core/formatters.dart';

/// Pure presentational tile. It renders typed values supplied by state and
/// never reads a persistence row or performs a lookup.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.title,
    required this.type,
    required this.amountCents,
    required this.occurredAt,
    required this.categoryName,
    required this.accountName,
    required this.iconName,
    required this.colorValue,
    required this.currencyCode,
    this.onTap,
    this.trailing,
  });

  final String title;
  final TransactionType type;
  final int amountCents;
  final DateTime occurredAt;
  final String categoryName;
  final String accountName;
  final String iconName;
  final int? colorValue;
  final String currencyCode;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = type == TransactionType.income;
    final amount = AppFormatters.money(amountCents, currencyCode: currencyCode);
    final accent = Color(colorValue ?? 0xFF9E9E9E);
    final amountColor = isIncome
        ? Colors.green.shade600
        : theme.colorScheme.error;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(iconForName(iconName), color: accent, size: 21),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        '$categoryName • ${AppFormatters.dateShort(occurredAt)} • $accountName',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing:
          trailing ??
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 128),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: amountColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${isIncome ? '+' : '−'}$amount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                  ),
                ),
              ),
            ),
          ),
      onTap: onTap,
    );
  }
}
