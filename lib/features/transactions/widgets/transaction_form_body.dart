import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_amount_field.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_attachment_field.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_account_field.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_category_field.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_date_time_fields.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_note_field.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_recurring_fields.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_save_button.dart';
import 'package:expense_manager/features/transactions/widgets/transaction_type_selector.dart';

/// Pure form scaffold; loading, validation and persistence remain in the screen.
class TransactionFormBody extends StatelessWidget {
  const TransactionFormBody({
    super.key,
    required this.formKey,
    required this.title,
    required this.loading,
    required this.amountController,
    required this.noteController,
    required this.type,
    required this.onTypeChanged,
    required this.categories,
    required this.categoryId,
    required this.onCategoryChanged,
    required this.accounts,
    required this.accountId,
    required this.onAccountChanged,
    required this.currencyCode,
    required this.validateAmount,
    required this.date,
    required this.time,
    required this.onDatePicked,
    required this.onTimePicked,
    required this.attachmentName,
    required this.onPickAttachment,
    required this.onClearAttachment,
    required this.isRecurring,
    required this.onRecurringChanged,
    required this.showFrequency,
    required this.frequency,
    required this.onFrequencyChanged,
    required this.isSaving,
    required this.saveLabel,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final String title;
  final bool loading;
  final TextEditingController amountController;
  final TextEditingController noteController;
  final TransactionType type;
  final ValueChanged<TransactionType> onTypeChanged;
  final List<Category> categories;
  final String? categoryId;
  final ValueChanged<String?> onCategoryChanged;
  final List<Account> accounts;
  final String? accountId;
  final ValueChanged<String?> onAccountChanged;
  final String currencyCode;
  final FormFieldValidator<String> validateAmount;
  final DateTime date;
  final TimeOfDay time;
  final ValueChanged<DateTime> onDatePicked;
  final ValueChanged<TimeOfDay> onTimePicked;
  final String? attachmentName;
  final VoidCallback onPickAttachment;
  final VoidCallback onClearAttachment;
  final bool isRecurring;
  final ValueChanged<bool> onRecurringChanged;
  final bool showFrequency;
  final Recurrence frequency;
  final ValueChanged<Recurrence?> onFrequencyChanged;
  final bool isSaving;
  final String saveLabel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TransactionTypeSelector(
                        value: type,
                        onChanged: onTypeChanged,
                      ),
                      const SizedBox(height: 20),
                      TransactionAmountField(
                        controller: amountController,
                        currencyCode: currencyCode,
                        validator: validateAmount,
                      ),
                      const SizedBox(height: 16),
                      TransactionCategoryField(
                        categories: categories,
                        value: categoryId,
                        onChanged: onCategoryChanged,
                      ),
                      const SizedBox(height: 16),
                      TransactionAccountField(
                        accounts: accounts,
                        value: accountId,
                        onChanged: onAccountChanged,
                      ),
                      const SizedBox(height: 16),
                      TransactionNoteField(controller: noteController),
                      const SizedBox(height: 16),
                      TransactionDateTimeFields(
                        date: date,
                        time: time,
                        onDatePicked: onDatePicked,
                        onTimePicked: onTimePicked,
                      ),
                      const SizedBox(height: 16),
                      TransactionAttachmentField(
                        attachmentName: attachmentName,
                        onPick: onPickAttachment,
                        onClear: onClearAttachment,
                      ),
                      TransactionRecurringSwitch(
                        value: isRecurring,
                        onChanged: onRecurringChanged,
                      ),
                      if (showFrequency)
                        TransactionFrequencyField(
                          value: frequency,
                          onChanged: onFrequencyChanged,
                        ),
                      const SizedBox(height: 28),
                      TransactionSaveButton(
                        isSaving: isSaving,
                        label: saveLabel,
                        onPressed: onSave,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
