import 'package:drift/drift.dart';

import 'package:expense_manager/core/utils.dart';

/// Durable outbox. A record can be pending in `syncStatus` and also have a
/// queue entry so retries and failures are observable and restart-safe.
class SyncQueue extends Table {
  TextColumn get id => text().clientDefault(AppUtils.newId)();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
