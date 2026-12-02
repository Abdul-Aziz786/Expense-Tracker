import 'dart:async';

import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockClient extends Mock implements SupabaseClient {}

/// An engine whose pass only finishes when the test completes [pass].
class _SlowEngine extends SyncEngine {
  _SlowEngine(super.db, super.remote);

  final pass = Completer<SyncReport>();

  @override
  Future<SyncReport> run({bool force = false}) => pass.future;
}

void main() {
  // Regression: the first sync after sign-in/sign-up (seed upload + full pull)
  // often outlasted a 30s UI timeout, which showed "Sync Failed" and then
  // discarded the pass's successful result.
  testWidgets('a slow first sync that succeeds never shows Sync Failed', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    final engine = _SlowEngine(db, SupabaseDataSource(_MockClient()));
    final syncedAt = DateTime.utc(2026, 12, 1);
    final provider = SyncViewModel(db, null)
      ..engine = engine
      ..setSignedIn(true);

    final sync = provider.syncNow();
    await tester.pump(const Duration(seconds: 90));
    expect(provider.state, SyncState.syncing);
    expect(provider.statusLabel, isNot(contains('Failed')));

    await SettingsRepository(db).setLastSyncAt(syncedAt);
    engine.pass.complete(const SyncReport(state: SyncState.synced));
    await sync;

    expect(provider.state, SyncState.synced);
    expect(provider.statusLabel, '✓ Synced');
    expect(provider.lastSyncAt, syncedAt);
    provider.dispose();
    await db.close();
  });
}
