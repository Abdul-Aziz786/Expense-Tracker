import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:expense_manager/core/constants/enums.dart';

part 'recurring_input.freezed.dart';

/// Immutable command payload for creating a recurring rule.
@freezed
abstract class RecurringInput with _$RecurringInput {
  const factory RecurringInput({
    required String name,
    required int amountCents,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    required Recurrence frequency,
    required DateTime nextRunDate,
    @Default('') String note,
  }) = _RecurringInput;
}
