class SettingsKeys {
  static const themeMode = 'theme_mode';
  static const currency = 'currency';
  static const notificationsEnabled = 'notifications_enabled';
  static const appLockEnabled = 'app_lock_enabled';
  static const lastSyncAt = 'last_sync_at';

  /// Set after the one-time full pull that recovers rows an older server
  /// trigger stamped with device time (see the 20261202 migration).
  static const fullRepullDone = 'full_repull_done_v1';

  /// When a sync pass started. The app and the background job share one
  /// database, so this keeps their passes from overlapping.
  static const syncLockedAt = 'sync_locked_at';
  static const deviceId = 'device_id';
  static const userId = 'user_id';

  /// Which account the rows currently stored on this device belong to.
  static const localDataOwner = 'local_data_owner';
  static const authMode = 'auth_mode';

  /// Set once the user has explicitly chosen sign-in, sign-up or guest mode.
  /// Absence means this is the first launch and the chooser must be shown.
  static const authChoiceMade = 'auth_choice_made';

  static const seeded = 'seeded_defaults';
  static const baseCurrency = 'base_currency';

  /// A currency chosen while offline that still needs uploading, plus the
  /// account that chose it (so another account never inherits the change).
  static const pendingCurrencyCode = 'pending_currency_code';
  static const pendingCurrencyOwner = 'pending_currency_owner';
  static const lastBudgetNotification = 'last_budget_notification';

  /// Crash-safe staging for guest rows captured before sign-in. It is removed
  /// when sign-in fails or the user chooses "Sync Now", and kept until the next
  /// sign-out when the user chooses "Not Now" (or the app is force-closed at
  /// the prompt).
  static const pendingGuestBackup = 'pending_guest_backup';
}
