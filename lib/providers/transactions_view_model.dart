import 'package:flutter/foundation.dart' show ChangeNotifier, VoidCallback;

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/money_input.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';

import 'package:expense_manager/core/services/attachment_picker.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/models/transaction_draft.dart';
import 'package:expense_manager/data/models/history_page.dart';
import 'package:expense_manager/data/models/transaction_models.dart';

/// State and actions for transactions, the form and history paging.
class TransactionsViewModel extends ChangeNotifier {
  TransactionsViewModel(
    this._repository,
    this._recurring,
    this._attachmentPicker, {
    this.onChanged,
    this.onFilterChanged,
  });

  final TransactionRepository _repository;
  final RecurringRepository _recurring;
  final AttachmentPicker _attachmentPicker;

  /// Deletes still running, so an Undo waits for its delete to land first.
  final Map<String, Future<void>> _pendingDeletes = {};
  Future<void> Function()? onChanged;
  VoidCallback? onFilterChanged;

  TransactionFilter _filter = const TransactionFilter();
  List<Transaction> _history = const [];
  List<Transaction> _recent = const [];
  int _historyLimit = historyPageSize;
  int _historyCount = 0;
  bool _hasMoreHistory = false;
  int _historyGeneration = 0;

  TransactionFilter get filter => _filter;
  List<Transaction> get history => _history;
  List<Transaction> get recent => _recent;
  int get historyLimit => _historyLimit;
  int get historyCount => _historyCount;
  bool get hasMoreHistory => _hasMoreHistory;
  int get historyGeneration => _historyGeneration;

  void replaceFilter(TransactionFilter value) {
    _filter = value;
    notifyListeners();
  }

  set historyCount(int value) {
    if (_historyCount == value) return;
    _historyCount = value;
    notifyListeners();
  }

  set hasMoreHistory(bool value) {
    _hasMoreHistory = value;
    notifyListeners();
  }

  set recent(List<Transaction> rows) {
    _recent = rows;
    notifyListeners();
  }

  Future<void> setFilter(TransactionFilter next) async {
    final generation = ++_historyGeneration;
    _filter = next;
    _historyLimit = next.limit;
    _history = const [];
    _hasMoreHistory = false;
    final count = await _repository.count(next);
    if (generation != _historyGeneration) return;
    _historyCount = count;
    _hasMoreHistory = count > _historyLimit;
    notifyListeners();
    onFilterChanged?.call();
  }

  Future<HistoryPage> fetchHistoryPage({
    required int offset,
    required int limit,
  }) async {
    final generation = _historyGeneration;
    final rows = await _repository.page(_filter, offset: offset, limit: limit);
    if (generation != _historyGeneration) {
      // Stale: the filter changed mid-query; the caller drops this page too.
      return HistoryPage(
        items: const [],
        offset: offset,
        hasMore: false,
        totalCount: _historyCount,
      );
    }
    final end = offset + rows.length;
    if (offset == 0 || offset != _history.length) {
      _history = rows;
    } else {
      _history = [..._history, ...rows];
    }
    _historyLimit = end;
    _hasMoreHistory = rows.length == limit && end < _historyCount;
    notifyListeners();
    return HistoryPage(
      items: rows.map(TransactionEntity.fromRow).toList(),
      offset: offset,
      hasMore: _hasMoreHistory,
      totalCount: _historyCount,
    );
  }

  TransactionFilter filterFromInputs({
    TransactionType? type,
    String? categoryId,
    String? accountId,
    DateTime? from,
    DateTime? to,
    required String minText,
    required String maxText,
    TransactionSort sort = TransactionSort.newestFirst,
  }) => AppPolicies.filterFromInputs(
    type: type,
    categoryId: categoryId,
    accountId: accountId,
    from: from,
    to: to,
    minText: minText,
    maxText: maxText,
    sort: sort,
  );

  Future<String> addTransaction(TransactionInput input) async {
    final id = await _repository.add(input);
    await _changed();
    return id;
  }

  Future<void> updateTransaction(String id, TransactionInput input) async {
    final row = await _repository.find(id);
    if (row == null) return;
    await _repository.update(row, input);
    await _changed();
  }

  Future<void> deleteTransaction(String id, {bool undo = false}) async {
    final deletion = _repository.softDelete(id).then((_) async {
      if (undo) await _repository.restore(id);
    });
    _pendingDeletes[id] = deletion;
    try {
      await deletion;
    } finally {
      _pendingDeletes.remove(id);
    }
    await _changed();
  }

  Future<void> undoDelete(String id) async {
    await _pendingDeletes[id];
    await _repository.restore(id);
    await _changed();
  }

  Future<TransactionDraft> loadDraft(
    String? id, {
    required List<Category> expenseCategories,
    required List<Category> incomeCategories,
    required List<Account> accounts,
  }) async {
    final tx = id == null ? null : await _repository.find(id);
    final type = tx == null
        ? TransactionType.expense
        : TransactionTypeX.fromWire(tx.type);
    final date = tx?.occurredAt ?? DateTime.now();
    final categoriesForType = type == TransactionType.expense
        ? expenseCategories
        : incomeCategories;
    return TransactionDraft(
      amountText: tx == null ? '' : MoneyInput.displayText(tx.amountCents),
      note: tx?.note ?? '',
      type: type,
      categoryId:
          tx?.categoryId ??
          (categoriesForType.isEmpty ? null : categoriesForType.first.id),
      // Accounts are sorted by name, so `first` alone would make any account
      // named before "Cash" the silent default. Prefer the flagged default.
      accountId:
          tx?.accountId ??
          (accounts.isEmpty
              ? null
              : accounts
                    .firstWhere(
                      (a) => a.isDefault,
                      orElse: () => accounts.first,
                    )
                    .id),
      date: date,
      hour: date.hour,
      minute: date.minute,
      attachmentPath: tx?.attachmentPath,
      isRecurring: tx?.isRecurring ?? false,
      frequency: Recurrence.monthly,
      recurringRuleId: tx?.recurringRuleId,
    );
  }

  Future<String?> pickAttachmentPath() =>
      _attachmentPicker.pickAttachmentPath();

  /// Turns a form draft into writes, creating the recurring rule if asked.
  Future<void> saveDraft(TransactionDraft draft, {String? id}) async {
    final amountCents = MoneyInput.parseCents(draft.amountText);
    if (amountCents <= 0) {
      throw const FormatException('Enter a Valid Amount');
    }
    final occurredAt = DateTime(
      draft.date.year,
      draft.date.month,
      draft.date.day,
      draft.hour,
      draft.minute,
    );
    final note = draft.note.trim();
    var ruleId = draft.recurringRuleId;
    if (draft.isRecurring && id == null && ruleId == null) {
      ruleId = await _recurring.add(
        RecurringInput(
          name: note.isEmpty ? draft.type.label : note,
          amountCents: amountCents,
          type: draft.type,
          categoryId: draft.categoryId!,
          accountId: draft.accountId!,
          frequency: draft.frequency,
          nextRunDate: RecurringRepository.advance(occurredAt, draft.frequency),
          note: note,
        ),
      );
    }
    final input = TransactionInput(
      amountCents: amountCents,
      type: draft.type,
      categoryId: draft.categoryId!,
      accountId: draft.accountId!,
      note: note,
      occurredAt: occurredAt,
      attachmentPath: draft.attachmentPath,
      isRecurring: draft.isRecurring,
      recurringRuleId: ruleId,
    );
    if (id == null) {
      await addTransaction(input);
    } else {
      await updateTransaction(id, input);
    }
  }

  String? validateAmountText(String text) =>
      AppPolicies.validateAmountText(text);

  String optionalAmountText(int? cents) =>
      AppPolicies.optionalAmountText(cents);

  Future<void> _changed() async {
    notifyListeners();
    await onChanged?.call();
  }
}
