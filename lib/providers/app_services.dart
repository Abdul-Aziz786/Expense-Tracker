import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'package:expense_manager/core/config.dart';
import 'package:expense_manager/core/services/notification_service.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/currency_preference_service.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/providers/app_lifecycle_coordinator.dart';
import 'package:expense_manager/providers/app_provider.dart';

/// Every long-lived object the app needs, built once at start-up.
class AppServices {
  const AppServices({
    required this.app,
    required this.sync,
    required this.auth,
    required this.lock,
    required this.notifications,
  });

  final AppProvider app;
  final SyncViewModel sync;
  final AuthViewModel auth;
  final AppLockViewModel lock;
  final NotificationService notifications;
}

/// Opens the database, connects the cloud client and wires the view models.
Future<AppServices> createAppServices() async {
  final db = await AppDatabase.open();
  final settings = SettingsRepository(db);
  final remote = await _connectCloud();
  final deviceId =
      await settings.raw(SettingsKeys.deviceId) ?? AppUtils.newId();
  await settings.set(SettingsKeys.deviceId, deviceId);

  final app = AppProvider(
    db,
    deviceId,
    currencyPreferences: CurrencyPreferenceService(remote, settings),
  );
  final sync = SyncViewModel(
    db,
    remote,
    onRemoteDataApplied: app.refreshAfterRemoteData,
    onSyncCompleted: app.preferences.syncCurrencyPreference,
  );
  final auth = AuthViewModel(remote, settings, (userId) async {
    await app.assignCloudOwner(userId);
    sync.setSignedIn(userId != null);
    await sync.refreshPending();
  });
  final lock = AppLockViewModel(settings, LocalAuthentication());

  AppLifecycleCoordinator(lock, sync).initialize();
  await lock.initialize();
  await sync.initialize();
  await auth.restore();
  await app.initialize();

  return AppServices(
    app: app,
    sync: sync,
    auth: auth,
    lock: lock,
    notifications: NotificationService(settings),
  );
}

Future<SupabaseDataSource?> _connectCloud() async {
  if (!AppConfig.cloudConfigured) return null;
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );
  return SupabaseDataSource(Supabase.instance.client);
}
