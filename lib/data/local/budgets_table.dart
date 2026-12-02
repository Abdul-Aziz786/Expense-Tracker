import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

class Budgets extends Table with SyncColumns {
  TextColumn get monthKey => text()();
  IntColumn get amountCents => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
