import 'package:flutter/widgets.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/data/models/transaction_history_item.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/providers/history_item_projector.dart';

/// Owns bounded history paging state and its async fetch orchestration.
///
/// Presentation state talks to the domain loader contract; it never reaches
/// repositories, DAOs or persistence rows. Widgets only render [state] and
/// forward load/delete intents.
class HistoryPagingController extends ChangeNotifier {
  HistoryPagingController(
    this.loader,
    this.projector,
    TransactionFilter filter,
    int revision,
  ) : _queryKey = queryKey(filter, revision),
      _filterKey = queryKey(filter, 0);

  final TransactionsViewModel loader;
  final HistoryItemProjector projector;

  PagingState<int, TransactionHistoryItem> _state =
      const PagingState<int, TransactionHistoryItem>.initial();
  PagingState<int, TransactionHistoryItem> get state => _state;

  /// Rows removed by a swipe stay hidden until the database write completes.
  final _dismissedIds = <String>{};

  /// Raw rows already requested. Kept separately from visible pages so a
  /// deleted row does not shift the next page offset.
  int _loadedCount = 0;

  /// Invalidates page requests belonging to a previous query.
  int _generation = 0;

  int _queryKey;

  /// The query without its data revision: unchanged means only data changed.
  int _filterKey;
  bool _disposed = false;

  static int queryKey(TransactionFilter filter, int revision) => Object.hash(
    filter.type,
    filter.categoryId,
    filter.accountId,
    filter.from,
    filter.to,
    filter.minAmountCents,
    filter.maxAmountCents,
    filter.search,
    filter.limit,
    revision,
  );

  void updateQuery(TransactionFilter nextFilter, int nextRevision) {
    if (_disposed) return;
    final key = queryKey(nextFilter, nextRevision);
    if (key == _queryKey) return;
    final filterKey = queryKey(nextFilter, 0);
    final sameFilter = filterKey == _filterKey;
    _queryKey = key;
    _filterKey = filterKey;
    // Same query, new data: refresh in place. Emptying the list would dispose
    // every tile, losing a swipe or an open delete confirmation mid-gesture.
    if (sameFilter && _state.pages.isNotEmpty) {
      _refreshInPlace();
    } else {
      reset();
    }
  }

  /// Reloads the rows already shown and swaps them in at once, so rows that
  /// still exist keep their tiles. Swiped rows stay hidden until deleted.
  Future<void> _refreshInPlace() async {
    final generation = ++_generation;
    final target = _loadedCount < historyPageSize
        ? historyPageSize
        : _loadedCount;
    final pages = <List<TransactionHistoryItem>>[];
    final keys = <int>[];
    var offset = 0;
    var hasMore = true;
    try {
      while (hasMore && offset < target) {
        final page = await loader.fetchHistoryPage(
          offset: offset,
          limit: historyPageSize,
        );
        if (_disposed || generation != _generation) return;
        pages.add([
          for (final tx in page.items)
            if (!_dismissedIds.contains(tx.id)) projector(tx),
        ]);
        keys.add(offset);
        offset += page.items.length;
        hasMore = page.hasMore;
        if (page.items.isEmpty) break;
      }
    } catch (_) {
      // Keep the rows on screen; the next refresh or scroll retries.
      return;
    }
    _loadedCount = offset;
    _state = PagingState<int, TransactionHistoryItem>(
      pages: pages,
      keys: keys,
      hasNextPage: hasMore,
    );
    notifyListeners();
  }

  void reset({bool clearDismissed = true}) {
    if (_disposed) return;
    _generation++;
    if (clearDismissed) _dismissedIds.clear();
    _loadedCount = 0;
    // PagedListView normally requests page one, but a reset during an in-flight
    // request can leave it waiting on a future this generation discards. Kick a
    // bounded fetch after the rebuild so the list cannot stay on the first-page
    // spinner; the isLoading guard prevents a duplicate request.
    _state = const PagingState<int, TransactionHistoryItem>.initial();
    notifyListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed ||
          _state.isLoading ||
          !_state.hasNextPage ||
          _state.pages.isNotEmpty) {
        return;
      }
      fetchNextPage();
    });
  }

  Future<void> fetchNextPage() async {
    if (_disposed || _state.isLoading || !_state.hasNextPage) return;
    final generation = _generation;
    final offset = _loadedCount;
    _state = PagingState<int, TransactionHistoryItem>(
      pages: _state.pages,
      keys: _state.keys,
      hasNextPage: _state.hasNextPage,
      isLoading: true,
    );
    notifyListeners();

    try {
      final page = await loader.fetchHistoryPage(
        offset: offset,
        limit: historyPageSize,
      );
      if (_disposed || generation != _generation) return;
      final visible = page.items
          .where((tx) => !_dismissedIds.contains(tx.id))
          .map((tx) => projector(tx))
          .toList();
      final pages = [..._state.pages, visible];
      final keys = [..._state.keys, offset];
      _loadedCount += page.items.length;
      _state = PagingState<int, TransactionHistoryItem>(
        pages: pages,
        keys: keys,
        hasNextPage: page.hasMore,
      );
      notifyListeners();
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _state = PagingState<int, TransactionHistoryItem>(
        pages: _state.pages,
        keys: _state.keys,
        hasNextPage: _state.hasNextPage,
        error: error,
      );
      notifyListeners();
    }
  }

  /// Hides a swiped row at once, without reloading: the other tiles keep their
  /// state and `_loadedCount` still counts the row, so later offsets hold.
  void dismiss(String id) {
    if (_disposed) return;
    _dismissedIds.add(id);
    _state = PagingState<int, TransactionHistoryItem>(
      pages: [
        for (final page in _state.pages)
          [
            for (final item in page)
              if (item.id != id) item,
          ],
      ],
      keys: _state.keys,
      hasNextPage: _state.hasNextPage,
      isLoading: _state.isLoading,
      error: _state.error,
    );
    notifyListeners();
  }

  void restoreDismissed(String id) {
    if (_disposed) return;
    _dismissedIds.remove(id);
    reset();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
