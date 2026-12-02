import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/icons.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';

class CategoryBudgetTile extends StatelessWidget {
  const CategoryBudgetTile({
    super.key,
    required this.category,
    required this.spentCents,
    required this.limitCents,
    required this.fraction,
    required this.currencyCode,
    required this.onEdit,
  });

  final Category category;
  final int spentCents;
  final int? limitCents;
  final double fraction;
  final String currencyCode;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final limit = limitCents;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(category.colorValue ?? 0xFF9E9E9E)
              .withValues(alpha: 0.16),
          child: Icon(
            iconForName(category.iconName),
            color: Color(category.colorValue ?? 0xFF9E9E9E),
          ),
        ),
        title: Text(category.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                limit == null
                    ? '${AppFormatters.money(spentCents, currencyCode: currencyCode)} spent'
                    : '${AppFormatters.money(spentCents, currencyCode: currencyCode)} of '
                          '${AppFormatters.money(limit, currencyCode: currencyCode)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Set ${category.name} Monthly Budget',
          icon: const Icon(Icons.edit),
          onPressed: onEdit,
        ),
      ),
    );
  }
}
