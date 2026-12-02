import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'package:expense_manager/core/config.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/sync/sync_service.dart';

/// Sync status for the UI, and when to run the push/pull engine.
class SyncViewModel extends ChangeNotifier {
  SyncViewModel(
    this.db,
    this.remote, {
    this.onRemoteDataApplied,
    this.onSyncCompleted,
  }) {
    if (AppConfig.cloudConfigured && remote != null) {
      engine = SyncEngine(db, remote!, onLocalDataChanged: onRemoteDataApplied);
    }
  }

  final AppDatabase db;
  final SupabaseDataSource? remote;
  final Future<void> Function({required bool rowsChanged})? onRemoteDataApplied;
  final Future<void> Function()? onSyncCompleted;

  SyncEngine? engine;
  SyncState state = SyncState.localOnly;
  int pendingChanges = 0;
  DateTime? lastSyncAt;
  String? error;
  bool _syncing = false;
  bool _signedIn = false;
  bool _syncRequestedWhileRunning = false;
  bool _disposed = false;
  StreamSubscription? _connectivitySubscription;
  StreamSubscription<int>? _queueSubscription;
  Timer? _syncTimer;
  int _lastQueueCount = 0;
  bool _queueCountInitialized = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String get statusLabel => switch (state) {
    SyncState.localOnly => 'Local Only',
    SyncState.offline => 'Offline • $pendingChanges changes will sync later',
    SyncState.syncing => '↻ Syncing...',
    SyncState.synced =>
      pendingChanges > 0 ? '☁ $pendingChanges Changes Waiting' : '✓ Synced',
    SyncState.failed => '⚠ Sync Failed',
  };

  Future<void> initialize() async {
    lastSyncAt = await SettingsRepository(db).lastSyncAt();
    await refreshPending();
    // Establish the baseline before subscribing: an already-failed item in
    // the outbox must not be mistaken for a new write when the first stream
    // event arrives.
    _lastQueueCount = pendingChanges;
    _queueCountInitialized = true;
    await startQueueListener();
    _notify();
  }

  /// Watches the durable outbox so a local edit schedules its own upload.
  /// Re-emitting an unchanged (e.g. failed) count must not trigger a loop.
  Future<void> startQueueListener() async {
    await _queueSubscription?.cancel();
    if (!_queueCountInitialized) {
      _lastQueueCount = pendingChanges;
      _queueCountInitialized = true;
    }
    _queueSubscription = db.syncQueueDao.watchCount().listen((count) {
      if (_disposed) return;
      if (_queueCountInitialized && count > _lastQueueCount) {
        scheduleSync();
      }
      _lastQueueCount = count;
      _queueCountInitialized = true;
      pendingChanges = count;
      _notify();
    });
  }

  /// Debounces bursts of local writes into a single sync run.
  void scheduleSync({Duration delay = const Duration(milliseconds: 400)}) {
    if (!_signedIn || engine == null) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(delay, () {
      _syncTimer = null;
      if (_disposed) return;
      unawaited(syncNow());
    });
  }

  /// Guest mode never touches the cloud, even when credentials are compiled in.
  void setSignedIn(bool signedIn) {
    _signedIn = signedIn;
    if (!signedIn) {
      state = SyncState.localOnly;
      error = null;
    }
    _notify();
  }

  Future<void> refreshPending() async {
    pendingChanges = (await db.syncQueueDao.all()).length;
    if (state == SyncState.synced && pendingChanges > 0) {
      // Status text handles this case without changing connectivity state.
    }
    _notify();
  }

  Future<void> startConnectivityListener(
    Stream<List<ConnectivityResult>> connectivity,
  ) async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = connectivity.listen((results) async {
      if (_disposed) return;
      final online = results.any((r) => r != ConnectivityResult.none);
      if (!online) {
        if (_signedIn) {
          state = SyncState.offline;
          error = null;
          _notify();
        }
        return;
      }
      if (_signedIn && engine != null) scheduleSync();
    });
  }

  Future<void> syncNow() async {
    if (_disposed) return;
    final syncEngine = engine;
    if (!_signedIn || syncEngine == null) {
      await refreshPending();
      return;
    }
    if (_syncing) {
      // A write landed while an upload was in flight; run once more when the
      // current pass finishes so the new outbox row is not left behind.
      _syncRequestedWhileRunning = true;
      return;
    }
    _syncing = true;
    state = SyncState.syncing;
    _notify();
    try {
      // No overall timeout: a first full sync can legitimately take longer
      // than any fixed budget, and reporting it as failed while it is still
      // running showed "Sync Failed" after every sign-in. Each cloud call in
      // the engine has its own timeout, so a pass always finishes.
      final report = await syncEngine.run();
      if (report.state == SyncState.syncing) {
        // The background job holds the sync lock; try again shortly.
        scheduleSync(delay: const Duration(seconds: 5));
        return;
      }
      state = report.state;
      error = report.error;
      // A merge can re-queue a restored row (for example an Undo that beat a
      // remote tombstone). Run another pass so that write is not stranded by
      // the outbox listener's unchanged-count heuristic.
      if (report.requeued > 0) scheduleSync();
      // The engine writes a new watermark even when some uploads failed but
      // the pull succeeded, so keep the UI's "last synced" time accurate.
      final syncedAt = await SettingsRepository(db).lastSyncAt();
      if (_disposed) return;
      lastSyncAt = syncedAt;
      // The preference table is outside the entity outbox, so refresh it after
      // a successful sync rather than relying on a row-count callback.
      if (report.state == SyncState.synced) {
        try {
          await onSyncCompleted?.call();
        } catch (_) {
          // Preference reads are best-effort; the local currency stays valid.
        }
      }
    } catch (e) {
      state = SyncState.failed;
      error = e.toString();
    } finally {
      await _finishRun();
    }
  }

  Future<void> _finishRun() async {
    _syncing = false;
    if (_disposed) return;
    await refreshPending();
    if (_syncRequestedWhileRunning) {
      _syncRequestedWhileRunning = false;
      await syncNow();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    _syncTimer = null;
    _queueSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
