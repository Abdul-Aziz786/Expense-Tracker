import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/data/local/sync_columns.dart';

class Accounts extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('cash'))();
  TextColumn get currencyCode =>
      text().withDefault(const Constant(defaultCurrency))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get colorValue => integer().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}
