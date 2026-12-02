import 'package:flutter/material.dart';

import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_search_field.dart';

/// Renders the search field and filter chip, forwarding both user intents.
class TransactionFiltersBar extends StatelessWidget {
  const TransactionFiltersBar({
    super.key,
    required this.filter,
    required this.filterCount,
    required this.onSearchChanged,
    required this.onOpenFilters,
  });

  final TransactionFilter filter;
  final int filterCount;
  final ValueChanged<String?> onSearchChanged;
  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: TransactionSearchField(
              value: filter.search,
              onChanged: onSearchChanged,
            ),
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.tune, size: 16),
            label: Text(
              filterCount == 0 ? 'Filters' : 'Filters ($filterCount)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            selected: filterCount > 0,
            showCheckmark: false,
            onSelected: (_) => onOpenFilters(),
          ),
        ],
      ),
    );
  }
}
