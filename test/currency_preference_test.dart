import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/currency_preference_service.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCurrencyRemote implements CurrencyPreferenceRemote {
  FakeCurrencyRemote({
    this.isSignedIn = true,
    this.stored,
    this.currentUserId = 'user-a',
  });

  @override
  bool isSignedIn;

  @override
  String? currentUserId;

  String? stored;
  bool failWrite = false;
  bool failRead = false;
  int reads = 0;
  int writes = 0;

  @override
  Future<String?> fetchCurrencyPreference() async {
    reads++;
    if (failRead) throw StateError('offline');
    return stored;
  }

  @override
  Future<void> upsertCurrencyPreference(String currencyCode) async {
    writes++;
    if (failWrite) throw StateError('offline');
    stored = currencyCode;
  }
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  (SettingsRepository, AppDatabase) harness() {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    return (SettingsRepository(db), db);
  }

  test('selection mirrors to the signed-in account', () async {
    final (settings, _) = harness();
    final remote = FakeCurrencyRemote();
    await settings.set(SettingsKeys.pendingCurrencyCode, 'USD');
    await settings.set(SettingsKeys.pendingCurrencyOwner, 'old-user');
    final service = CurrencyPreferenceService(remote, settings);

    await service.mirror('EUR');

    expect(remote.stored, 'EUR');
    expect(await settings.raw(SettingsKeys.pendingCurrencyCode), isNull);
    expect(await settings.raw(SettingsKeys.pendingCurrencyOwner), isNull);
  });

  test('offline selection is queued and pushed on the next sync', () async {
    final (settings, _) = harness();
    final remote = FakeCurrencyRemote()..failWrite = true;
    final service = CurrencyPreferenceService(remote, settings);

    await service.mirror('GBP');
    expect(await settings.raw(SettingsKeys.pendingCurrencyCode), 'GBP');
    expect(await settings.raw(SettingsKeys.pendingCurrencyOwner), 'user-a');

    remote
      ..failWrite = false
      ..stored = 'USD';
    expect(await service.pull(), 'GBP');
    expect(remote.stored, 'GBP');
    expect(remote.reads, 0, reason: 'the queued choice wins without a pull');
    expect(await settings.raw(SettingsKeys.pendingCurrencyCode), isNull);
    expect(await settings.raw(SettingsKeys.pendingCurrencyOwner), isNull);
    expect(await settings.currency(), 'GBP');
  });

  test('queued choice from another account is not uploaded', () async {
    final (settings, _) = harness();
    await settings.set(SettingsKeys.pendingCurrencyCode, 'JPY');
    await settings.set(SettingsKeys.pendingCurrencyOwner, 'user-b');
    final remote = FakeCurrencyRemote(stored: 'USD');
    final service = CurrencyPreferenceService(remote, settings);

    expect(await service.pull(), 'USD');
    expect(remote.writes, 0);
    expect(remote.reads, 1);
    expect(await settings.raw(SettingsKeys.pendingCurrencyCode), isNull);
    expect(await settings.raw(SettingsKeys.pendingCurrencyOwner), isNull);
    expect(await settings.currency(), 'USD');
  });

  test('second device applies the account currency from the cloud', () async {
    final (settings, _) = harness();
    final remote = FakeCurrencyRemote(stored: 'GBP');
    final service = CurrencyPreferenceService(remote, settings);

    final changed = await service.pull();

    expect(changed, 'GBP');
    expect(await settings.currency(), 'GBP');
    expect(remote.writes, 0);
  });

  test('guest mode never reads or writes a cloud preference', () async {
    final (settings, _) = harness();
    final remote = FakeCurrencyRemote(isSignedIn: false, stored: 'JPY');
    final service = CurrencyPreferenceService(remote, settings);

    await service.mirror('AED');
    expect(await service.pull(), isNull);

    expect(remote.reads, 0);
    expect(remote.writes, 0);
    expect(await settings.currency(), defaultCurrency);
    expect(await settings.raw(SettingsKeys.pendingCurrencyCode), isNull);
    expect(await settings.raw(SettingsKeys.pendingCurrencyOwner), isNull);
  });

  test(
    'sign-in does not inherit a guest or previous account currency',
    () async {
      final (settings, db) = harness();
      final app = AppProvider(db, 'device-id');
      addTearDown(app.dispose);
      await app.initialize();

      await app.assignCloudOwner(null);
      await settings.setCurrency('EUR');
      app.preferences.currencyCode = 'EUR';

      await app.assignCloudOwner('user-a');

      expect(app.preferences.currencyCode, defaultCurrency);
      expect(await settings.currency(), defaultCurrency);
    },
  );
}
