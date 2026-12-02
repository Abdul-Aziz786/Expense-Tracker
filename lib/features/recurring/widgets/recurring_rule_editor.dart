import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/recurring_view_model.dart';
import 'package:expense_manager/features/recurring/widgets/recurring_rule_form_fields.dart';

Future<void> showRecurringRuleEditor(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => const _RecurringRuleEditorSheet(),
  );
}

class _RecurringRuleEditorSheet extends StatefulWidget {
  const _RecurringRuleEditorSheet();

  @override
  State<_RecurringRuleEditorSheet> createState() =>
      _RecurringRuleEditorSheetState();
}

class _RecurringRuleEditorSheetState extends State<_RecurringRuleEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TransactionType _type;
  late Recurrence _frequency;
  String? _categoryId;
  String? _accountId;
  late DateTime _nextRunDate;
  String? _error;

  RecurringViewModel get _recurring => context.read<RecurringViewModel>();

  List<Category> _categoriesOf(TransactionType type) {
    final categories = context.read<CategoriesViewModel>();
    return type == TransactionType.expense
        ? categories.expenseCategories
        : categories.incomeCategories;
  }

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _amount = TextEditingController();
    _note = TextEditingController();
    _type = TransactionType.expense;
    _frequency = Recurrence.monthly;
    final expense = _categoriesOf(_type);
    _categoryId = expense.isNotEmpty ? expense.first.id : null;
    _accountId = context.read<AccountsViewModel>().defaultAccountId;
    _nextRunDate = _recurring.defaultNextRunDate();
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextRunDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _nextRunDate = picked);
  }

  void _onTypeChanged(Set<TransactionType> value) {
    setState(() {
      _type = value.first;
      final list = _categoriesOf(_type);
      _categoryId = list.isNotEmpty ? list.first.id : null;
    });
  }

  Future<void> _submit() async {
    final valid = _recurring.isRecurringInputValid(
      name: _name.text,
      amountText: _amount.text,
      categoryId: _categoryId,
      accountId: _accountId,
    );
    if (!valid) {
      setState(() => _error = 'Fill in a name, amount, category and account');
      return;
    }
    setState(() => _error = null);
    await _recurring.saveRecurringFromText(
      name: _name.text,
      amountText: _amount.text,
      type: _type,
      categoryId: _categoryId!,
      accountId: _accountId!,
      frequency: _frequency,
      nextRunDate: _nextRunDate,
      note: _note.text,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AccountsViewModel>().accounts;
    final currencyCode = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );
    context.watch<CategoriesViewModel>();
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: RecurringRuleFormFields(
          categories: _categoriesOf(_type),
          accounts: accounts,
          currencyCode: currencyCode,
          nameController: _name,
          amountController: _amount,
          noteController: _note,
          type: _type,
          frequency: _frequency,
          categoryId: _categoryId,
          accountId: _accountId,
          nextRunDate: _nextRunDate,
          onTypeChanged: _onTypeChanged,
          onCategoryChanged: (value) => setState(() => _categoryId = value),
          onAccountChanged: (value) => setState(() => _accountId = value),
          onFrequencyChanged: (value) =>
              setState(() => _frequency = value ?? Recurrence.monthly),
          onPickDate: _pickDate,
          onSubmit: _submit,
          errorText: _error,
        ),
      ),
    );
  }
}
