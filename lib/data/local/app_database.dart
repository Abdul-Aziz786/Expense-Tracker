import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/services/secure_key_store.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/data/local/accounts_table.dart';
import 'package:expense_manager/data/local/categories_table.dart';
import 'package:expense_manager/data/local/transactions_table.dart';
import 'package:expense_manager/data/local/budgets_table.dart';
import 'package:expense_manager/data/local/category_budgets_table.dart';
import 'package:expense_manager/data/local/goals_table.dart';
import 'package:expense_manager/data/local/recurring_rules_table.dart';
import 'package:expense_manager/data/local/settings_table.dart';
import 'package:expense_manager/data/local/sync_queue_table.dart';
import 'package:expense_manager/data/local/exchange_rates_table.dart';
import 'package:expense_manager/data/local/accounts_dao.dart';
import 'package:expense_manager/data/local/categories_dao.dart';
import 'package:expense_manager/data/local/transactions_dao.dart';
import 'package:expense_manager/data/local/budgets_dao.dart';
import 'package:expense_manager/data/local/goals_dao.dart';
import 'package:expense_manager/data/local/recurring_dao.dart';
import 'package:expense_manager/data/local/settings_dao.dart';
import 'package:expense_manager/data/local/sync_queue_dao.dart';
import 'package:expense_manager/data/local/exchange_rates_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    Budgets,
    CategoryBudgets,
    Goals,
    RecurringRules,
    Settings,
    SyncQueue,
    ExchangeRates,
  ],
  daos: [
    AccountsDao,
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    GoalsDao,
    RecurringDao,
    SettingsDao,
    SyncQueueDao,
    ExchangeRatesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Production database: encrypted with SQLite3MultipleCiphers and a key
  /// protected by the Android Keystore.
  static Future<AppDatabase> open() async {
    final key = await SecureKeyStore().databaseKey();
    return AppDatabase(
      driftDatabase(
        name: 'expense_manager',
        native: DriftNativeOptions(
          shareAcrossIsolates: true,
          databaseDirectory: getApplicationSupportDirectory,
          setup: (db) {
            // Fail loudly rather than silently storing financial data in the
            // clear if build hooks were not applied.
            final cipher = db.select('pragma cipher');
            if (cipher.isEmpty) {
              throw UnsupportedError(
                'Encrypted SQLite (SQLite3MultipleCiphers) is unavailable. '
                'Check the sqlite3 build hook in pubspec.yaml.',
              );
            }
            final escaped = key.replaceAll("'", "''");
            db.execute("pragma key = '$escaped'");
            db.execute('select count(*) from sqlite_master');
          },
        ),
      ),
    );
  }

  /// Used in unit/widget tests, where an isolated in-memory database is enough.
  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v2: history/filter indexes. Rebuilding them is cheap and idempotent,
      // so existing installations get the same query plan as fresh ones.
      if (from < 2) {
        await m.createIndex(
          Index(
            'transactions_history_idx',
            'CREATE INDEX IF NOT EXISTS transactions_history_idx ON transactions '
                '(deleted_at, occurred_at, created_at)',
          ),
        );
        await m.createIndex(
          Index(
            'transactions_account_idx',
            'CREATE INDEX IF NOT EXISTS transactions_account_idx '
                'ON transactions (account_id)',
          ),
        );
        await m.createIndex(
          Index(
            'transactions_category_idx',
            'CREATE INDEX IF NOT EXISTS transactions_category_idx '
                'ON transactions (category_id)',
          ),
        );
      }
      if (from < 3) {
        // v3: the product default changed from USD to INR. Built-in accounts
        // and a display preference still sitting on the old default move; a
        // user's own USD accounts are untouched. A guest who explicitly chose
        // USD is intentionally reset to the new default; signed-in users get
        // their explicit cloud preference restored on the next sync.
        final builtInIds = defaultAccountIds
            .map((id) => "'${id.replaceAll("'", "''")}'")
            .join(',');
        await customStatement(
          "UPDATE accounts SET currency_code = 'INR' "
          "WHERE currency_code = 'USD' AND id IN ($builtInIds)",
        );
        await customStatement(
          "UPDATE settings SET value = 'INR' "
          "WHERE key = '${SettingsKeys.currency}' AND value = 'USD'",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
