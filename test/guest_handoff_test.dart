import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Post-sign-in guest handoff: an explicit choice decides whether guest rows
/// are uploaded to the new account or kept on-device until the next sign-out.
void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<AppProvider> buildApp(AppDatabase db) async {
    final app = AppProvider(db, 'test-device');
    addTearDown(app.dispose);
    await app.initialize();
    return app;
  }

  Future<String> addGuestTransaction(AppProvider app) =>
      app.transactions.addTransaction(
        TransactionInput(
          amountCents: 1250,
          type: TransactionType.expense,
          categoryId: app.categories.expenseCategories.first.id,
          accountId: app.accounts.accounts.first.id,
          note: 'Guest handoff row',
          occurredAt: DateTime(2026, 11, 29),
        ),
      );

  test('an empty guest does not trigger the sync prompt', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);

    expect(await app.hasGuestData(), isFalse);
    expect(await app.captureGuestBackupForSignIn(), isFalse);
    expect(app.hasCapturedGuestBackup, isFalse);
  });

  test('Not Now keeps guest rows local only until sign out', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);
    await addGuestTransaction(app);

    expect(await app.captureGuestBackupForSignIn(), isTrue);
    expect(
      await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
      isNotNull,
    );
    await SettingsRepository(db).setUserId('cloud-user');
    await app.assignCloudOwner('cloud-user');
    expect(await db.transactionsDao.allActive(), isEmpty);

    expect(await app.completeGuestHandoff(syncNow: false), isTrue);
    expect(
      await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
      isNotNull,
    );

    await SettingsRepository(db).setUserId(null);
    await app.assignCloudOwner(null);

    final rows = await db.transactionsDao.allActive();
    expect(rows, hasLength(1));
    expect(rows.single.userId, localUserId);
    expect(
      await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
      isNull,
    );
  });

  test('Sync Now imports guest rows under the signed-in account', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);
    await addGuestTransaction(app);

    expect(await app.captureGuestBackupForSignIn(), isTrue);
    await SettingsRepository(db).setUserId('cloud-user');
    await app.assignCloudOwner('cloud-user');

    expect(await app.completeGuestHandoff(syncNow: true), isTrue);

    final rows = await db.transactionsDao.allActive();
    expect(rows, hasLength(1));
    expect(rows.single.userId, 'cloud-user');
    expect(rows.single.syncStatus, SyncStatus.pendingCreate.name);
    expect(
      await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
      isNull,
    );
  });

  test('a failed sign-in discards the captured snapshot', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final app = await buildApp(db);
    await addGuestTransaction(app);

    expect(await app.captureGuestBackupForSignIn(), isTrue);
    await app.discardCapturedGuestBackup();

    expect(await app.completeGuestHandoff(syncNow: false), isTrue);
    expect(
      await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
      isNull,
    );
    expect(await db.transactionsDao.allActive(), hasLength(1));
  });

  test(
    'a force-close at the prompt still restores guest rows on sign out',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final first = AppProvider(db, 'test-device');
      await first.initialize();
      await addGuestTransaction(first);

      expect(await first.captureGuestBackupForSignIn(), isTrue);
      await SettingsRepository(db).setUserId('cloud-user');
      await first.assignCloudOwner('cloud-user');
      expect(await db.transactionsDao.allActive(), isEmpty);
      first.dispose();

      // No answer was committed: a fresh provider finds the staged snapshot and
      // treats the interruption as "Not Now" when the account signs out.
      final restarted = await buildApp(db);
      await SettingsRepository(db).setUserId(null);
      await restarted.assignCloudOwner(null);

      final rows = await db.transactionsDao.allActive();
      expect(rows, hasLength(1));
      expect(rows.single.userId, localUserId);
      expect(
        await SettingsRepository(db).raw(SettingsKeys.pendingGuestBackup),
        isNull,
      );
    },
  );
}
