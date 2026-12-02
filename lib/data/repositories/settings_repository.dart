import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/data/local/app_database.dart';

class SettingsRepository {
  SettingsRepository(this.db);

  final AppDatabase db;

  Future<String?> raw(String key) => db.settingsDao.value(key);

  Future<void> set(String key, String value) =>
      db.settingsDao.setValue(key, value);

  Future<void> remove(String key) => db.settingsDao.remove(key);

  Future<String> string(String key, [String fallback = '']) async =>
      await raw(key) ?? fallback;

  Future<int> integer(String key, [int fallback = 0]) async =>
      int.tryParse(await raw(key) ?? '') ?? fallback;

  Future<bool> boolean(String key, [bool fallback = false]) async {
    final value = await raw(key);
    if (value == null) return fallback;
    return value == 'true';
  }

  Future<void> setBool(String key, bool value) => set(key, value.toString());

  Future<ThemeModePreference> themeMode() async =>
      ThemeModePreferenceX.fromWire(await integer(SettingsKeys.themeMode));

  Future<void> setThemeMode(ThemeModePreference mode) =>
      set(SettingsKeys.themeMode, mode.wireValue.toString());

  Future<String> currency() async {
    final code = await string(SettingsKeys.currency, defaultCurrency);
    return supportedCurrencies.containsKey(code) ? code : defaultCurrency;
  }

  Future<void> setCurrency(String code) => set(SettingsKeys.currency, code);

  Future<String?> userId() => raw(SettingsKeys.userId);

  Future<void> setUserId(String? id) async {
    if (id == null) {
      await db.settingsDao.remove(SettingsKeys.userId);
    } else {
      await set(SettingsKeys.userId, id);
    }
  }

  Future<String> authMode() => string(SettingsKeys.authMode, 'guest');

  Future<void> setAuthMode(String mode) => set(SettingsKeys.authMode, mode);

  Future<DateTime?> lastSyncAt() async {
    final rawValue = await raw(SettingsKeys.lastSyncAt);
    if (rawValue == null) return null;
    return DateTime.tryParse(rawValue);
  }

  Future<void> setLastSyncAt(DateTime value) =>
      set(SettingsKeys.lastSyncAt, value.toUtc().toIso8601String());

  Future<void> resetLocalData() async {
    await db.transaction(() async {
      await db.delete(db.transactions).go();
      await db.delete(db.accounts).go();
      await db.delete(db.categories).go();
      await db.delete(db.budgets).go();
      await db.delete(db.categoryBudgets).go();
      await db.delete(db.goals).go();
      await db.delete(db.recurringRules).go();
      await db.delete(db.syncQueue).go();
      await db.delete(db.exchangeRates).go();
      await db.settingsDao.clear();
    });
  }
}
