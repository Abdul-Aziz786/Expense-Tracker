import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';

/// Clears every local row when the device changes account ownership. Defaults
/// are re-seeded only after the first cloud pull, so an existing owner adopts
/// their cloud rows instead of duplicating them.
class AppOwnerCleanupService {
  AppOwnerCleanupService({
    required this.settings,
    required this.db,
    required this.accounts,
    required this.categories,
    required this.exchange,
    required this.seed,
  });

  final SettingsRepository settings;
  final AppDatabase db;
  final AccountRepository accounts;
  final CategoryRepository categories;
  final ExchangeRateService exchange;
  final Future<void> Function() seed;

  Future<void> clear() async {
    const tables = [
      'transactions',
      'accounts',
      'categories',
      'budgets',
      'category_budgets',
      'goals',
      'recurring_rules',
      'sync_queue',
      'exchange_rates',
    ];
    await db.transaction(() async {
      for (final table in tables) {
        await db.customStatement('DELETE FROM $table');
      }
      await db.settingsDao.remove(SettingsKeys.seeded);
      await db.settingsDao.remove(SettingsKeys.lastSyncAt);
    });
    await seed();
  }

  /// Restores outbox entries for seeded defaults that were queued for a new
  /// cloud owner but lost before the first push (e.g. an interrupted refresh).
  /// Only rows already marked `pendingCreate` are restored, so later syncs
  /// never re-upload synced defaults.
  Future<void> queueDefaultsIfNeeded() async {
    final userId = await settings.userId();
    if (userId == null) return;
    final queued = {
      for (final item in await db.syncQueueDao.all())
        if (item.entity == 'accounts' || item.entity == 'categories')
          '${item.entity}:${item.entityId}',
    };
    for (final account in await accounts.all()) {
      final key = 'accounts:${account.id}';
      if (account.syncStatus == SyncStatus.pendingCreate.name &&
          !queued.contains(key)) {
        await db.syncQueueDao.enqueue(
          entity: 'accounts',
          entityId: account.id,
          operation: 'create',
        );
      }
    }
    for (final category in await categories.all()) {
      final key = 'categories:${category.id}';
      if (category.syncStatus == SyncStatus.pendingCreate.name &&
          !queued.contains(key)) {
        await db.syncQueueDao.enqueue(
          entity: 'categories',
          entityId: category.id,
          operation: 'create',
        );
      }
    }
  }
}
