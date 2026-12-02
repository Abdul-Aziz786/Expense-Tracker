import 'package:expense_manager/data/models/transaction_entity.dart';
import 'package:expense_manager/data/models/history_category_label.dart';
import 'package:expense_manager/data/models/transaction_history_item.dart';

/// Turns a domain transaction into the read model rendered by history widgets.
class HistoryItemProjector {
  const HistoryItemProjector({
    required this.categories,
    required this.accountNames,
    required this.currencyCodeFor,
  });

  final Map<String, HistoryCategoryLabel> categories;
  final Map<String, String> accountNames;
  final String Function(String accountId) currencyCodeFor;

  TransactionHistoryItem call(TransactionEntity transaction) {
    final category = categories[transaction.categoryId];
    return TransactionHistoryItem(
      id: transaction.id,
      title: transaction.note.isEmpty
          ? category?.name ?? 'Transaction'
          : transaction.note,
      categoryName: category?.name ?? 'Other',
      accountName: accountNames[transaction.accountId] ?? 'Account',
      iconName: category?.iconName ?? 'category',
      colorValue: category?.colorValue,
      currencyCode: currencyCodeFor(transaction.accountId),
      amountCents: transaction.amountCents,
      type: transaction.type,
      occurredAt: transaction.occurredAt,
    );
  }
}
