import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

class CategoryBudgets extends Table with SyncColumns {
  TextColumn get monthKey => text()();
  TextColumn get categoryId => text()();
  IntColumn get amountCents => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
