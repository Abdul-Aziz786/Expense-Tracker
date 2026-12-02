import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/features/transactions/widgets/filter_account_field.dart';
import 'package:expense_manager/features/transactions/widgets/filter_actions.dart';
import 'package:expense_manager/features/transactions/widgets/filter_amount_fields.dart';
import 'package:expense_manager/features/transactions/widgets/filter_category_field.dart';
import 'package:expense_manager/features/transactions/widgets/filter_date_button.dart';
import 'package:expense_manager/features/transactions/widgets/filter_sort_field.dart';
import 'package:expense_manager/features/transactions/widgets/filter_type_chips.dart';

class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final TransactionFilter initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late TransactionType? _type = widget.initial.type;
  late String? _categoryId = widget.initial.categoryId;
  late String? _accountId = widget.initial.accountId;
  DateTimeRange? _range;
  late TransactionSort _sort = widget.initial.sort;
  late final TextEditingController _min;
  late final TextEditingController _max;

  @override
  void initState() {
    super.initState();
    final transactions = context.read<TransactionsViewModel>();
    if (widget.initial.from != null && widget.initial.to != null) {
      _range = DateTimeRange(
        start: widget.initial.from!,
        end: widget.initial.to!,
      );
    }
    _min = TextEditingController(
      text: transactions.optionalAmountText(widget.initial.minAmountCents),
    );
    _max = TextEditingController(
      text: transactions.optionalAmountText(widget.initial.maxAmountCents),
    );
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  void _apply() {
    Navigator.of(context).pop(
      context.read<TransactionsViewModel>().filterFromInputs(
        type: _type,
        categoryId: _categoryId,
        accountId: _accountId,
        from: _range?.start,
        to: _range?.end,
        minText: _min.text,
        maxText: _max.text,
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryState = context.watch<CategoriesViewModel>();
    final accounts = context.watch<AccountsViewModel>().accounts;
    final List<Category> categories = [
      ...categoryState.expenseCategories,
      ...categoryState.incomeCategories,
    ];
    final rangeLabel = _range == null
        ? 'Choose Date Range'
        : '${_range!.start.day}/${_range!.start.month} – '
              '${_range!.end.day}/${_range!.end.month}';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filters', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            FilterTypeChips(
              selected: _type,
              onChanged: (value) => setState(() => _type = value),
            ),
            const SizedBox(height: 16),
            FilterCategoryField(
              categories: categories,
              value: _categoryId,
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: 12),
            FilterAccountField(
              accounts: accounts,
              value: _accountId,
              onChanged: (value) => setState(() => _accountId = value),
            ),
            const SizedBox(height: 12),
            FilterDateButton(label: rangeLabel, onPressed: _pickRange),
            const SizedBox(height: 12),
            FilterSortField(
              value: _sort,
              onChanged: (value) => setState(() => _sort = value),
            ),
            const SizedBox(height: 12),
            FilterAmountFields(minController: _min, maxController: _max),
            const SizedBox(height: 24),
            FilterActions(
              onClear: () =>
                  Navigator.of(context).pop(const TransactionFilter()),
              onApply: _apply,
            ),
          ],
        ),
      ),
    );
  }
}
