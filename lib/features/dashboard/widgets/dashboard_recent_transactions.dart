import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/common/widgets/transaction_tile.dart';
import 'package:expense_manager/features/transactions/transaction_form_screen.dart';
import 'package:expense_manager/core/focus_utils.dart';

class DashboardRecentTransactions extends StatelessWidget {
  const DashboardRecentTransactions({
    super.key,
    required this.recentRows,
    required this.categoryById,
    required this.accountById,
    required this.currency,
    required this.onSeeAll,
  });

  final List<Transaction> recentRows;
  final Map<String, Category> categoryById;
  final Map<String, String> accountById;
  final String currency;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recent Transactions',
          action: TextButton(onPressed: onSeeAll, child: const Text('See All')),
        ),
        if (recentRows.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long,
            title: 'No Transactions Yet',
            message: 'Add your first income or expense to see it here.',
          )
        else
          Card(
            child: Column(
              children: [
                for (final tx in recentRows)
                  TransactionTile(
                    title: tx.note.isEmpty
                        ? categoryById[tx.categoryId]?.name ?? 'Transaction'
                        : tx.note,
                    type: TransactionTypeX.fromWire(tx.type),
                    amountCents: tx.amountCents,
                    occurredAt: tx.occurredAt,
                    categoryName: categoryById[tx.categoryId]?.name ?? 'Other',
                    accountName: accountById[tx.accountId] ?? 'Account',
                    iconName:
                        categoryById[tx.categoryId]?.iconName ?? 'category',
                    colorValue: categoryById[tx.categoryId]?.colorValue,
                    currencyCode: currency,
                    onTap: () => pushWithoutFocus(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TransactionFormScreen(transactionId: tx.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
