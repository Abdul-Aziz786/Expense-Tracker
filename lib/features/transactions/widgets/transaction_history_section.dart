import 'package:flutter/material.dart';

import 'package:expense_manager/data/models/history_category_label.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/data/models/transaction_history_item.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/providers/history_item_projector.dart';
import 'package:expense_manager/providers/history_paging_controller.dart';
import 'package:expense_manager/features/transactions/widgets/history_list_view.dart';

/// Owns paging-state lifecycle. Rendering is delegated to [HistoryListView];
/// edit/delete/undo are forwarded to the screen, while the controller's own
/// bookkeeping stays in state.
class TransactionHistorySection extends StatefulWidget {
  const TransactionHistorySection({
    super.key,
    required this.loader,
    required this.categoryLabels,
    required this.accountNames,
    required this.currencyCodeFor,
    required this.filter,
    required this.dataRevision,
    required this.onEdit,
    required this.onDelete,
    required this.onUndoDelete,
  });

  final TransactionsViewModel loader;
  final List<HistoryCategoryLabel> categoryLabels;
  final Map<String, String> accountNames;
  final String Function(String accountId) currencyCodeFor;
  final TransactionFilter filter;
  final int dataRevision;
  final void Function(TransactionHistoryItem item) onEdit;
  final void Function(TransactionHistoryItem item) onDelete;
  final void Function(TransactionHistoryItem item) onUndoDelete;

  @override
  State<TransactionHistorySection> createState() =>
      _TransactionHistorySectionState();
}

class _TransactionHistorySectionState extends State<TransactionHistorySection> {
  late final HistoryPagingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HistoryPagingController(
      widget.loader,
      HistoryItemProjector(
        categories: {
          for (final label in widget.categoryLabels) label.id: label,
        },
        accountNames: widget.accountNames,
        currencyCodeFor: widget.currencyCodeFor,
      ),
      widget.filter,
      widget.dataRevision,
    );
  }

  @override
  void didUpdateWidget(covariant TransactionHistorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateQuery(widget.filter, widget.dataRevision);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => HistoryListView(
        state: _controller.state,
        onFetchNextPage: _controller.fetchNextPage,
        onEdit: widget.onEdit,
        onDelete: (item) {
          _controller.dismiss(item.id);
          widget.onDelete(item);
        },
        onUndoDelete: (item) {
          _controller.restoreDismissed(item.id);
          widget.onUndoDelete(item);
        },
      ),
    );
  }
}
