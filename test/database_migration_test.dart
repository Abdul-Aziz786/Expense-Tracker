import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens the current table set but reports schema v1, so the next open exercises
/// the real v1 -> v3 upgrade path when the file is reopened as [AppDatabase].
class V1AppDatabase extends AppDatabase {
  V1AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
    'v1 to v3 migration adds indexes and moves built-in USD rows to INR',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'expense-migration-',
      );
      addTearDown(() async {
        if (directory.existsSync()) {
          await directory.delete(recursive: true);
        }
      });
      final file = File('${directory.path}/expense.sqlite');
      final builtInId = defaultAccountIds.first;
      const customId = 'user-created-usd-account';

      final old = V1AppDatabase(NativeDatabase(file));
      final now = DateTime(2026, 11, 29, 9).toIso8601String();
      await old.customStatement(
        "INSERT INTO accounts (id, name, currency_code, is_default, "
        "created_at, updated_at) VALUES "
        "('$builtInId', 'Cash', 'USD', 1, '$now', '$now')",
      );
      await old.customStatement(
        "INSERT INTO accounts (id, name, currency_code, is_default, "
        "created_at, updated_at) VALUES "
        "('$customId', 'Dollar Wallet', 'USD', 0, '$now', '$now')",
      );
      await old.customStatement(
        "INSERT INTO settings (key, value) VALUES "
        "('${SettingsKeys.currency}', 'USD')",
      );
      await old.close();

      final upgraded = AppDatabase(NativeDatabase(file));
      addTearDown(upgraded.close);

      final indexRows = await upgraded
          .customSelect("PRAGMA index_list('transactions')")
          .get();
      final indexNames = indexRows
          .map((row) => row.data['name'] as String)
          .toSet();
      expect(
        indexNames,
        containsAll(<String>[
          'transactions_history_idx',
          'transactions_account_idx',
          'transactions_category_idx',
        ]),
        reason: 'existing installs must get the v2 history query plan',
      );

      final accountRows = await upgraded
          .customSelect(
            "SELECT id, currency_code FROM accounts WHERE id IN "
            "('$builtInId', '$customId') ORDER BY id",
          )
          .get();
      final currencies = <String, String>{
        for (final row in accountRows)
          row.data['id'] as String: row.data['currency_code'] as String,
      };
      expect(currencies[builtInId], 'INR');
      expect(
        currencies[customId],
        'USD',
        reason: 'a user-created USD account must not be rewritten',
      );

      final settingRows = await upgraded
          .customSelect(
            "SELECT value FROM settings WHERE key = '${SettingsKeys.currency}'",
          )
          .get();
      expect(settingRows.single.data['value'], 'INR');
    },
  );
}
