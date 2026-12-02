import 'package:expense_manager/core/constants/accounts.dart';
import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/categories.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';

/// Guards the guest-to-cloud handoff. Guest rows stay local until the user
/// explicitly chooses **Sync Now**; the snapshot is persisted before sign-in.
class AppGuestHandoffService {
  AppGuestHandoffService({
    required this.settings,
    required this.transactions,
    required this.goals,
    required this.recurring,
    required this.db,
    required this.backup,
  });

  final SettingsRepository settings;
  final TransactionRepository transactions;
  final GoalRepository goals;
  final RecurringRepository recurring;
  final AppDatabase db;
  final BackupService backup;

  /// True only when rows owned by the local guest exist. Stale cloud rows left
  /// on the device after sign-out do not count as guest data.
  Future<bool> hasGuestData() async {
    if (await settings.userId() != null) return false;
    final owner = await settings.raw(SettingsKeys.localDataOwner);
    if (owner != null && owner != 'guest' && owner != localUserId) return false;
    if ((await transactions.allActive()).any((r) => r.userId == localUserId)) {
      return true;
    }
    if ((await goals.all()).any((r) => r.userId == localUserId)) return true;
    if ((await recurring.all()).any((r) => r.userId == localUserId)) {
      return true;
    }
    if ((await db.accountsDao.all()).any(
      (a) => a.userId == localUserId && !defaultAccountIds.contains(a.id),
    )) {
      return true;
    }
    if ((await db.categoriesDao.all()).any(
      (c) => c.userId == localUserId && !defaultCategoryIds.contains(c.id),
    )) {
      return true;
    }
    return false;
  }

  /// Persists the snapshot before sign-in clears local rows, so a force-close
  /// at the prompt is equivalent to choosing **Not Now**.
  Future<String?> captureGuestBackup() async {
    if (!await hasGuestData()) return null;
    final snapshot = await backup.exportJsonString();
    await settings.set(SettingsKeys.pendingGuestBackup, snapshot);
    return snapshot;
  }

  Future<void> discardCapturedBackup() =>
      settings.remove(SettingsKeys.pendingGuestBackup);

  /// Returns an error message when the import fails. The caller keeps the
  /// snapshot in its facade state so no guest data is lost.
  Future<String?> commitHandoff({
    required String snapshot,
    required bool syncNow,
    required Future<void> Function(String raw) importer,
  }) async {
    try {
      if (syncNow) {
        await importer(snapshot);
        await settings.remove(SettingsKeys.pendingGuestBackup);
      } else {
        await settings.set(SettingsKeys.pendingGuestBackup, snapshot);
      }
      return null;
    } catch (e) {
      await settings.set(SettingsKeys.pendingGuestBackup, snapshot);
      return e.toString();
    }
  }
}
