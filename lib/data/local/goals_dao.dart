import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/goals_table.dart';

part 'goals_dao.g.dart';

@DriftAccessor(tables: [Goals])
class GoalsDao extends DatabaseAccessor<AppDatabase> with _$GoalsDaoMixin {
  GoalsDao(super.db);

  Stream<List<Goal>> watchAll() =>
      (select(goals)
            ..where((g) => g.deletedAt.isNull())
            ..orderBy([(g) => OrderingTerm.asc(g.targetDate)]))
          .watch();

  Future<List<Goal>> all() =>
      (select(goals)..where((g) => g.deletedAt.isNull())).get();

  Future<int> upsert(GoalsCompanion value) =>
      into(goals).insert(value, mode: InsertMode.insertOrReplace);
}
