import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/categories/widgets/category_editor_form.dart';
import 'package:expense_manager/features/categories/widgets/category_tile.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoriesViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          for (final type in TransactionType.values) ...[
            SectionHeader(title: type.label),
            const SizedBox(height: 8),
            ...categories.categories
                .where((c) => c.type == type.name)
                .map(
                  (category) => CategoryTile(
                    category: category,
                    onTap: () => _showEditor(context, categories, category),
                  ),
                ),
            const SizedBox(height: 16),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'New Category',
        onPressed: () => _showEditor(context, categories, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  static Future<void> _showEditor(
    BuildContext context,
    CategoriesViewModel categories,
    Category? category,
  ) async {
    final name = TextEditingController(text: category?.name ?? '');
    var type = category == null
        ? TransactionType.expense
        : TransactionTypeX.fromWire(category.type);
    var iconName = category?.iconName ?? 'category';
    var colorValue = category?.colorValue;
    var archived = category?.archived ?? false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setState) => CategoryEditorForm(
            title: category == null ? 'New Category' : 'Edit ${category.name}',
            nameController: name,
            type: type,
            iconName: iconName,
            colorValue: colorValue,
            archived: archived,
            onTypeChanged: (value) => setState(() => type = value.first),
            onIconSelected: (value) => setState(() => iconName = value),
            onColorSelected: (value) => setState(() => colorValue = value),
            onArchivedChanged: (value) => setState(() => archived = value),
            onSave: () async {
              if (name.text.trim().isEmpty) return;
              await categories.saveCategory(
                id: category?.id,
                name: name.text.trim(),
                type: type,
                iconName: iconName,
                colorValue: colorValue,
                archived: archived,
              );
              if (sheetContext.mounted) Navigator.pop(sheetContext);
            },
          ),
        ),
      ),
    );
  }
}
