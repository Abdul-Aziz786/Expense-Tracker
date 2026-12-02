import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:expense_manager/data/repositories/app_guest_handoff_service.dart';
import 'package:expense_manager/data/models/app_owner_change_result.dart';
import 'package:expense_manager/data/repositories/app_owner_cleanup_service.dart';

/// Owns the security-sensitive rule that one local database belongs to one
/// account at a time. It never retags another owner's rows.
class AppOwnerService {
  AppOwnerService({
    required this.settings,
    required this.transactions,
    required this.goals,
    required this.recurring,
    required this.accounts,
    required this.categories,
    required this.db,
    required this.backup,
    required this.exchange,
  }) {
    handoff = AppGuestHandoffService(
      settings: settings,
      transactions: transactions,
      goals: goals,
      recurring: recurring,
      db: db,
      backup: backup,
    );
    cleanup = AppOwnerCleanupService(
      settings: settings,
      db: db,
      accounts: accounts,
      categories: categories,
      exchange: exchange,
      seed: seedIfNeeded,
    );
  }

  final SettingsRepository settings;
  final TransactionRepository transactions;
  final GoalRepository goals;
  final RecurringRepository recurring;
  final AccountRepository accounts;
  final CategoryRepository categories;
  final AppDatabase db;
  final BackupService backup;
  final ExchangeRateService exchange;

  late final AppGuestHandoffService handoff;
  late final AppOwnerCleanupService cleanup;

  /// Returns true when this call seeded the defaults.
  Future<bool> seedIfNeeded({
    Map<String, String>? accountCurrencies,
    Map<String, double>? rates,
  }) async {
    if (await settings.boolean(SettingsKeys.seeded)) return false;
    // A cloud owner is seeded only after the first pull, so anything the cloud
    // already has is adopted instead of duplicated. New owner-scoped rows are
    // queued so an empty cloud account still receives its defaults. Guests stay
    // entirely local and never enter the outbox.
    final queueForSync = await settings.userId() != null;
    await accounts.seedDefaults(queueForSync: queueForSync);
    await categories.seedDefaults(queueForSync: queueForSync);
    await settings.setBool(SettingsKeys.seeded, true);
    return true;
  }

  Future<bool> hasGuestData() => handoff.hasGuestData();

  Future<String?> captureGuestBackup() => handoff.captureGuestBackup();

  Future<void> discardCapturedBackup() => handoff.discardCapturedBackup();

  Future<String?> commitHandoff({
    required String snapshot,
    required bool syncNow,
    required Future<void> Function(String raw) importer,
  }) => handoff.commitHandoff(
    snapshot: snapshot,
    syncNow: syncNow,
    importer: importer,
  );

  Future<void> queueDefaultsIfNeeded() => cleanup.queueDefaultsIfNeeded();

  Future<OwnerChangeResult> assign(
    String? userId, {
    required Map<String, String> accountCurrencies,
    required Map<String, double> rates,
  }) async {
    final previous = await settings.raw(SettingsKeys.localDataOwner);
    final next = userId ?? 'guest';
    final switchingAccount =
        userId != null && previous != null && previous != next;
    final guestBecomingCloud = userId != null && previous == null;

    if (switchingAccount || guestBecomingCloud) {
      await cleanup.clear();
    }
    await settings.set(SettingsKeys.localDataOwner, next);
    if (userId == null || switchingAccount || guestBecomingCloud) {
      await db.settingsDao.remove(SettingsKeys.lastSyncAt);
    }

    String? resetCurrencyCode;
    if (next != previous) {
      resetCurrencyCode = defaultCurrency;
      await settings.setCurrency(defaultCurrency);
    }

    final accountRows = await accounts.all();
    final categoryRows = await categories.all();
    accountCurrencies.clear();
    for (final account in accountRows) {
      accountCurrencies[account.id] = account.currencyCode;
    }
    rates
      ..clear()
      ..addAll(await exchange.cachedRates());

    final pendingGuestBackup = await settings.raw(
      SettingsKeys.pendingGuestBackup,
    );
    return OwnerChangeResult(
      accounts: accountRows,
      categories: categoryRows,
      resetCurrencyCode: resetCurrencyCode,
      pendingGuestBackup: userId == null ? pendingGuestBackup : null,
    );
  }
}
