import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:workmanager/workmanager.dart';

import 'package:expense_manager/features/shell/app_shell.dart';
import 'package:expense_manager/providers/app_services.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/core/config.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/currency_preference_service.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/features/auth/auth_screen.dart';
import 'package:expense_manager/features/auth/welcome_screen.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/features/security/lock_screen.dart';
import 'package:expense_manager/features/settings/settings_screen.dart';
import 'package:expense_manager/features/splash/lottie_splash.dart';
import 'package:expense_manager/features/transactions/transaction_list_screen.dart';
import 'package:expense_manager/sync/sync_service.dart';

const _syncTaskName = 'expense_manager_sync';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await createAppServices();
  final app = services.app;
  final sync = services.sync;
  final auth = services.auth;
  final lock = services.lock;
  final notifications = services.notifications;

  // A restored session must not run a full cloud sync before the first Flutter
  // frame. Schedule it after the UI is visible instead.
  var wasSignedIn = auth.state == AuthState.signedIn;
  var syncScheduled = false;
  void scheduleSync() {
    if (syncScheduled) return;
    syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      syncScheduled = false;
      if (auth.state == AuthState.signedIn) await sync.syncNow();
    });
  }

  auth.addListener(() {
    final signedIn = auth.state == AuthState.signedIn;
    if (signedIn && !wasSignedIn) scheduleSync();
    wasSignedIn = signedIn;
  });
  if (auth.state == AuthState.signedIn) scheduleSync();

  runApp(
    LottieSplash(
      child: MultiProvider(
        providers: [
          ...appStateProviders(app),
          ChangeNotifierProvider.value(value: sync),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: lock),
        ],
        child: const ExpenseApp(),
      ),
    ),
  );

  // Everything below is non-blocking startup work. The Lottie splash now owns
  // the first branded frame after the Android splash hands off to Flutter.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await notifications.initialize();
      await app.recurring.generateRecurring();
      // Fresh rates when online; cached rates remain usable offline.
      await app.preferences.refreshExchangeRates();
      await sync.startConnectivityListener(
        Connectivity().onConnectivityChanged,
      );
      var firstConnectivityEvent = true;
      Connectivity().onConnectivityChanged.listen((results) {
        if (firstConnectivityEvent) {
          firstConnectivityEvent = false;
          return; // The startup refresh above already covered this status.
        }
        if (results.any((r) => r != ConnectivityResult.none)) {
          unawaited(app.preferences.refreshExchangeRates());
        }
      });

      Future<void> checkBudgetNow() => notifications.checkBudget(
        app.budgets.snapshot(app.snapshot.monthExpense),
        AppFormatters.month(DateTime.now()),
      );
      // Thresholds can be crossed mid-session when a transaction is added or
      // the budget is lowered, so re-check on every refresh (deduped
      // inside NotificationService to avoid spamming the user).
      // Every refresh re-applies the snapshot, so this fires after any write.
      app.snapshot.addListener(() {
        if (app.initialized) unawaited(checkBudgetNow());
      });
      await checkBudgetNow();
      for (final rule in app.recurring.recurringRules.where(
        (r) => r.isActive,
      )) {
        await notifications.scheduleRecurringReminder(
          name: rule.name,
          dueDate: rule.nextRunDate,
          id: rule.id.hashCode & 0x7fffffff,
        );
      }

      if (AppConfig.cloudConfigured) {
        Workmanager().initialize(callbackDispatcher);
        Workmanager().registerPeriodicTask(
          'expense-manager-sync',
          _syncTaskName,
          frequency: const Duration(hours: 6),
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        );
      }
    } catch (_) {
      // Background startup must never keep the UI from rendering or working.
    }
  });
}

/// Background isolate entry point. It re-opens the encrypted database and
/// syncs without touching the UI; failures simply leave changes in the outbox.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != _syncTaskName || !AppConfig.cloudConfigured) return true;
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) return true;
      final db = await AppDatabase.open();
      final remote = SupabaseDataSource(client);
      final settings = SettingsRepository(db);
      final preferences = CurrencyPreferenceService(remote, settings);
      final engine = SyncEngine(db, remote);
      final report = await engine.run();
      if (report.state != SyncState.failed) await preferences.pull();
      return report.state != SyncState.failed;
    } catch (_) {
      return false;
    }
  });
}

class ExpenseApp extends StatelessWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<PreferencesViewModel, ThemeModePreference>(
      (preferences) => preferences.themeMode,
    );
    final auth = context.watch<AuthViewModel>();

    return MaterialApp(
      title: 'Expense Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode.themeMode,
      // Gate every route (including named ones) on the lock state so no
      // financial data is rendered before the user authenticates.
      builder: (context, child) {
        final lock = context.watch<AppLockViewModel>();
        return lock.enabled && !lock.unlocked
            ? const LockScreen()
            : child ?? const SizedBox.shrink();
      },
      initialRoute: auth.needsAuthChoice ? '/welcome' : '/',
      routes: {
        '/': (_) => const AppShell(),
        '/welcome': (_) => const WelcomeScreen(),
        '/auth': (context) => AuthScreen(
          args: ModalRoute.of(context)?.settings.arguments as AuthScreenArgs?,
        ),
        '/transactions': (_) => const TransactionListScreen(),
        '/settings': (_) => const SettingsScreen(),
      },
    );
  }
}
