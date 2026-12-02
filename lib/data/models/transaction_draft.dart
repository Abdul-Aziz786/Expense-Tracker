import 'package:expense_manager/core/constants/enums.dart';

/// UI-neutral form intent. The widget collects raw text/selections and the
/// provider turns the draft into repository writes.
class TransactionDraft {
  const TransactionDraft({
    required this.amountText,
    required this.note,
    required this.type,
    required this.categoryId,
    required this.accountId,
    required this.date,
    required this.hour,
    required this.minute,
    required this.attachmentPath,
    required this.isRecurring,
    required this.frequency,
    this.recurringRuleId,
  });

  final String amountText;
  final String note;
  final TransactionType type;
  final String? categoryId;
  final String? accountId;
  final DateTime date;
  final int hour;
  final int minute;
  final String? attachmentPath;
  final bool isRecurring;
  final Recurrence frequency;
  final String? recurringRuleId;

  TransactionDraft copyWith({
    String? amountText,
    String? note,
    TransactionType? type,
    String? categoryId,
    String? accountId,
    DateTime? date,
    int? hour,
    int? minute,
    String? attachmentPath,
    bool? isRecurring,
    Recurrence? frequency,
    String? recurringRuleId,
  }) => TransactionDraft(
    amountText: amountText ?? this.amountText,
    note: note ?? this.note,
    type: type ?? this.type,
    categoryId: categoryId ?? this.categoryId,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    attachmentPath: attachmentPath ?? this.attachmentPath,
    isRecurring: isRecurring ?? this.isRecurring,
    frequency: frequency ?? this.frequency,
    recurringRuleId: recurringRuleId ?? this.recurringRuleId,
  );
}
