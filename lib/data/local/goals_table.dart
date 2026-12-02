import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/sync_columns.dart';

class Goals extends Table with SyncColumns {
  TextColumn get name => text()();
  IntColumn get targetCents => integer()();
  IntColumn get savedCents => integer().withDefault(const Constant(0))();
  DateTimeColumn get targetDate => dateTime().nullable()();
  TextColumn get iconName => text().withDefault(const Constant('savings'))();

  @override
  Set<Column> get primaryKey => {id};
}
