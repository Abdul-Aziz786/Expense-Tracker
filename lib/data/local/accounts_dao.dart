import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/accounts_table.dart';

part 'accounts_dao.g.dart';

@DriftAccessor(tables: [Accounts])
class AccountsDao extends DatabaseAccessor<AppDatabase>
    with _$AccountsDaoMixin {
  AccountsDao(super.db);

  Stream<List<Account>> watchAll() =>
      (select(accounts)
            ..where((a) => a.deletedAt.isNull())
            ..orderBy([(a) => OrderingTerm.asc(a.name)]))
          .watch();

  Future<List<Account>> all() =>
      (select(accounts)..where((a) => a.deletedAt.isNull())).get();

  /// Includes soft-deleted accounts: their historical transactions still need
  /// the original currency for conversions.
  Future<List<Account>> allIncludingDeleted() => select(accounts).get();

  Future<Account?> findById(String id) =>
      (select(accounts)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<int> upsert(AccountsCompanion value) =>
      into(accounts).insert(value, mode: InsertMode.insertOrReplace);
}
