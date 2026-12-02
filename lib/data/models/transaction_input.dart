import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:expense_manager/core/constants/enums.dart';

part 'transaction_input.freezed.dart';

/// Immutable write model for a transaction.
@freezed
abstract class TransactionInput with _$TransactionInput {
  const TransactionInput._();

  const factory TransactionInput({
    required int amountCents,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    required String note,
    required DateTime occurredAt,
    String? attachmentPath,
    @Default(false) bool isRecurring,
    String? recurringRuleId,
  }) = _TransactionInput;

  Map<String, dynamic> toMap() => {
    'amountCents': amountCents,
    'type': type.name,
    'categoryId': categoryId,
    'accountId': accountId,
    'note': note,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    'attachmentPath': attachmentPath,
    'isRecurring': isRecurring,
    'recurringRuleId': recurringRuleId,
  };
}
