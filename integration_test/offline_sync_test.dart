// Required offline scenario (spec §29), exercised without network credentials.
//
// 1. Turn connectivity off (mocked method channel), then create/edit/delete
//    through AppProvider -> TransactionRepository -> encrypted local DB.
// 2. Close and reopen the same encrypted file with the same fixed test key.
// 3. Reconnect to an in-memory Supabase-backed remote and run the real
//    SyncEngine, asserting the outbox drains and tombstones stay deleted.
//
// Device variant: keep the provider-level flow but replace
// `openEncryptedDatabase()` with `AppDatabase.open()` and call `app.main()` in
// place of `harness.buildApp()`; the in-memory HTTP client below still avoids
// any real cloud credentials.
//
// Run: flutter test integration_test/offline_sync_test.dart

import 'dart:io';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/sync/sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;

import '../test/integration_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'offline CRUD survives encrypted restart and syncs on reconnect',
    (tester) async {
      final tempDir = createIntegrationTempDir();
      final dbFile = File(p.join(tempDir.path, 'offline_sync.sqlite'));
      mockConnectivity(const <String>[]);

      var db = openEncryptedDatabase(dbFile);
      final harnesses = <IntegrationHarness>[];
      InMemoryRemote? remote;

      Future<void> goTo(String label) async {
        await tester.tap(
          find.descendant(
            of: find.byType(BottomAppBar),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
      }

      try {
        await expectDatabaseEncrypted(db);

        var harness = await createHarness(
          db: db,
          tempDir: tempDir,
          closeDatabaseOnDispose: false,
        );
        harnesses.add(harness);

        remote = InMemoryRemote();
        var engine = SyncEngine(db, remote.dataSource);

        // The app is fully offline; no remote write has happened yet.
        expect(await engine.hasInternet, isFalse);
        expect(remote.rows('transactions'), isEmpty);

        final accounts = await harness.accounts.all();
        final categories = await harness.categories.all();
        final cash = accounts.singleWhere((account) => account.name == 'Cash');
        final wallet = accounts.singleWhere(
          (account) => account.name == 'Wallet',
        );
        final food = categories.singleWhere(
          (category) => category.name == 'Food',
        );
        final travel = categories.singleWhere(
          (category) => category.name == 'Travel',
        );
        final bills = categories.singleWhere(
          (category) => category.name == 'Bills',
        );

        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Dashboard'),
          ),
          findsOneWidget,
        );
        await goTo('Transactions');
        expect(find.text('Nothing here yet'), findsOneWidget);
        await goTo('Dashboard');

        // Offline CREATE (two rows: one to keep, one to delete).
        final keepId = await harness.app.transactions.addTransaction(
          TransactionInput(
            amountCents: 1500,
            type: TransactionType.expense,
            accountId: cash.id,
            categoryId: food.id,
            note: 'Offline keep',
            occurredAt: DateTime.now(),
          ),
        );
        final deleteId = await harness.app.transactions.addTransaction(
          TransactionInput(
            amountCents: 900,
            type: TransactionType.expense,
            accountId: wallet.id,
            categoryId: bills.id,
            note: 'Offline delete',
            occurredAt: DateTime.now(),
          ),
        );

        expect(await harness.transactions.allActive(), hasLength(2));
        expect(remote.rows('transactions'), isEmpty);
        expect(await engine.hasInternet, isFalse);
        await goTo('Transactions');
        expect(find.text('Offline keep'), findsOneWidget);
        expect(find.text('Offline delete'), findsOneWidget);
        await goTo('Dashboard');

        // Offline UPDATE.
        await harness.app.transactions.updateTransaction(
          keepId,
          TransactionInput(
            amountCents: 2750,
            type: TransactionType.expense,
            accountId: wallet.id,
            categoryId: travel.id,
            note: 'Offline keep edited',
            occurredAt: DateTime.now(),
          ),
        );
        final edited = await harness.transactions.find(keepId);
        expect(edited, isNotNull);
        expect(edited!.amountCents, 2750);
        expect(edited.note, 'Offline keep edited');
        expect(edited.categoryId, travel.id);
        expect(edited.accountId, wallet.id);
        expect(remote.rows('transactions'), isEmpty);
        await expectDatabaseEncrypted(
          db,
          file: dbFile,
          sentinel: 'Offline keep edited',
        );

        // Offline DELETE (soft delete + tombstone).
        await harness.app.transactions.deleteTransaction(deleteId);
        final deleted = await harness.transactions.find(deleteId);
        expect(deleted, isNotNull);
        expect(deleted!.deletedAt, isNotNull);
        expect(deleted.syncStatus, SyncStatus.pendingDelete.name);
        expect(
          (await harness.transactions.allActive()).map((row) => row.id),
          <String>[keepId],
        );
        expect(await engine.hasInternet, isFalse);

        // Pending operations are local and survive with the rows.
        final pending = await db.syncQueueDao.all();
        expect(
          pending.any(
            (entry) =>
                entry.entity == 'transactions' && entry.entityId == keepId,
          ),
          isTrue,
        );
        final deleteOp = pending.singleWhere(
          (entry) =>
              entry.entity == 'transactions' && entry.entityId == deleteId,
        );
        expect(deleteOp.operation, 'delete');
        expect(remote.rows('transactions'), isEmpty);

        // RESTART: close the encrypted DB and reopen with the same key.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        harness.disposeProviders();
        await db.close();

        db = openEncryptedDatabase(dbFile);
        await expectDatabaseEncrypted(
          db,
          file: dbFile,
          sentinel: 'Offline keep edited',
        );
        engine = SyncEngine(db, remote.dataSource);
        final restarted = await createHarness(
          db: db,
          tempDir: tempDir,
          closeDatabaseOnDispose: false,
        );
        harnesses.add(restarted);
        harness = restarted;
        await tester.pumpWidget(harness.buildApp());
        await tester.pumpAndSettle();

        final afterRestart = await harness.transactions.find(keepId);
        expect(afterRestart, isNotNull);
        expect(afterRestart!.amountCents, 2750);
        expect(afterRestart.note, 'Offline keep edited');
        expect(afterRestart.deletedAt, isNull);
        final afterRestartDelete = await harness.transactions.find(deleteId);
        expect(afterRestartDelete, isNotNull);
        expect(afterRestartDelete!.deletedAt, isNotNull);
        expect(afterRestartDelete.syncStatus, SyncStatus.pendingDelete.name);
        expect(
          (await harness.transactions.allActive()).map((row) => row.id),
          <String>[keepId],
        );
        expect(
          (await db.syncQueueDao.all()).any(
            (entry) =>
                entry.entity == 'transactions' && entry.entityId == keepId,
          ),
          isTrue,
        );
        await goTo('Transactions');
        expect(find.text('Offline keep edited'), findsOneWidget);
        expect(find.text('Offline delete'), findsNothing);
        await goTo('Dashboard');
        expect(await engine.hasInternet, isFalse);

        // RECONNECT: same engine against an in-memory Supabase wire endpoint.
        mockConnectivity(<String>['wifi']);
        expect(await engine.hasInternet, isTrue);
        final report = await engine.run();
        expect(
          report.state,
          SyncState.synced,
          reason: report.error ?? 'SyncEngine.run did not report synced',
        );
        expect(report.pushed, greaterThan(0));
        expect(await db.syncQueueDao.all(), isEmpty);

        final syncedKeep = await harness.transactions.find(keepId);
        expect(syncedKeep, isNotNull);
        expect(syncedKeep!.amountCents, 2750);
        expect(syncedKeep.note, 'Offline keep edited');
        expect(syncedKeep.syncStatus, SyncStatus.synced.name);

        final syncedDelete = await harness.transactions.find(deleteId);
        expect(syncedDelete, isNotNull);
        expect(syncedDelete!.deletedAt, isNotNull);
        expect(syncedDelete.syncStatus, SyncStatus.synced.name);
        expect(
          (await harness.transactions.allActive()).map((row) => row.id),
          <String>[keepId],
        );

        // Cloud contains both rows, including the deletion tombstone.
        final cloudKeep = remote.row('transactions', keepId);
        expect(cloudKeep, isNotNull);
        expect(cloudKeep!['amount_cents'], 2750);
        expect(cloudKeep['note'], 'Offline keep edited');
        expect(cloudKeep['sync_status'], SyncStatus.synced.name);
        final cloudDelete = remote.row('transactions', deleteId);
        expect(cloudDelete, isNotNull);
        expect(cloudDelete!['deleted_at'], isNotNull);
        // Pending statuses describe the local outbox only. Every cloud row is
        // written as synced; deleted_at is the cloud tombstone signal.
        expect(cloudDelete['sync_status'], SyncStatus.synced.name);

        final lastSyncAt = await db.settingsDao.value(SettingsKeys.lastSyncAt);
        expect(lastSyncAt, isNotNull);
        expect(DateTime.tryParse(lastSyncAt!), isNotNull);

        // A subsequent pull must not resurrect the tombstone.
        final secondRun = await engine.run();
        expect(
          secondRun.state,
          SyncState.synced,
          reason: secondRun.error ?? 'Second SyncEngine.run did not sync',
        );
        final stillDeleted = await harness.transactions.find(deleteId);
        expect(stillDeleted, isNotNull);
        expect(stillDeleted!.deletedAt, isNotNull);
        expect(stillDeleted.syncStatus, SyncStatus.synced.name);
        expect(
          (await harness.transactions.allActive()).map((row) => row.id),
          <String>[keepId],
        );
        expect(await db.syncQueueDao.all(), isEmpty);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        for (final opened in harnesses) {
          opened.disposeProviders();
        }
        await db.close();
        await remote?.dispose();
        clearConnectivityMock();
        tempDir.deleteSync(recursive: true);
      }
    },
  );
}
