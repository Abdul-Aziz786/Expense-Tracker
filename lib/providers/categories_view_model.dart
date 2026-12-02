import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/models/history_category_label.dart';

import 'package:expense_manager/data/repositories/category_repository.dart';

/// State and actions for the Categories screen and category pickers.
class CategoriesViewModel extends ChangeNotifier {
  CategoriesViewModel(this._repository, {this.onChanged});

  final CategoryRepository _repository;
  Future<void> Function()? onChanged;

  List<Category> _categories = const [];

  List<Category> get categories => _categories;

  List<Category> get expenseCategories =>
      AppPolicies.categoriesOfType(_categories, TransactionType.expense);

  List<Category> get incomeCategories =>
      AppPolicies.categoriesOfType(_categories, TransactionType.income);

  List<HistoryCategoryLabel> get historyCategoryLabels => [
    for (final category in _categories)
      HistoryCategoryLabel(
        id: category.id,
        name: category.name,
        iconName: category.iconName,
        colorValue: category.colorValue,
      ),
  ];

  set categories(List<Category> rows) {
    _categories = rows;
    notifyListeners();
  }

  Future<void> load() async => categories = await _repository.all();

  String categoryName(String id) => AppPolicies.categoryName(_categories, id);

  Future<void> saveCategory({
    String? id,
    required String name,
    required TransactionType type,
    required String iconName,
    int? colorValue,
    bool archived = false,
  }) async {
    await _repository.save(
      id: id,
      name: name,
      type: type,
      iconName: iconName,
      colorValue: colorValue,
      archived: archived,
    );
    await _changed();
  }

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
