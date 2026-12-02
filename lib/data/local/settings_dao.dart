import 'package:drift/drift.dart';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/local/settings_table.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [Settings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<String?> value(String key) =>
      (select(settings)..where((s) => s.key.equals(key)))
          .getSingleOrNull()
          .then((row) => row?.value);

  Future<Map<String, String>> allValues() async => {
    for (final row in await select(settings).get()) row.key: row.value,
  };

  Future<void> setValue(String key, String value) => into(settings).insert(
    SettingsCompanion(key: Value(key), value: Value(value)),
    mode: InsertMode.insertOrReplace,
  );

  Future<void> remove(String key) =>
      (delete(settings)..where((s) => s.key.equals(key))).go();

  Future<void> clear() => delete(settings).go();
}
