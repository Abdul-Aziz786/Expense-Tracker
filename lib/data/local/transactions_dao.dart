import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/local/transactions_table.dart';
import 'package:expense_manager/data/local/account_type_total.dart';
import 'package:expense_manager/data/local/category_account_total.dart';

part 'transactions_dao.g.dart';

/// A date picked from a calendar is midnight; treat it as the whole day so
/// transactions later that day are not silently excluded.
DateTime? _endOfDay(DateTime? value) {
  if (value == null) return null;
  final midnight =
      value.hour == 0 &&
      value.minute == 0 &&
      value.second == 0 &&
      value.millisecond == 0 &&
      value.microsecond == 0;
  return midnight
      ? DateTime(value.year, value.month, value.day, 23, 59, 59, 999, 999)
      : value;
}

Expression<bool> _searchExpression(TransactionSearch search, Transactions t) {
  Expression<bool>? condition;
  void add(Expression<bool> clause) =>
      condition = condition == null ? clause : condition! | clause;

  final note = search.note?.trim();
  if (note != null && note.isNotEmpty) add(t.note.contains(note));
  final categories = search.categoryIds;
  if (categories != null && categories.isNotEmpty) {
    add(t.categoryId.isIn(categories));
  }
  final accounts = search.accountIds;
  if (accounts != null && accounts.isNotEmpty) {
    add(t.accountId.isIn(accounts));
  }
  if (search.amountCents != null) {
    add(t.amountCents.equals(search.amountCents!));
  }
  return condition ?? const Constant(true);
}

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  SimpleSelectStatement<Transactions, Transaction> _filtered({
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSort sort = TransactionSort.newestFirst,
    TransactionSearch? search,
  }) {
    final query = select(transactions)..where((t) => t.deletedAt.isNull());
    if (search != null && !search.isEmpty) {
      query.where((t) => _searchExpression(search, t));
    }
    if (type != null) {
      query.where((t) => t.type.equals(type.name));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where((t) => t.categoryId.isIn(categoryIds));
    }
    if (accountIds != null && accountIds.isNotEmpty) {
      query.where((t) => t.accountId.isIn(accountIds));
    }
    if (from != null) {
      query.where((t) => t.occurredAt.isBiggerOrEqualValue(from));
    }
    final effectiveTo = _endOfDay(to);
    if (effectiveTo != null) {
      query.where((t) => t.occurredAt.isSmallerOrEqualValue(effectiveTo));
    }
    if (minAmountCents != null) {
      query.where((t) => t.amountCents.isBiggerOrEqualValue(minAmountCents));
    }
    if (maxAmountCents != null) {
      query.where((t) => t.amountCents.isSmallerOrEqualValue(maxAmountCents));
    }
    final secondary = sort == TransactionSort.oldestFirst
        ? OrderingTerm.asc(transactions.createdAt)
        : OrderingTerm.desc(transactions.createdAt);
    final order = switch (sort) {
      TransactionSort.newestFirst => [
        OrderingTerm.desc(transactions.occurredAt),
        secondary,
      ],
      TransactionSort.oldestFirst => [
        OrderingTerm.asc(transactions.occurredAt),
        secondary,
      ],
      TransactionSort.amountHighToLow => [
        OrderingTerm.desc(transactions.amountCents),
        OrderingTerm.desc(transactions.occurredAt),
        secondary,
      ],
      TransactionSort.amountLowToHigh => [
        OrderingTerm.asc(transactions.amountCents),
        OrderingTerm.desc(transactions.occurredAt),
        secondary,
      ],
    };
    return query..orderBy(
      order
          .map(
            (term) =>
                (_) => term,
          )
          .toList(),
    );
  }

  Stream<List<Transaction>> watchPage({
    int limit = 50,
    int offset = 0,
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSort sort = TransactionSort.newestFirst,
    TransactionSearch? search,
  }) {
    return _pagedQuery(
      limit: limit,
      offset: offset,
      type: type,
      categoryIds: categoryIds,
      accountIds: accountIds,
      from: from,
      to: to,
      minAmountCents: minAmountCents,
      maxAmountCents: maxAmountCents,
      sort: sort,
      search: search,
    ).watch();
  }

  /// One-shot page fetch for paged UIs that own their scroll state. Unlike
  /// [watchPage], a page append does not reopen a live query over all rows.
  Future<List<Transaction>> page({
    int limit = 50,
    int offset = 0,
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSort sort = TransactionSort.newestFirst,
    TransactionSearch? search,
  }) {
    return _pagedQuery(
      limit: limit,
      offset: offset,
      type: type,
      categoryIds: categoryIds,
      accountIds: accountIds,
      from: from,
      to: to,
      minAmountCents: minAmountCents,
      maxAmountCents: maxAmountCents,
      sort: sort,
      search: search,
    ).get();
  }

  SimpleSelectStatement<Transactions, Transaction> _pagedQuery({
    required int limit,
    required int offset,
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSort sort = TransactionSort.newestFirst,
    TransactionSearch? search,
  }) {
    return _filtered(
      type: type,
      categoryIds: categoryIds,
      accountIds: accountIds,
      from: from,
      to: to,
      minAmountCents: minAmountCents,
      maxAmountCents: maxAmountCents,
      sort: sort,
      search: search,
    )..limit(limit, offset: offset);
  }

  /// Every matching row, used by exports which must not be page-limited.
  Future<List<Transaction>> allMatching({
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSearch? search,
  }) => _filtered(
    type: type,
    categoryIds: categoryIds,
    accountIds: accountIds,
    from: from,
    to: to,
    minAmountCents: minAmountCents,
    maxAmountCents: maxAmountCents,
    search: search,
  ).get();

  Future<int> count({
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSearch? search,
  }) async {
    final query = db.selectOnly(db.transactions)
      ..addColumns([db.transactions.id.count()])
      ..where(db.transactions.deletedAt.isNull());
    if (search != null && !search.isEmpty) {
      query.where(_searchExpression(search, db.transactions));
    }
    if (type != null) {
      query.where(db.transactions.type.equals(type.name));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(db.transactions.categoryId.isIn(categoryIds));
    }
    if (accountIds != null && accountIds.isNotEmpty) {
      query.where(db.transactions.accountId.isIn(accountIds));
    }
    if (from != null) {
      query.where(db.transactions.occurredAt.isBiggerOrEqualValue(from));
    }
    final effectiveTo = _endOfDay(to);
    if (effectiveTo != null) {
      query.where(
        db.transactions.occurredAt.isSmallerOrEqualValue(effectiveTo),
      );
    }
    if (minAmountCents != null) {
      query.where(
        db.transactions.amountCents.isBiggerOrEqualValue(minAmountCents),
      );
    }
    if (maxAmountCents != null) {
      query.where(
        db.transactions.amountCents.isSmallerOrEqualValue(maxAmountCents),
      );
    }
    final row = await query.getSingle();
    return row.read(db.transactions.id.count()) ?? 0;
  }

  /// Live total for the current filter. Used by the history header only; it
  /// carries no rows, so direct repository writes never reopen page queries.
  Stream<int> watchCount({
    TransactionType? type,
    Set<String>? categoryIds,
    Set<String>? accountIds,
    DateTime? from,
    DateTime? to,
    int? minAmountCents,
    int? maxAmountCents,
    TransactionSearch? search,
  }) {
    final count = db.transactions.id.count();
    final query = db.selectOnly(db.transactions)
      ..addColumns([count])
      ..where(db.transactions.deletedAt.isNull());
    if (search != null && !search.isEmpty) {
      query.where(_searchExpression(search, db.transactions));
    }
    if (type != null) {
      query.where(db.transactions.type.equals(type.name));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(db.transactions.categoryId.isIn(categoryIds));
    }
    if (accountIds != null && accountIds.isNotEmpty) {
      query.where(db.transactions.accountId.isIn(accountIds));
    }
    if (from != null) {
      query.where(db.transactions.occurredAt.isBiggerOrEqualValue(from));
    }
    final effectiveTo = _endOfDay(to);
    if (effectiveTo != null) {
      query.where(
        db.transactions.occurredAt.isSmallerOrEqualValue(effectiveTo),
      );
    }
    if (minAmountCents != null) {
      query.where(
        db.transactions.amountCents.isBiggerOrEqualValue(minAmountCents),
      );
    }
    if (maxAmountCents != null) {
      query.where(
        db.transactions.amountCents.isSmallerOrEqualValue(maxAmountCents),
      );
    }
    return query.watch().map((rows) => rows.firstOrNull?.read(count) ?? 0);
  }

  /// SQL-side aggregation keeps dashboards fast with 10k+ rows.
  Future<Map<TransactionType, int>> totals({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
  }) async {
    final t = db.transactions;
    final amount = t.amountCents.sum();
    final query = db.selectOnly(t)
      ..addColumns([amount, t.type])
      ..where(t.deletedAt.isNull())
      ..groupBy([t.type]);
    if (from != null) query.where(t.occurredAt.isBiggerOrEqualValue(from));
    if (to != null) query.where(t.occurredAt.isSmallerOrEqualValue(to));
    if (accountId != null) query.where(t.accountId.equals(accountId));
    if (categoryId != null) query.where(t.categoryId.equals(categoryId));

    final result = <TransactionType, int>{
      TransactionType.income: 0,
      TransactionType.expense: 0,
    };
    for (final row in await query.get()) {
      final raw = row.read(amount) ?? 0;
      final type = TransactionTypeX.fromWire(row.read(t.type) ?? 'expense');
      result[type] = raw.abs();
    }
    return result;
  }

  Future<Map<String, int>> totalsByCategory({
    required DateTime from,
    required DateTime to,
    TransactionType type = TransactionType.expense,
  }) async {
    final t = db.transactions;
    final amount = t.amountCents.sum();
    final query = db.selectOnly(t)
      ..addColumns([amount, t.categoryId])
      ..where(t.deletedAt.isNull())
      ..where(t.type.equals(type.name))
      ..where(t.occurredAt.isBiggerOrEqualValue(from))
      ..where(t.occurredAt.isSmallerOrEqualValue(to))
      ..groupBy([t.categoryId]);
    return {
      for (final row in await query.get())
        row.read(t.categoryId) ?? '': (row.read(amount) ?? 0).abs(),
    };
  }

  /// Totals grouped by account so the caller can convert each account's
  /// currency into the reporting currency before summing.
  Future<List<AccountTypeTotal>> totalsByAccount({
    DateTime? from,
    DateTime? to,
  }) async {
    final t = db.transactions;
    final amount = t.amountCents.sum();
    final query = db.selectOnly(t)
      ..addColumns([t.accountId, t.type, amount])
      ..where(t.deletedAt.isNull())
      ..groupBy([t.accountId, t.type]);
    if (from != null) query.where(t.occurredAt.isBiggerOrEqualValue(from));
    final effectiveTo = _endOfDay(to);
    if (effectiveTo != null) {
      query.where(t.occurredAt.isSmallerOrEqualValue(effectiveTo));
    }
    return [
      for (final row in await query.get())
        AccountTypeTotal(
          row.read(t.accountId) ?? '',
          row.read(t.type) ?? TransactionType.expense.name,
          (row.read(amount) ?? 0).abs(),
        ),
    ];
  }

  /// Category spend grouped by both category and account, for the same reason.
  Future<List<CategoryAccountTotal>> totalsByCategoryAndAccount({
    required DateTime from,
    required DateTime to,
    TransactionType type = TransactionType.expense,
  }) async {
    final t = db.transactions;
    final amount = t.amountCents.sum();
    final query = db.selectOnly(t)
      ..addColumns([t.categoryId, t.accountId, t.type, amount])
      ..where(t.deletedAt.isNull())
      ..where(t.type.equals(type.name))
      ..where(t.occurredAt.isBiggerOrEqualValue(from));
    final effectiveTo = _endOfDay(to);
    if (effectiveTo != null) {
      query.where(t.occurredAt.isSmallerOrEqualValue(effectiveTo));
    }
    query.groupBy([t.categoryId, t.accountId, t.type]);
    return [
      for (final row in await query.get())
        CategoryAccountTotal(
          row.read(t.categoryId) ?? '',
          row.read(t.accountId) ?? '',
          row.read(t.type) ?? type.name,
          (row.read(amount) ?? 0).abs(),
        ),
    ];
  }

  Future<List<Transaction>> allActive() =>
      (select(transactions)..where((t) => t.deletedAt.isNull())).get();

  Future<List<Transaction>> between(DateTime from, DateTime to) =>
      (select(transactions)
            ..where(
              (t) =>
                  t.deletedAt.isNull() &
                  t.occurredAt.isBiggerOrEqualValue(from) &
                  t.occurredAt.isSmallerOrEqualValue(to),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
          .get();

  Future<List<Transaction>> pending() =>
      (select(transactions)..where(
            (t) => t.syncStatus.isIn(
              SyncStatus.values
                  .where((s) => s.isPending)
                  .map((s) => s.name)
                  .toList(),
            ),
          ))
          .get();

  Future<Transaction?> findById(String id) =>
      (select(transactions)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> upsert(TransactionsCompanion value) =>
      into(transactions).insert(value, mode: InsertMode.insertOrReplace);

  Future<int> updateRow(String id, TransactionsCompanion value) =>
      (update(transactions)..where((t) => t.id.equals(id))).write(value);

  Future<int> markSynced(String id) => updateRow(
    id,
    TransactionsCompanion(
      syncStatus: Value(SyncStatus.synced.name),
      baseUpdatedAt: Value(DateTime.now()),
    ),
  );
}
