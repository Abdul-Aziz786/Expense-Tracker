import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/recurring_rules_table.dart';

part 'recurring_dao.g.dart';

@DriftAccessor(tables: [RecurringRules])
class RecurringDao extends DatabaseAccessor<AppDatabase>
    with _$RecurringDaoMixin {
  RecurringDao(super.db);

  Stream<List<RecurringRule>> watchAll() =>
      (select(recurringRules)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.asc(r.nextRunDate)]))
          .watch();

  Future<List<RecurringRule>> all() =>
      (select(recurringRules)..where((r) => r.deletedAt.isNull())).get();

  Future<RecurringRule?> findById(String id) =>
      (select(recurringRules)..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<int> upsert(RecurringRulesCompanion value) =>
      into(recurringRules).insert(value, mode: InsertMode.insertOrReplace);
}
