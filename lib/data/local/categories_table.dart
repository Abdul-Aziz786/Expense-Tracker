import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

class Categories extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('expense'))();
  TextColumn get iconName => text().withDefault(const Constant('category'))();
  IntColumn get colorValue => integer().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
