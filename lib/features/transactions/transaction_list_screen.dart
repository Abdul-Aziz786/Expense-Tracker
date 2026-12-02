import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/providers/backup_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/models/export_result.dart';
import 'package:expense_manager/features/backup/export_ready_sheet.dart';
import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/transactions/filter_sheet.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_filters_bar.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_history_section.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_list_app_bar.dart';
import 'package:expense_manager/core/focus_utils.dart';

class TransactionListScreen extends StatelessWidget {
  const TransactionListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Only the fields this screen renders are selected, so page fetches (which
    // deliberately do not notify) and unrelated sync updates cannot rebuild the
    // charts hidden in the other IndexedStack tabs.
    final transactions = context.read<TransactionsViewModel>();
    final filter = context.select<TransactionsViewModel, TransactionFilter>(
      (controller) => controller.filter,
    );
    final historyCount = context.select<TransactionsViewModel, int>(
      (controller) => controller.historyCount,
    );
    final dataRevision = context.select<SnapshotViewModel, int>(
      (snapshot) => snapshot.dataRevision,
    );
    final filterCount = [
      filter.type != null,
      filter.categoryId != null,
      filter.accountId != null,
      filter.from != null,
      filter.minAmountCents != null || filter.maxAmountCents != null,
    ].where((active) => active).length;

    return Scaffold(
      appBar: TransactionListAppBar(onExport: () => _export(context)),
      body: Column(
        children: [
          TransactionFiltersBar(
            filter: filter,
            filterCount: filterCount,
            onSearchChanged: (value) =>
                transactions.setFilter(_withSearch(filter, value)),
            onOpenFilters: () async {
              final next = await showModalBottomSheet<TransactionFilter>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => FilterSheet(initial: filter),
              );
              if (next != null && context.mounted) {
                await transactions.setFilter(
                  next.copyWith(search: filter.search),
                );
              }
            },
          ),
          const SizedBox(height: 4),
          Expanded(
            // The header count is authoritative; waiting for the first page to
            // arrive before creating the list prevented it from ever loading.
            child: historyCount == 0
                ? const EmptyState(
                    icon: Icons.receipt_long,
                    title: 'Nothing Here Yet',
                    message: 'Add a transaction or adjust your filters.',
                  )
                : TransactionHistorySection(
                    loader: transactions,
                    categoryLabels: context
                        .read<CategoriesViewModel>()
                        .historyCategoryLabels,
                    accountNames: context
                        .read<AccountsViewModel>()
                        .historyAccountNames,
                    currencyCodeFor: (accountId) =>
                        context.read<AccountsViewModel>().accountCurrency(
                          accountId,
                          context.read<PreferencesViewModel>().currencyCode,
                        ),
                    filter: filter,
                    dataRevision: dataRevision,
                    onEdit: (item) => pushWithoutFocus(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TransactionFormScreen(transactionId: item.id),
                      ),
                    ),
                    onDelete: (item) => transactions.deleteTransaction(item.id),
                    onUndoDelete: (item) => transactions.undoDelete(item.id),
                  ),
          ),
        ],
      ),
    );
  }

  static TransactionFilter _withSearch(
    TransactionFilter filter,
    String? search,
  ) => TransactionFilter(
    type: filter.type,
    categoryId: filter.categoryId,
    accountId: filter.accountId,
    from: filter.from,
    to: filter.to,
    minAmountCents: filter.minAmountCents,
    maxAmountCents: filter.maxAmountCents,
    search: search,
    limit: filter.limit,
  );

  static Future<void> _export(BuildContext context) async {
    final backup = context.read<BackupViewModel>();
    await presentExportResult(
      context,
      prepare: () => backup.prepareExport(ExportKind.filteredTransactionsCsv),
      share: backup.shareExport,
    );
  }
}
