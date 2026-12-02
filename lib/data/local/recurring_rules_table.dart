import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

class RecurringRules extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('expense'))();
  IntColumn get amountCents => integer()();
  TextColumn get categoryId => text()();
  TextColumn get accountId => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get frequency => text().withDefault(const Constant('monthly'))();
  DateTimeColumn get nextRunDate => dateTime()();
  DateTimeColumn get lastCreatedAt => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
