import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/account_type_total.dart';
import 'package:expense_manager/data/local/category_account_total.dart';
import 'package:expense_manager/data/local/app_database.dart';

import 'package:expense_manager/data/models/transaction_models.dart'
    show TransactionFilter, TransactionInput, TransactionSearch;

import 'package:expense_manager/sync/sync_queue.dart';

class TransactionRepository {
  TransactionRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  /// Free-text search is an OR over note, category name, account name and
  /// amount. Explicit filter fields are ANDed with that in the DAO.
  Future<TransactionSearch> _buildSearch(String? raw) async {
    final term = raw?.trim() ?? '';
    if (term.isEmpty) return const TransactionSearch();
    final lower = term.toLowerCase();
    final categoryIds = {
      for (final c in await db.categoriesDao.all())
        if (c.name.toLowerCase().contains(lower)) c.id,
    };
    final accountIds = {
      for (final a in await db.accountsDao.all())
        if (a.name.toLowerCase().contains(lower)) a.id,
    };
    int? amountCents;
    final digits = term.replaceAll(RegExp(r'[^0-9.]'), '');
    if (digits.isNotEmpty) {
      final amount = num.tryParse(digits);
      if (amount != null) amountCents = (amount * 100).round();
    }
    return TransactionSearch(
      note: term,
      categoryIds: categoryIds,
      accountIds: accountIds,
      amountCents: amountCents,
    );
  }

  Stream<List<Transaction>> watch(TransactionFilter filter) async* {
    final search = await _buildSearch(filter.search);
    yield* db.transactionsDao.watchPage(
      limit: filter.limit,
      type: filter.type,
      categoryIds: filter.categoryId != null ? {filter.categoryId!} : null,
      accountIds: filter.accountId != null ? {filter.accountId!} : null,
      from: filter.from,
      to: filter.to,
      minAmountCents: filter.minAmountCents,
      maxAmountCents: filter.maxAmountCents,
      sort: filter.sort,
      search: search,
    );
  }

  /// Bounded, one-shot page used by the history list's own paging state.
  Future<List<Transaction>> page(
    TransactionFilter filter, {
    required int offset,
    required int limit,
  }) async {
    final search = await _buildSearch(filter.search);
    return db.transactionsDao.page(
      limit: limit,
      offset: offset,
      type: filter.type,
      categoryIds: filter.categoryId != null ? {filter.categoryId!} : null,
      accountIds: filter.accountId != null ? {filter.accountId!} : null,
      from: filter.from,
      to: filter.to,
      minAmountCents: filter.minAmountCents,
      maxAmountCents: filter.maxAmountCents,
      sort: filter.sort,
      search: search,
    );
  }

  /// Unpaged result for exports: the UI history limit must never truncate a
  /// filtered CSV (spec §14).
  Future<List<Transaction>> allMatching(TransactionFilter filter) async {
    final search = await _buildSearch(filter.search);
    return db.transactionsDao.allMatching(
      type: filter.type,
      categoryIds: filter.categoryId != null ? {filter.categoryId!} : null,
      accountIds: filter.accountId != null ? {filter.accountId!} : null,
      from: filter.from,
      to: filter.to,
      minAmountCents: filter.minAmountCents,
      maxAmountCents: filter.maxAmountCents,
      search: search,
    );
  }

  Future<int> count(TransactionFilter filter) async {
    final search = await _buildSearch(filter.search);
    return db.transactionsDao.count(
      type: filter.type,
      categoryIds: filter.categoryId != null ? {filter.categoryId!} : null,
      accountIds: filter.accountId != null ? {filter.accountId!} : null,
      from: filter.from,
      to: filter.to,
      minAmountCents: filter.minAmountCents,
      maxAmountCents: filter.maxAmountCents,
      search: search,
    );
  }

  Stream<int> watchCount(TransactionFilter filter) async* {
    final search = await _buildSearch(filter.search);
    yield* db.transactionsDao.watchCount(
      type: filter.type,
      categoryIds: filter.categoryId != null ? {filter.categoryId!} : null,
      accountIds: filter.accountId != null ? {filter.accountId!} : null,
      from: filter.from,
      to: filter.to,
      minAmountCents: filter.minAmountCents,
      maxAmountCents: filter.maxAmountCents,
      search: search,
    );
  }

  Future<Map<TransactionType, int>> totals({
    DateTime? from,
    DateTime? to,
    String? accountId,
  }) => db.transactionsDao.totals(from: from, to: to, accountId: accountId);

  Future<Map<String, int>> totalsByCategory({
    required DateTime from,
    required DateTime to,
    TransactionType type = TransactionType.expense,
  }) => db.transactionsDao.totalsByCategory(from: from, to: to, type: type);

  Future<List<AccountTypeTotal>> totalsByAccount({
    DateTime? from,
    DateTime? to,
  }) => db.transactionsDao.totalsByAccount(from: from, to: to);

  Future<List<CategoryAccountTotal>> totalsByCategoryAndAccount({
    required DateTime from,
    required DateTime to,
    TransactionType type = TransactionType.expense,
  }) => db.transactionsDao.totalsByCategoryAndAccount(
    from: from,
    to: to,
    type: type,
  );

  Future<List<Transaction>> allActive() => db.transactionsDao.allActive();

  Future<List<Transaction>> pending() => db.transactionsDao.pending();

  Future<Transaction?> find(String id) => db.transactionsDao.findById(id);

  /// [id] lets callers that must stay idempotent (recurring generation)
  /// supply a deterministic id; everything else gets a random one.
  Future<String> add(TransactionInput input, {String? id}) async {
    final now = DateTime.now();
    id ??= AppUtils.newId();
    final userId = await sync.userId();
    final fields = input.toMap();
    await db.transactionsDao.upsert(
      TransactionsCompanion(
        id: Value(id),
        userId: Value(userId),
        accountId: Value(input.accountId),
        categoryId: Value(input.categoryId),
        type: Value(input.type.name),
        amountCents: Value(input.amountCents),
        note: Value(input.note),
        occurredAt: Value(input.occurredAt),
        attachmentPath: Value(input.attachmentPath),
        isRecurring: Value(input.isRecurring),
        recurringRuleId: Value(input.recurringRuleId),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(SyncStatus.pendingCreate.name),
        baseSnapshot: const Value('{}'),
        fieldRevisions: Value(sync.revisionsForCreate(fields, now)),
        baseUpdatedAt: const Value(null),
      ),
    );
    await sync.enqueue('transactions', id, 'create');
    return id;
  }

  Future<void> update(Transaction tx, TransactionInput input) async {
    final now = DateTime.now();
    final next = input.toMap();
    final changed = ConflictResolver.changedFields(
      sync.baseOf(tx.baseSnapshot),
      next,
    );
    var revisions = tx.fieldRevisions;
    if (changed.isEmpty) changed.addAll(next.keys);
    revisions = sync.touchRevisions(revisions, changed, now);
    final status = tx.syncStatus == SyncStatus.pendingCreate.name
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;

    await db.transactionsDao.updateRow(
      tx.id,
      TransactionsCompanion(
        accountId: Value(input.accountId),
        categoryId: Value(input.categoryId),
        type: Value(input.type.name),
        amountCents: Value(input.amountCents),
        note: Value(input.note),
        occurredAt: Value(input.occurredAt),
        attachmentPath: Value(input.attachmentPath),
        isRecurring: Value(input.isRecurring),
        recurringRuleId: Value(input.recurringRuleId),
        updatedAt: Value(now),
        syncStatus: Value(status.name),
        fieldRevisions: Value(revisions),
      ),
    );
    await sync.enqueue(
      'transactions',
      tx.id,
      status == SyncStatus.pendingCreate ? 'create' : 'update',
    );
  }

  /// Soft delete: the row remains for synchronization and undo.
  Future<void> softDelete(String id) async {
    final now = DateTime.now();
    final tx = await find(id);
    if (tx == null || tx.deletedAt != null) return;
    final revisions = sync.touchRevisions(tx.fieldRevisions, {
      'deletedAt',
    }, now);
    await db.transactionsDao.updateRow(
      id,
      TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: Value(SyncStatus.pendingDelete.name),
        fieldRevisions: Value(revisions),
      ),
    );
    await sync.enqueue('transactions', id, 'delete');
  }

  Future<void> restore(String id) async {
    final tx = await db.transactionsDao.findById(id);
    if (tx == null) return;
    // Bumping deletedAt provenance lets the restore beat a stale remote
    // tombstone during the next merge instead of being flipped back to deleted.
    final now = DateTime.now();
    await db.transactionsDao.updateRow(
      id,
      TransactionsCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(now),
        syncStatus: Value(
          tx.syncStatus == SyncStatus.pendingCreate.name
              ? SyncStatus.pendingCreate.name
              : SyncStatus.pendingUpdate.name,
        ),
        fieldRevisions: Value(
          sync.touchRevisions(tx.fieldRevisions, {'deletedAt'}, now),
        ),
      ),
    );
    await sync.enqueue('transactions', id, 'update');
  }

  Map<String, dynamic> mapOf(Transaction tx) => {
    'amountCents': tx.amountCents,
    'type': tx.type,
    'categoryId': tx.categoryId,
    'accountId': tx.accountId,
    'note': tx.note,
    'occurredAt': tx.occurredAt.toUtc().toIso8601String(),
    'attachmentPath': tx.attachmentPath,
    'isRecurring': tx.isRecurring,
    'recurringRuleId': tx.recurringRuleId,
  };

  Future<String> exportJson() async {
    final rows = await allActive();
    return jsonEncode(rows.map(mapOf).toList());
  }
}
