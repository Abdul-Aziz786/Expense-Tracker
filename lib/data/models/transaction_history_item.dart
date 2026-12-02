import 'package:expense_manager/core/constants/enums.dart';

/// Display-ready transaction row produced by presentation state.
///
/// Persistence rows, repositories and lookup tables never reach widgets.
class TransactionHistoryItem {
  const TransactionHistoryItem({
    required this.id,
    required this.title,
    required this.categoryName,
    required this.accountName,
    required this.iconName,
    this.colorValue,
    required this.currencyCode,
    required this.amountCents,
    required this.type,
    required this.occurredAt,
  });

  final String id;
  final String title;
  final String categoryName;
  final String accountName;
  final String iconName;
  final int? colorValue;
  final String currencyCode;
  final int amountCents;
  final TransactionType type;
  final DateTime occurredAt;
}
