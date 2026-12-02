import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

/// The history query filters soft-deleted rows then orders by occurred/created
/// time. Covering both in one index keeps page reads bounded with 10k+ rows.
@TableIndex(
  name: 'transactions_history_idx',
  columns: {#deletedAt, #occurredAt, #createdAt},
)
@TableIndex(name: 'transactions_account_idx', columns: {#accountId})
@TableIndex(name: 'transactions_category_idx', columns: {#categoryId})
class Transactions extends Table with SyncColumns {
  TextColumn get accountId => text()();
  TextColumn get categoryId => text()();
  TextColumn get type => text().withDefault(const Constant('expense'))();
  IntColumn get amountCents => integer()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime().clientDefault(DateTime.now)();
  TextColumn get attachmentPath => text().nullable()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  TextColumn get recurringRuleId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
