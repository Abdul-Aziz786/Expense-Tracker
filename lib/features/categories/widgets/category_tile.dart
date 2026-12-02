import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/icons.dart';
import 'package:expense_manager/data/local/app_database.dart';

class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
        title: Text(
          category.name,
          style: category.archived
              ? const TextStyle(fontStyle: FontStyle.italic)
              : null,
        ),
        subtitle: Text(
          category.isCustom ? 'Custom Category' : 'Built-In Category',
        ),
        trailing: category.archived
            ? const Chip(label: Text('Archived'))
            : null,
        onTap: onTap,
      ),
    );
  }
}
