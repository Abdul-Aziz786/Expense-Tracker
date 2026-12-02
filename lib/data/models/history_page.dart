import 'package:expense_manager/data/models/transaction_entity.dart';

/// One bounded page of transaction history in domain terms.
class HistoryPage {
  const HistoryPage({
    required this.items,
    required this.offset,
    required this.hasMore,
    required this.totalCount,
  });

  final List<TransactionEntity> items;
  final int offset;
  final bool hasMore;
  final int totalCount;
}
