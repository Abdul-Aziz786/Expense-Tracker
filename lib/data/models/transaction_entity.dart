import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/constants/enums.dart';

part 'transaction_entity.freezed.dart';

/// Pure read model for a transaction. Persistence and sync columns stay in data.
@freezed
abstract class TransactionEntity with _$TransactionEntity {
  const factory TransactionEntity({
    required String id,
    required String accountId,
    required String categoryId,
    required TransactionType type,
    required int amountCents,
    required String note,
    required DateTime occurredAt,
    String? attachmentPath,
    @Default(false) bool isRecurring,
    String? recurringRuleId,
  }) = _TransactionEntity;

  factory TransactionEntity.fromRow(Transaction row) => TransactionEntity(
    id: row.id,
    accountId: row.accountId,
    categoryId: row.categoryId,
    type: TransactionTypeX.fromWire(row.type),
    amountCents: row.amountCents,
    note: row.note,
    occurredAt: row.occurredAt,
    attachmentPath: row.attachmentPath,
    isRecurring: row.isRecurring,
    recurringRuleId: row.recurringRuleId,
  );
}
