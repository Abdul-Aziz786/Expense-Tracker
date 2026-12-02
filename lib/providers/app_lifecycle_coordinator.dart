import 'package:flutter/widgets.dart';

import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';

/// Owns app-lifecycle side effects so [AppShell] only handles navigation.
class AppLifecycleCoordinator with WidgetsBindingObserver {
  AppLifecycleCoordinator(this._lock, this._sync);

  final AppLockViewModel _lock;
  final SyncViewModel _sync;

  void initialize() => WidgetsBinding.instance.addObserver(this);

  void dispose() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _lock.lock();
    }
    if (state == AppLifecycleState.resumed) {
      _sync.scheduleSync(delay: Duration.zero);
    }
  }
}
