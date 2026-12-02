import 'package:expense_manager/data/local/app_database.dart';

/// Read model for a category-budget tile. All limit/spend arithmetic lives in
/// the provider before the value reaches the widget.
class CategoryBudgetProgress {
  const CategoryBudgetProgress({
    required this.category,
    required this.spentCents,
    required this.limitCents,
  });

  final Category category;
  final int spentCents;
  final int? limitCents;

  double get fraction {
    final limit = limitCents;
    if (limit == null || limit <= 0) return 0;
    return (spentCents / limit).clamp(0.0, 1.0);
  }
}
