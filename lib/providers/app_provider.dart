import 'dart:async';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/data/models/account_summary.dart';
import 'package:expense_manager/providers/accounts_view_model.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/data/models/analytics_snapshot.dart';
import 'package:expense_manager/providers/backup_view_model.dart';
import 'package:expense_manager/core/services/backup_file_picker.dart';
import 'package:expense_manager/data/repositories/backup_service.dart';
import 'package:expense_manager/core/services/export_share_service.dart';
import 'package:expense_manager/providers/budgets_view_model.dart';
import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/snapshot_service.dart';
import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/data/repositories/goal_repository.dart';
import 'package:expense_manager/providers/goals_view_model.dart';
import 'package:expense_manager/data/repositories/recurring_repository.dart';
import 'package:expense_manager/providers/recurring_view_model.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/currency_preference_service.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';
import 'package:expense_manager/core/services/attachment_picker.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/providers/transactions_view_model.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/core/app_policies.dart';
import 'package:expense_manager/data/repositories/app_owner_service.dart';
import 'package:expense_manager/data/repositories/app_stream_bridge.dart';

/// App-wide session state and the place every repository and view model is
/// built.
///
/// Screens watch the feature view models exposed below ([accounts],
/// [transactions], ...). This class owns only what spans features: start-up,
/// live queries, the cross-feature refresh, which user owns the local data
/// (guest or signed in), and reads that combine several features.
class AppProvider extends ChangeNotifier {
  factory AppProvider(
    AppDatabase db,
    String deviceId, {
    CurrencyPreferenceService? currencyPreferences,
    AttachmentPicker? attachmentPicker,
    BackupFilePicker? backupFilePicker,
    ExportShareService? exportShare,
    TransactionRepository? transactionRepository,
  }) {
    final settings = SettingsRepository(db);
    final accounts = AccountRepository(db, deviceId);
    final categories = CategoryRepository(db, deviceId);
    final budgets = BudgetRepository(db, deviceId);
    final goals = GoalRepository(db, deviceId);
    final transactions =
        transactionRepository ?? TransactionRepository(db, deviceId);
    final recurring = RecurringRepository(db, deviceId);
    final exchange = ExchangeRateService(db);
    final backup = BackupService(db, deviceId);
    return AppProvider._(
      settings: settings,
      transactionRepository: transactions,
      owner: AppOwnerService(
        settings: settings,
        transactions: transactions,
        goals: goals,
        recurring: recurring,
        accounts: accounts,
        categories: categories,
        db: db,
        backup: backup,
        exchange: exchange,
      ),
      streams: AppStreamBridge(
        accounts: accounts,
        categories: categories,
        goals: goals,
        recurring: recurring,
        transactions: transactions,
        budgets: budgets,
        db: db,
      ),
      preferences: PreferencesViewModel(
        settings,
        exchange,
        currencyPreferences: currencyPreferences,
      ),
      accounts: AccountsViewModel(accounts, transactions),
      categories: CategoriesViewModel(categories),
      goals: GoalsViewModel(goals),
      budgets: BudgetsViewModel(budgets),
      recurring: RecurringViewModel(recurring, transactions),
      transactions: TransactionsViewModel(
        transactions,
        recurring,
        attachmentPicker ?? FilePickerAttachmentPicker(),
      ),
      snapshot: SnapshotViewModel(
        AppSnapshotService(transactions: transactions, budgets: budgets),
      ),
      backupBuilder: (filter) => BackupViewModel(
        backup,
        transactions,
        settings,
        exportShare ?? ExportShareService(),
        backupFilePicker ?? FilePickerBackupFilePicker(),
        filterSource: filter,
      ),
    );
  }

  AppProvider._({
    required this._settings,
    required this._transactionRepository,
    required this._owner,
    required this._streams,
    required this.preferences,
    required this.accounts,
    required this.categories,
    required this.goals,
    required this.budgets,
    required this.recurring,
    required this.transactions,
    required this.snapshot,
    required BackupViewModel Function(TransactionFilter Function() filter)
    backupBuilder,
  }) {
    backup = backupBuilder(() => transactions.filter);
    // A write in any feature can change totals, budgets and insights.
    preferences.onChanged = refreshAll;
    accounts.onChanged = refreshAll;
    categories.onChanged = refreshAll;
    goals.onChanged = refreshAll;
    budgets.onChanged = refreshAll;
    recurring.onChanged = refreshAll;
    transactions.onChanged = refreshAll;
    transactions.onFilterChanged = _listenToHistoryCount;
    backup.onAfterImport = _afterLocalDataReplaced;
  }

  final SettingsRepository _settings;
  final TransactionRepository _transactionRepository;
  final AppOwnerService _owner;
  final AppStreamBridge _streams;

  final PreferencesViewModel preferences;
  final AccountsViewModel accounts;
  final CategoriesViewModel categories;
  final GoalsViewModel goals;
  final BudgetsViewModel budgets;
  final RecurringViewModel recurring;
  final TransactionsViewModel transactions;
  late final BackupViewModel backup;
  final SnapshotViewModel snapshot;

  bool initialized = false;
  String? error;

  /// True while a guest snapshot is staged for the sign-in hand-off.
  bool hasCapturedGuestBackup = false;

  // ---------------------------------------------------------------------------
  // Start-up and refresh
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    if (initialized) return;
    try {
      await _owner.seedIfNeeded();
      await preferences.load();
      _listenToRepositories();
      // Live queries emit asynchronously; seed snapshots so the first
      // aggregation already knows every account's currency.
      await accounts.load();
      await categories.load();
      await accounts.reloadAccountCurrencies();
      await refreshAll();
      initialized = true;
    } catch (e) {
      error = e.toString();
    }
    notifyListeners();
  }

  /// Rebuilds every cross-feature aggregate from one bounded snapshot call.
  Future<void> refreshAll() async {
    if (preferences.exchangeRates.isEmpty) await preferences.loadCachedRates();
    final result = await snapshot.build(
      filter: transactions.filter,
      categories: categories.categories,
      currencyCode: preferences.currencyCode,
      exchangeRates: preferences.exchangeRates,
      accountCurrencies: accounts.accountCurrencies,
    );
    budgets
      ..categorySpend = result.categorySpend
      ..categoryBudgetLimits = result.categoryBudgetLimits
      ..budgetCents = result.budgetCents;
    transactions.historyCount = result.historyCount;
    snapshot.apply(result);
    await accounts.refreshSummaries();
  }

  /// Called by the sync engine after every pass. Reloading the screens resets
  /// the history list (and any swipe in progress), so it only happens when
  /// the pass brought in rows or this call seeded the defaults.
  Future<void> refreshAfterRemoteData({bool rowsChanged = true}) async {
    await _owner.queueDefaultsIfNeeded();
    final seeded = await _owner.seedIfNeeded(
      accountCurrencies: accounts.accountCurrencies,
      rates: preferences.exchangeRates,
    );
    if (rowsChanged || seeded) await _afterLocalDataReplaced();
  }

  /// After an import, restore or local reset every cached lookup is stale.
  Future<void> _afterLocalDataReplaced() async {
    await accounts.reloadAccountCurrencies();
    await preferences.loadCachedRates();
    await refreshAll();
  }

  void _listenToRepositories() {
    _streams.start(
      onAccounts: (rows) {
        accounts.accounts = rows;
        unawaited(accounts.refreshSummaries());
      },
      onCategories: (rows) {
        categories.categories = rows;
        unawaited(accounts.refreshSummaries());
      },
      onGoals: goals.replaceGoals,
      onRecurring: (rows) => recurring.recurringRules = rows,
      onRecent: (rows) => transactions.recent = rows,
      onBudget: (budget) => budgets.budgetCents = budget?.amountCents ?? 0,
    );
    _listenToHistoryCount();
  }

  /// Keeps the history header count right for direct repository writes
  /// without reopening a live query that returns transaction rows.
  void _listenToHistoryCount() {
    _streams.listenHistoryCount(
      transactions.filter,
      generation: transactions.historyGeneration,
      currentGeneration: () => transactions.historyGeneration,
      onCount: (count) {
        if (transactions.historyCount == count) return;
        transactions
          ..historyCount = count
          ..hasMoreHistory = count > transactions.historyLimit;
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Owner of the local data: guest or signed-in user
  // ---------------------------------------------------------------------------

  /// The local database belongs to one account at a time. [AppOwnerService]
  /// owns the clearing and watermark rules; this only applies the result.
  Future<void> assignCloudOwner(String? userId) async {
    final result = await _owner.assign(
      userId,
      accountCurrencies: accounts.accountCurrencies,
      rates: preferences.exchangeRates,
    );
    accounts.accounts = result.accounts;
    categories.categories = result.categories;
    if (result.resetCurrencyCode != null) {
      preferences.currencyCode = result.resetCurrencyCode!;
    }
    if (userId == null && result.pendingGuestBackup != null) {
      await backup.importJson(result.pendingGuestBackup!);
      await _settings.remove(SettingsKeys.pendingGuestBackup);
      hasCapturedGuestBackup = false;
    }
    await _afterLocalDataReplaced();
  }

  Future<bool> hasGuestData() => _owner.hasGuestData();

  Future<bool> captureGuestBackupForSignIn() async {
    final captured = await _owner.captureGuestBackup();
    hasCapturedGuestBackup = captured != null;
    return captured != null;
  }

  Future<void> discardCapturedGuestBackup() async {
    await _owner.discardCapturedBackup();
    hasCapturedGuestBackup = false;
  }

  Future<bool> completeGuestHandoff({required bool syncNow}) async {
    final staged = await _settings.raw(SettingsKeys.pendingGuestBackup);
    if (staged == null) {
      hasCapturedGuestBackup = false;
      return true;
    }
    final handoffError = await _owner.commitHandoff(
      snapshot: staged,
      syncNow: syncNow,
      importer: backup.importJson,
    );
    hasCapturedGuestBackup = handoffError != null;
    return handoffError == null;
  }

  // ---------------------------------------------------------------------------
  // Reads that combine several features
  // ---------------------------------------------------------------------------

  /// Converts [cents] held in [sourceCurrency] to the display currency.
  int inBase(int cents, String sourceCurrency) => AppPolicies.inBase(
    cents,
    sourceCurrency,
    preferences.currencyCode,
    preferences.exchangeRates,
  );

  /// Rows with amounts converted to the display currency.
  List<Transaction> inBaseTransactions(Iterable<Transaction> rows) =>
      AppPolicies.inBaseTransactions(
        rows,
        baseCurrency: preferences.currencyCode,
        accountCurrencies: accounts.accountCurrencies,
        rates: preferences.exchangeRates,
      );

  Future<AnalyticsSnapshot> loadAnalytics(AnalyticsRange range) async {
    final now = DateTime.now();
    final start = range.start(now);
    final rows = await _transactionRepository.allActive();
    return AppPolicies.analytics(
      rows: rows.where((tx) => !tx.occurredAt.isBefore(start)).toList(),
      range: range,
      now: now,
      baseCurrency: preferences.currencyCode,
      accountCurrencies: accounts.accountCurrencies,
      rates: preferences.exchangeRates,
    );
  }

  Future<List<AccountSummary>> loadAccountSummaries() async {
    await accounts.refreshSummaries();
    return List<AccountSummary>.from(accounts.accountSummaries);
  }

  @override
  void dispose() {
    _streams.dispose();
    super.dispose();
  }
}
