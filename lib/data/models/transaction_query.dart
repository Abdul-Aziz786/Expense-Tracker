import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';

enum TransactionSort {
  newestFirst,
  oldestFirst,
  amountHighToLow,
  amountLowToHigh;

  String get label => switch (this) {
    TransactionSort.newestFirst => 'Newest First',
    TransactionSort.oldestFirst => 'Oldest First',
    TransactionSort.amountHighToLow => 'Amount High To Low',
    TransactionSort.amountLowToHigh => 'Amount Low To High',
  };
}

/// A free-text search is an OR across note text, category name, account name
/// and amount. Explicit filters are ANDed with the result by the repository.
class TransactionSearch {
  const TransactionSearch({
    this.note,
    this.categoryIds,
    this.accountIds,
    this.amountCents,
  });

  final String? note;
  final Set<String>? categoryIds;
  final Set<String>? accountIds;
  final int? amountCents;

  bool get isEmpty =>
      (note == null || note!.isEmpty) &&
      (categoryIds == null || categoryIds!.isEmpty) &&
      (accountIds == null || accountIds!.isEmpty) &&
      amountCents == null;
}

/// All filters are combinable. `search` also matches category and account
/// names, resolved to ids by the repository before the database query.
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryId,
    this.accountId,
    this.from,
    this.to,
    this.minAmountCents,
    this.maxAmountCents,
    this.search,
    this.sort = TransactionSort.newestFirst,
    this.limit = historyPageSize,
  });

  final TransactionType? type;
  final String? categoryId;
  final String? accountId;
  final DateTime? from;
  final DateTime? to;
  final int? minAmountCents;
  final int? maxAmountCents;
  final String? search;
  final TransactionSort sort;
  final int limit;

  TransactionFilter copyWith({
    TransactionType? type,
    String? categoryId,
    String? accountId,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    String? search,
    TransactionSort? sort,
    int? limit,
  }) => TransactionFilter(
    type: type ?? this.type,
    categoryId: categoryId ?? this.categoryId,
    accountId: accountId ?? this.accountId,
    from: from ?? this.from,
    to: to ?? this.to,
    minAmountCents: minAmountCents ?? this.minAmountCents,
    maxAmountCents: maxAmountCents ?? this.maxAmountCents,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    limit: limit ?? this.limit,
  );

  bool get isActive =>
      type != null ||
      categoryId != null ||
      accountId != null ||
      from != null ||
      to != null ||
      minAmountCents != null ||
      maxAmountCents != null ||
      (search != null && search!.trim().isNotEmpty);
}
