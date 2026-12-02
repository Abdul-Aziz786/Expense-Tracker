import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import 'package:expense_manager/data/models/transaction_history_item.dart';
import 'package:expense_manager/features/transactions/widgets/history_loader.dart';
import 'package:expense_manager/features/transactions/widgets/history_tile.dart';

/// Renders a paging snapshot and forwards load/delete intents. Page fetching,
/// generation guards and row projection stay in state; no build method reaches
/// persistence or performs domain work.
class HistoryListView extends StatelessWidget {
  const HistoryListView({
    super.key,
    required this.state,
    required this.onFetchNextPage,
    required this.onEdit,
    required this.onDelete,
    required this.onUndoDelete,
  });

  final PagingState<int, TransactionHistoryItem> state;
  final VoidCallback onFetchNextPage;
  final void Function(TransactionHistoryItem item) onEdit;
  final void Function(TransactionHistoryItem item) onDelete;
  final void Function(TransactionHistoryItem item) onUndoDelete;

  @override
  Widget build(BuildContext context) {
    return PagedListView<int, TransactionHistoryItem>(
      state: state,
      fetchNextPage: onFetchNextPage,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      builderDelegate: PagedChildBuilderDelegate<TransactionHistoryItem>(
        itemBuilder: (context, item, index) => HistoryTile(
          item: item,
          onEdit: () => onEdit(item),
          onDelete: () => onDelete(item),
          onUndoDelete: () => onUndoDelete(item),
        ),
        firstPageProgressIndicatorBuilder: (_) =>
            const HistoryLoader(label: 'Loading…'),
        newPageProgressIndicatorBuilder: (_) =>
            const HistoryLoader(label: 'Loading More…'),
        noItemsFoundIndicatorBuilder: (_) => const SizedBox.shrink(),
        noMoreItemsIndicatorBuilder: (_) => const SizedBox.shrink(),
        newPageErrorIndicatorBuilder: (context, error) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(child: Text('Could not load more: $error')),
              TextButton(
                onPressed: onFetchNextPage,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
