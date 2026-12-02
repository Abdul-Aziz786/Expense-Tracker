import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';

class DefaultCategory {
  const DefaultCategory(this.name, this.type, this.iconName, this.colorValue);

  final String name;
  final TransactionType type;
  final String iconName;
  final int colorValue;
}

const defaultExpenseCategories = <DefaultCategory>[
  DefaultCategory('Food', TransactionType.expense, 'restaurant', 0xFFFF7043),
  DefaultCategory('Travel', TransactionType.expense, 'flight', 0xFF42A5F5),
  DefaultCategory(
    'Shopping',
    TransactionType.expense,
    'shopping_bag',
    0xFFEC407A,
  ),
  DefaultCategory('Bills', TransactionType.expense, 'receipt_long', 0xFF5C6BC0),
  DefaultCategory('Rent', TransactionType.expense, 'home', 0xFF8D6E63),
  DefaultCategory(
    'Entertainment',
    TransactionType.expense,
    'movie',
    0xFFAB47BC,
  ),
  DefaultCategory(
    'Health',
    TransactionType.expense,
    'health_and_safety',
    0xFF66BB6A,
  ),
  DefaultCategory('Education', TransactionType.expense, 'school', 0xFF29B6F6),
  DefaultCategory(
    'Subscription',
    TransactionType.expense,
    'subscriptions',
    0xFF7E57C2,
  ),
  DefaultCategory('Other', TransactionType.expense, 'category', 0xFF9E9E9E),
];

const defaultIncomeCategories = <DefaultCategory>[
  DefaultCategory('Salary', TransactionType.income, 'payments', 0xFF43A047),
  DefaultCategory('Freelance', TransactionType.income, 'work', 0xFF1E88E5),
  DefaultCategory('Business', TransactionType.income, 'storefront', 0xFF8E24AA),
  DefaultCategory(
    'Investment',
    TransactionType.income,
    'trending_up',
    0xFF00897B,
  ),
  DefaultCategory('Gift', TransactionType.income, 'card_giftcard', 0xFFEF6C00),
  DefaultCategory('Other', TransactionType.income, 'category', 0xFF9E9E9E),
];

/// Ids used by guests, local-only databases and older signed-in devices.
final defaultCategoryIds =
    [...defaultExpenseCategories, ...defaultIncomeCategories]
        .map(
          (spec) => AppUtils.stableId(
            'default-category:${spec.type.name}:${spec.name}',
          ),
        )
        .toSet();

/// Cloud row ids are globally unique, so a second account's built-in rows need
/// owner-scoped ids; otherwise RLS rejects the upsert against another owner's
/// row with the same id.
String defaultCategoryIdFor(String owner, TransactionType type, String name) =>
    owner == 'local'
    ? AppUtils.stableId('default-category:${type.name}:$name')
    : AppUtils.stableId('default-category:$owner:${type.name}:$name');

Set<String> defaultCategoryIdsFor(String owner) => [
  ...defaultExpenseCategories,
  ...defaultIncomeCategories,
].map((spec) => defaultCategoryIdFor(owner, spec.type, spec.name)).toSet();
