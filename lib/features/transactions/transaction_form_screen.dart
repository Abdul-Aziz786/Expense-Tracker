import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/data/models/transaction_draft.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_form_body.dart';

class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.transactionId});

  final String? transactionId;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String? _categoryId;
  String? _accountId;
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  String? _attachmentPath;
  bool _recurring = false;
  Recurrence _frequency = Recurrence.monthly;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final categories = context.read<CategoriesViewModel>();
    final draft = await context.read<TransactionsViewModel>().loadDraft(
      widget.transactionId,
      expenseCategories: categories.expenseCategories,
      incomeCategories: categories.incomeCategories,
      accounts: context.read<AccountsViewModel>().accounts,
    );
    if (!mounted) return;
    _amount.text = draft.amountText;
    _note.text = draft.note;
    _type = draft.type;
    _categoryId = draft.categoryId;
    _accountId = draft.accountId;
    _date = draft.date;
    _time = TimeOfDay(hour: draft.hour, minute: draft.minute);
    _attachmentPath = draft.attachmentPath;
    _recurring = draft.isRecurring;
    _frequency = draft.frequency;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final path = await context
        .read<TransactionsViewModel>()
        .pickAttachmentPath();
    if (path != null && mounted) setState(() => _attachmentPath = path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      await context.read<TransactionsViewModel>().saveDraft(
        TransactionDraft(
          amountText: _amount.text,
          note: _note.text,
          type: _type,
          categoryId: _categoryId,
          accountId: _accountId,
          date: _date,
          hour: _time.hour,
          minute: _time.minute,
          attachmentPath: _attachmentPath,
          isRecurring: _recurring,
          frequency: _frequency,
        ),
        id: widget.transactionId,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save transaction: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoriesViewModel>();
    final accounts = context.watch<AccountsViewModel>();
    final baseCurrency = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );
    final transactions = context.read<TransactionsViewModel>();
    return TransactionFormBody(
      formKey: _formKey,
      title: widget.transactionId == null
          ? 'Add Transaction'
          : 'Edit Transaction',
      loading: _loading,
      amountController: _amount,
      noteController: _note,
      type: _type,
      onTypeChanged: (type) => setState(() {
        _type = type;
        final list = type == TransactionType.expense
            ? categories.expenseCategories
            : categories.incomeCategories;
        _categoryId = list.isNotEmpty ? list.first.id : null;
      }),
      categories: _type == TransactionType.expense
          ? categories.expenseCategories
          : categories.incomeCategories,
      categoryId: _categoryId,
      onCategoryChanged: (value) => setState(() => _categoryId = value),
      accounts: accounts.accounts,
      accountId: _accountId,
      onAccountChanged: (value) => setState(() => _accountId = value),
      currencyCode: accounts.accountCurrency(_accountId ?? '', baseCurrency),
      validateAmount: (value) => transactions.validateAmountText(value ?? ''),
      date: _date,
      time: _time,
      onDatePicked: (picked) => setState(() => _date = picked),
      onTimePicked: (picked) => setState(() => _time = picked),
      attachmentName: _attachmentPath?.split('/').last,
      onPickAttachment: _pickAttachment,
      onClearAttachment: () => setState(() => _attachmentPath = null),
      isRecurring: _recurring,
      onRecurringChanged: (value) => setState(() => _recurring = value),
      showFrequency: _recurring && widget.transactionId == null,
      frequency: _frequency,
      onFrequencyChanged: (value) =>
          setState(() => _frequency = value ?? Recurrence.monthly),
      isSaving: _saving,
      saveLabel: widget.transactionId == null
          ? 'Add Transaction'
          : 'Save Changes',
      onSave: _save,
    );
  }
}
