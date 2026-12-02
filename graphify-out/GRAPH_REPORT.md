# Graph Report - Expense Tracker  (2026-12-02)

## Corpus Check
- 319 files · ~297,511 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 21 file(s) not represented in the graph (top: .xml 11, (none) 5, .properties 2)

## Summary
- 4193 nodes · 6119 edges · 922 communities (172 shown, 750 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `4a4775c5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- app_database.dart
- transactions_dao.dart
- goals_table.dart
- dependencies
- filters_theme_budget_widget_test.dart
- integration_helpers.dart
- app_owner_service.dart
- transactions_view_model.dart
- utils.dart
- app_stream_bridge.dart
- flows.js
- transaction_query.dart
- recurring_view_model.dart
- DataClass
- sync_engine_test.dart
- @DriftAccessor
- package:expense_manager/core/utils.dart
- package.json
- with
- 20261125000000_initial_schema.sql
- sync_service.dart
- package:provider/provider.dart
- reset_test_user.py
- summary_card.dart
- notification_service.dart
- app_provider.dart
- app_lock_view_model.dart
- app_services.dart
- sync_record.dart
- lottie_splash.dart
- settings_keys.dart
- StatelessWidget
- currency_preference_service.dart
- supabase_data_source.dart
- auth_screen.dart
- Table
- package:expense_manager/providers/sync_view_model.dart
- export_file_writer.dart
- chart_styles.dart
- analysis_options.yaml
- MainActivity.kt
- accounts_dao.dart
- .agents/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py
- recurring_rule_editor.dart
- categories.dart
- dev_dependencies
- backup_service.dart
- package:expense_manager/data/local/app_database.dart
- secure_key_store.dart
- repository_behavior_test.dart
- backup_roundtrip_test.dart
- transaction_form_body.dart
- package:expense_manager/core/formatters.dart
- devtools_options.yaml
- sync_view_model.dart
- supabase_data_source.dart
- transaction_form_screen.dart
- transaction_repository.dart
- dashboard_income_expense_chart.dart
- analytics_screen.dart
- CategoriesViewModel
- accounts_table.dart
- auth_view_model.dart
- currency_preference_test.dart
- recurring_rule_form_fields.dart
- Set
- architecture_boundary_test.dart
- .claude/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py
- transaction_input.dart
- app.dart
- currencies.dart
- static const
- app_dialog.dart
- analytics_view_model.dart
- goals_dao.dart
- app_lock_widget_test.dart
- CategoriesViewModel
- transaction_list_screen.dart
- export_provider_test.dart
- budget_summary_card.dart
- goal_editor_sheet.dart
- _
- dart:io
- package:expense_manager/core/focus_utils.dart
- analytics_trend_card.dart
- transaction_entity.dart
- settings_repository.dart
- theme.dart
- settings_screen.dart
- budgets_view_model.dart
- package:expense_manager/data/local/app_database.dart
- snapshot_view_model.dart
- _
- recurring_input.dart
- conflict_resolver.dart
- recurring_repository.dart
- transaction_history_section.dart
- enums.dart
- backup_view_model.dart
- history_paging_controller.dart
- transaction_filters_bar.dart
- app_bottom_bar.dart
- preferences_view_model.dart
- auth_dialogs.dart
- categories_dao.dart
- export_result.dart
- dashboard_data_widget_test.dart
- export_ready_sheet.dart
- transaction_draft.dart
- account_repository.dart
- snapshot_service.dart
- account_editor_form.dart
- filter_sheet.dart
- category_editor_form.dart
- analytics_service.dart
- category_budget_tile.dart
- List
- goal_editor_form_fields.dart
- package:flutter_test/flutter_test.dart
- formatters.dart
- accounts_view_model.dart
- AppDatabase
- analytics_series_selector.dart
- app_guest_handoff_service.dart
- goals_screen.dart
- transaction_search_field.dart
- app_dialog_actions.dart
- secure_key_store_test.dart
- package:expense_manager/core/constants/enums.dart
- budget_service.dart
- sync_queue_dao.dart
- budgets_dao.dart
- settings_dao.dart
- recurring_rules_table.dart
- goal_repository.dart
- analytics_category_card.dart
- exchange_rates_dao.dart
- export_share_service.dart
- recurring_dao.dart
- transactions_table.dart
- transaction_history_item.dart
- State
- pie_legend.dart
- sync_columns.dart
- sync_queue_table.dart
- analytics_chart_data.dart
- goal_card.dart
- goals_table.dart
- accounts.dart
- categories_table.dart
- account_tile.dart
- int?
- transaction_form_provider_test.dart
- type_chip.dart
- analytics_snapshot.dart
- export_ready_sheet_test.dart
- release.sh
- transaction_list_app_bar.dart
- history_item_projector.dart
- json
- category_account_total.dart
- guest_handoff.dart
- analytics_pie_chart.dart
- dashboard_summary_cards.dart
- goal_progress.dart
- database_migration_test.dart
- dashboard_budget_card.dart
- offline_sync_test.dart
- analytics_summary_cards.dart
- appium
- account_type_total.dart
- attachment_picker.dart
- transactions_dao.g.dart
- analytics_content.dart
- VoidCallback?
- transaction_attachment_field.dart

## God Nodes (most connected - your core abstractions)
1. `StatelessWidget` - 90 edges
2. `AppDatabase` - 42 edges
3. `byLabel()` - 38 edges
4. `_` - 31 edges
5. `dependencies` - 27 edges
6. `Ui` - 25 edges
7. `goTo()` - 25 edges
8. `TransactionsViewModel` - 24 edges
9. `AuthViewModel` - 23 edges
10. `CategoriesViewModel` - 23 edges

## Surprising Connections (you probably didn't know these)
- `V1AppDatabase` --inherits--> `AppDatabase`  [EXTRACTED]
  test/database_migration_test.dart → lib/data/local/app_database.dart
- `_SuccessfulSignInAuth` --inherits--> `AuthViewModel`  [EXTRACTED]
  test/auth_handoff_command_test.dart → lib/providers/auth_view_model.dart
- `_OfflineRevokeRemote` --inherits--> `SupabaseDataSource`  [EXTRACTED]
  test/auth_sign_out_test.dart → lib/data/remote/supabase_data_source.dart
- `FakeSupabaseDataSource` --inherits--> `SupabaseDataSource`  [EXTRACTED]
  test/sync_engine_test.dart → lib/data/remote/supabase_data_source.dart
- `TransactionInput` --configures--> `freezed`  [EXTRACTED]
  lib/data/models/transaction_input.dart → pubspec.yaml

## Import Cycles
- None detected.

## Communities (922 total, 750 thin omitted)

### Community 0 - "app_database.dart"
Cohesion: 0.03
Nodes (121): migration, open, schemaVersion, _, accountId, _accountIdMeta, accountsDao, actualTableName (+113 more)

### Community 2 - "transactions_dao.dart"
Cohesion: 0.06
Nodes (27): accounts, add, allActive, allMatching, between, categories, condition, count (+19 more)

### Community 3 - "goals_table.dart"
Cohesion: 0.20
Nodes (7): amountCents, monthKey, primaryKey, amountCents, categoryId, monthKey, primaryKey

### Community 4 - "dependencies"
Cohesion: 0.05
Nodes (41): dependencies, connectivity_plus, crypto, csv, cupertino_icons, drift, drift_flutter, file_picker (+33 more)

### Community 5 - "filters_theme_budget_widget_test.dart"
Cohesion: 0.06
Nodes (18): createState, _destinations, _index, _screens, _Harness, inSheet, main, seedTransaction (+10 more)

### Community 6 - "integration_helpers.dart"
Cohesion: 0.04
Nodes (43): accounts, app, applyIntegrationDatabaseKey, auth, buildApp, bytes, categories, cipher (+35 more)

### Community 7 - "app_owner_service.dart"
Cohesion: 0.09
Nodes (19): accounts, AppOwnerService, assign, backup, captureGuestBackup, categories, cleanup, commitHandoff (+11 more)

### Community 9 - "transactions_view_model.dart"
Cohesion: 0.07
Nodes (26): addTransaction, _attachmentPicker, _changed, deleteTransaction, fetchHistoryPage, _filter, filterFromInputs, _hasMoreHistory (+18 more)

### Community 10 - "utils.dart"
Cohesion: 0.12
Nodes (13): addMonths, AppUtils, clampInt, daysInMonth, decodeMap, endOfMonth, monthKey, newId (+5 more)

### Community 11 - "app_stream_bridge.dart"
Cohesion: 0.10
Nodes (16): accounts, AppStreamBridge, budgets, categories, db, dispose, goals, _historyCountSubscription (+8 more)

### Community 13 - "flows.js"
Cohesion: 0.06
Nodes (79): openBudgets(), setNetwork(), isSelected(), listExports(), newExport(), readExport(), appLockSwitch, cancelSystemPrompt() (+71 more)

### Community 14 - "transaction_query.dart"
Cohesion: 0.09
Nodes (20): accountId, accountIds, amountCents, amountLowToHigh, categoryId, categoryIds, copyWith, from (+12 more)

### Community 15 - "recurring_view_model.dart"
Cohesion: 0.08
Nodes (21): RecurringRepository, _categories, categoryName, _changed, expenseCategories, historyCategoryLabels, incomeCategories, load (+13 more)

### Community 16 - "DataClass"
Cohesion: 0.16
Nodes (20): Account, AccountsCompanion, Budget, BudgetsCompanion, CategoriesCompanion, Category, CategoryBudget, CategoryBudgetsCompanion (+12 more)

### Community 17 - "sync_engine_test.dart"
Cohesion: 0.06
Nodes (35): SyncEngine, accountId, accounts, categories, categoryId, channel, cloudRow, cloudRows (+27 more)

### Community 18 - "@DriftAccessor"
Cohesion: 0.14
Nodes (9): AccountsDao, BudgetsDao, CategoriesDao, ExchangeRatesDao, GoalsDao, RecurringDao, SettingsDao, SyncQueueDao (+1 more)

### Community 19 - "package:expense_manager/core/utils.dart"
Cohesion: 0.07
Nodes (25): allCategoryBudgets, amountFor, BudgetRepository, db, deviceId, month, setCategoryBudget, setMonth (+17 more)

### Community 20 - "package.json"
Cohesion: 0.11
Nodes (20): description, devDependencies, appium@^4.0.2, mocha@^12.0.3, webdriverio@^10.1.0, engines, node, name (+12 more)

### Community 22 - "with"
Cohesion: 0.06
Nodes (36): name, needs, runs-on, steps, timeout-minutes, concurrency, cancel-in-progress, group (+28 more)

### Community 23 - "20261125000000_initial_schema.sql"
Cohesion: 0.13
Nodes (21): accounts_user_updated_idx, budgets_user_month_idx, budgets_user_updated_idx, categories_user_updated_idx, category_budgets_user_month_idx, category_budgets_user_updated_idx, goals_user_updated_idx, public.accounts (+13 more)

### Community 24 - "sync_service.dart"
Cohesion: 0.09
Nodes (22): conflicts, db, error, _findById, lockTimeout, _mergeRevisions, _normalize, normalizeWire (+14 more)

### Community 25 - "package:provider/provider.dart"
Cohesion: 0.12
Nodes (12): appStateProviders, main, app, db, main, openEditor, setup, teardown (+4 more)

### Community 26 - "reset_test_user.py"
Cohesion: 0.10
Nodes (16): account_id(), build_rows(), category_id(), chunks(), generated_transaction_specs(), iso(), load_env(), main() (+8 more)

### Community 27 - "summary_card.dart"
Cohesion: 0.18
Nodes (10): build, cards, color, icon, onTap, subtitle, SummaryCard, SummaryCardGrid (+2 more)

### Community 28 - "notification_service.dart"
Cohesion: 0.14
Nodes (10): _channel, checkBudget, _details, initialize, _initialized, NotificationService, _plugin, scheduleRecurringReminder (+2 more)

### Community 29 - "app_provider.dart"
Cohesion: 0.06
Nodes (32): accounts, _afterLocalDataReplaced, assignCloudOwner, backup, budgets, captureGuestBackupForSignIn, categories, completeGuestHandoff (+24 more)

### Community 31 - "app_lock_view_model.dart"
Cohesion: 0.10
Nodes (19): _authenticate, authTimeout, _checkDeviceSupport, deviceAuthAvailable, enabled, _enableReason, error, _fail (+11 more)

### Community 32 - "app_services.dart"
Cohesion: 0.11
Nodes (14): app, AppServices, auth, _connectCloud, createAppServices, db, deviceId, initialize (+6 more)

### Community 33 - "sync_record.dart"
Cohesion: 0.06
Nodes (33): accountFields, baseSnapshot, baseUpdatedAt, budgetFields, categoryBudgetFields, categoryFields, copyWith, createdAt (+25 more)

### Community 38 - "lottie_splash.dart"
Cohesion: 0.11
Nodes (14): _animationExtent, _asset, build, child, _controller, createState, dispose, duration (+6 more)

### Community 40 - "settings_keys.dart"
Cohesion: 0.10
Nodes (19): appLockEnabled, authChoiceMade, authMode, baseCurrency, currency, deviceId, fullRepullDone, lastBudgetNotification (+11 more)

### Community 41 - "StatelessWidget"
Cohesion: 0.06
Nodes (27): AuthGuestButton, AuthModeToggle, AuthSubmitButton, build, busy, enabled, onPressed, onToggle (+19 more)

### Community 43 - "currency_preference_service.dart"
Cohesion: 0.15
Nodes (11): canSync, _clearPending, CurrencyPreferenceService, _lastOperation, mirror, _mirror, pull, _pull (+3 more)

### Community 45 - "supabase_data_source.dart"
Cohesion: 0.10
Nodes (13): SyncReport, auth, client, main, MockGoTrueClient, MockSupabaseClient, remote, user (+5 more)

### Community 46 - "auth_screen.dart"
Cohesion: 0.06
Nodes (33): initState, args, AuthScreen, AuthScreenArgs, _AuthScreenState, build, createState, dispose (+25 more)

### Community 52 - "Table"
Cohesion: 0.36
Nodes (8): Accounts, Budgets, Categories, CategoryBudgets, Goals, RecurringRules, SyncColumns, Transactions

### Community 56 - "package:expense_manager/providers/sync_view_model.dart"
Cohesion: 0.20
Nodes (6): AppLifecycleCoordinator, didChangeAppLifecycleState, dispose, initialize, _lock, _sync

### Community 58 - "export_file_writer.dart"
Cohesion: 0.18
Nodes (10): AndroidDownloadsExportFileWriter, _channel, DocumentsExportFileWriter, ExportFileWriter, file, locationLabel, partial, _saveToDownloads (+2 more)

### Community 60 - "chart_styles.dart"
Cohesion: 0.15
Nodes (10): border, ChartStyles, color, gradient, grid, gridInterval, palette, tooltipPadding (+2 more)

### Community 61 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 64 - "accounts_dao.dart"
Cohesion: 0.21
Nodes (8): all, allIncludingDeleted, findById, upsert, watchAll, _, AccountsDaoManager, managers

### Community 67 - ".agents/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py"
Cohesion: 0.20
Nodes (15): deep_link_command(), lifecycle_command(), main(), MatrixError, normalize_lifecycle_result(), normalize_preflight_result(), parse_args(), preflight_commands() (+7 more)

### Community 71 - "recurring_rule_editor.dart"
Cohesion: 0.07
Nodes (26): build, _generateDue, RecurringScreen, _accountId, _amount, _categoryId, context, createState (+18 more)

### Community 72 - "categories.dart"
Cohesion: 0.18
Nodes (10): colorValue, DefaultCategory, defaultCategoryIdFor, defaultCategoryIds, defaultCategoryIdsFor, defaultExpenseCategories, defaultIncomeCategories, iconName (+2 more)

### Community 73 - "dev_dependencies"
Cohesion: 0.20
Nodes (10): dev_dependencies, build_runner, drift_dev, flutter_lints, flutter_test, freezed, integration_test, mocktail (+2 more)

### Community 76 - "backup_service.dart"
Cohesion: 0.10
Nodes (17): BackupService, db, deviceId, entity, exportCsv, exportCsvEntities, exportJson, exportJsonString (+9 more)

### Community 77 - "package:expense_manager/data/local/app_database.dart"
Cohesion: 0.12
Nodes (13): account, AccountSummary, balanceCents, fromTotals, category, CategoryBudgetProgress, limitCents, spentCents (+5 more)

### Community 80 - "secure_key_store.dart"
Cohesion: 0.13
Nodes (12): clearDatabaseKey, databaseKey, databaseKeyName, delete, FlutterSecureKeyValueStore, read, SecureKeyStore, SecureKeyValueStore (+4 more)

### Community 83 - "repository_behavior_test.dart"
Cohesion: 0.05
Nodes (45): TransactionSort, CategoryRepository, TransactionRepository, build, FilterSortField, onChanged, value, accounts (+37 more)

### Community 84 - "backup_roundtrip_test.dart"
Cohesion: 0.11
Nodes (16): accountId, accounts, backup, budgets, categories, categoryId, db, goals (+8 more)

### Community 90 - "transaction_form_body.dart"
Cohesion: 0.05
Nodes (32): accountId, accounts, amountController, attachmentName, build, categories, categoryId, currencyCode (+24 more)

### Community 95 - "package:expense_manager/core/formatters.dart"
Cohesion: 0.07
Nodes (23): AccountBalanceCard, balanceCents, build, currencyCode, build, currencyCode, label, PieCenter (+15 more)

### Community 97 - "devtools_options.yaml"
Cohesion: 0.29
Nodes (6): description, documentation, extensions, drift, get_it, provider

### Community 99 - "sync_view_model.dart"
Cohesion: 0.07
Nodes (27): _connectivitySubscription, db, dispose, _disposed, engine, error, _finishRun, initialize (+19 more)

### Community 100 - "supabase_data_source.dart"
Cohesion: 0.12
Nodes (15): client, currentUser, currentUserId, fetchCurrencyPreference, fetchSince, isSignedIn, pageSize, signIn (+7 more)

### Community 106 - "transaction_form_screen.dart"
Cohesion: 0.08
Nodes (26): build, _apply, initState, _accountId, _amount, _attachmentPath, build, _categoryId (+18 more)

### Community 107 - "transaction_repository.dart"
Cohesion: 0.08
Nodes (22): add, allActive, allMatching, _buildSearch, count, db, deviceId, exportJson (+14 more)

### Community 108 - "dashboard_income_expense_chart.dart"
Cohesion: 0.14
Nodes (10): build, createState, currency, DashboardIncomeExpenseChart, _DashboardIncomeExpenseChartState, monthExpense, monthIncome, _onBarTouch (+2 more)

### Community 110 - "analytics_screen.dart"
Cohesion: 0.15
Nodes (16): createState, build, _controller, dispose, build, onSelected, selected, build (+8 more)

### Community 112 - "CategoriesViewModel"
Cohesion: 0.16
Nodes (8): AccountsScreen, build, _showEditor, build, TransactionListScreen, _withSearch, AccountsViewModel, PreferencesViewModel

### Community 114 - "accounts_table.dart"
Cohesion: 0.22
Nodes (7): colorValue, currencyCode, isDefault, name, note, primaryKey, type

### Community 117 - "auth_view_model.dart"
Cohesion: 0.06
Nodes (30): AuthState, busy, chooseGuest, cloudAvailable, email, error, friendlyAuthError, message (+22 more)

### Community 119 - "currency_preference_test.dart"
Cohesion: 0.13
Nodes (13): CurrencyPreferenceRemote, currentUserId, failRead, failWrite, FakeCurrencyRemote, fetchCurrencyPreference, harness, isSignedIn (+5 more)

### Community 120 - "recurring_rule_form_fields.dart"
Cohesion: 0.10
Nodes (20): accountId, accounts, amountController, build, categories, categoryId, currencyCode, errorText (+12 more)

### Community 121 - "Set"
Cohesion: 0.15
Nodes (9): currencyCode, ExchangeRates, fetchedAt, primaryKey, rateToBase, key, primaryKey, Settings (+1 more)

### Community 124 - "architecture_boundary_test.dart"
Cohesion: 0.20
Nodes (7): _dartFilesUnder, data, directory, main, providers, views, _violations

### Community 125 - ".claude/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py"
Cohesion: 0.27
Nodes (10): deep_link_command(), lifecycle_command(), normalize_lifecycle_result(), normalize_preflight_result(), preflight_commands(), redact(), run_matrix(), run_step() (+2 more)

### Community 126 - "transaction_input.dart"
Cohesion: 0.19
Nodes (18): TransactionInput, _, _TransactionInput, _, toMap, amountCents, class, hash (+10 more)

### Community 147 - "app.dart"
Cohesion: 0.33
Nodes (5): backupVersion, budgetWarningThresholds, exportFolderName, historyPageSize, localUserId

### Community 153 - "static const"
Cohesion: 0.29
Nodes (4): AppConfig, cloudConfigured, supabaseAnonKey, supabaseUrl

### Community 155 - "app_dialog.dart"
Cohesion: 0.11
Nodes (15): AppAlertDialog, AppDialogTone, _AppDialogToneX, barrierDismissible, build, cancelLabel, confirmLabel, content (+7 more)

### Community 157 - "analytics_view_model.dart"
Cohesion: 0.10
Nodes (17): AnalyticsViewModel, _app, dispose, _future, _load, _loadedRevision, _onAppDataChanged, _range (+9 more)

### Community 158 - "goals_dao.dart"
Cohesion: 0.24
Nodes (6): all, upsert, watchAll, _, GoalsDaoManager, managers

### Community 159 - "app_lock_widget_test.dart"
Cohesion: 0.07
Nodes (27): _authenticate, build, _busy, createState, initState, LockScreen, _LockScreenState, app (+19 more)

### Community 162 - "CategoriesViewModel"
Cohesion: 0.20
Nodes (8): build, CategoriesScreen, _showEditor, build, _categoriesOf, build, _load, CategoriesViewModel

### Community 164 - "transaction_list_screen.dart"
Cohesion: 0.21
Nodes (11): BackupScreen, _BackupScreenState, build, _busy, createState, _exportCsv, _exportJson, _importJson (+3 more)

### Community 167 - "export_provider_test.dart"
Cohesion: 0.10
Nodes (15): app, captured, contents, db, main, path, picker, pickJsonPath (+7 more)

### Community 168 - "budget_summary_card.dart"
Cohesion: 0.18
Nodes (9): amountText, BudgetSummaryCard, build, currencyCode, isOverBudget, progressFraction, summaryText, title (+1 more)

### Community 170 - "goal_editor_sheet.dart"
Cohesion: 0.08
Nodes (21): build, context, createState, currencyCode, dispose, goal, _GoalEditorSheet, _GoalEditorSheetState (+13 more)

### Community 171 - "_"
Cohesion: 0.25
Nodes (8): _, centsOrZero, displayText, MoneyInput, optionalCents, parseCents, tryParseCents, validate

### Community 172 - "dart:io"
Cohesion: 0.33
Nodes (5): BackupFilePicker, FilePickerBackupFilePicker, pickJsonPath, read, _FakeBackupFilePicker

### Community 175 - "package:expense_manager/core/focus_utils.dart"
Cohesion: 0.05
Nodes (32): categoryIcons, iconForName, of, unfocusOnTapOutside, AuthEmailField, AuthPasswordField, build, controller (+24 more)

### Community 182 - "analytics_trend_card.dart"
Cohesion: 0.12
Nodes (15): build, currencyCode, expenseColor, gridStep, incomeColor, labelEvery, maxY, onToggleExpense (+7 more)

### Community 183 - "transaction_entity.dart"
Cohesion: 0.20
Nodes (17): TransactionEntity, _TransactionEntity, fromRow, _, class, hash, id, identical (+9 more)

### Community 187 - "settings_repository.dart"
Cohesion: 0.11
Nodes (18): authMode, boolean, currency, db, integer, lastSyncAt, raw, remove (+10 more)

### Community 188 - "theme.dart"
Cohesion: 0.14
Nodes (12): AppTheme, _build, dark, fromWire, icon, label, light, seed (+4 more)

### Community 191 - "settings_screen.dart"
Cohesion: 0.07
Nodes (42): _confirmReset, build, build, build, build, build, build, appLockEnabled (+34 more)

### Community 192 - "budgets_view_model.dart"
Cohesion: 0.11
Nodes (15): amountText, _budgetCents, categoryAmountText, _categoryBudgetLimits, _categorySpend, _changed, progress, _repository (+7 more)

### Community 195 - "package:expense_manager/data/local/app_database.dart"
Cohesion: 0.09
Nodes (17): build, detail, icon, Insight, InsightsService, title, baseOf, db (+9 more)

### Community 198 - "snapshot_view_model.dart"
Cohesion: 0.14
Nodes (11): _allTotals, apply, balanceCents, build, _currentMonth, _dataRevision, _insights, monthExpense (+3 more)

### Community 199 - "_"
Cohesion: 0.11
Nodes (18): _, accountName, analytics, AppPolicies, budgetAmountText, budgetWarning, categoriesOfType, categoryBudgetAmountText (+10 more)

### Community 201 - "recurring_input.dart"
Cohesion: 0.20
Nodes (16): RecurringInput, _RecurringInput, _, class, hash, identical, name, null (+8 more)

### Community 202 - "conflict_resolver.dart"
Cohesion: 0.11
Nodes (17): changedAt, changedFields, conflictingFields, ConflictOutcome, ConflictResolver, deviceId, encodeRevisions, FieldRevision (+9 more)

### Community 203 - "recurring_repository.dart"
Cohesion: 0.12
Nodes (15): add, advance, all, db, delete, deviceId, find, generateDue (+7 more)

### Community 204 - "transaction_history_section.dart"
Cohesion: 0.13
Nodes (14): accountNames, build, categoryLabels, _controller, createState, dataRevision, didUpdateWidget, dispose (+6 more)

### Community 206 - "enums.dart"
Cohesion: 0.16
Nodes (13): AccountType, AccountTypeX, failed, fromWire, isPending, label, Recurrence, RecurrenceX (+5 more)

### Community 208 - "backup_view_model.dart"
Cohesion: 0.12
Nodes (16): _backup, clearLocalData, exportCsv, exportCsvWithCount, exportJson, exportJsonWithCounts, importJson, _picker (+8 more)

### Community 209 - "history_paging_controller.dart"
Cohesion: 0.08
Nodes (20): build, HistoryListView, onFetchNextPage, state, dismiss, _dismissedIds, dispose, _disposed (+12 more)

### Community 212 - "transaction_filters_bar.dart"
Cohesion: 0.25
Nodes (7): TransactionFilter, build, filter, filterCount, onOpenFilters, onSearchChanged, TransactionFiltersBar

### Community 216 - "app_bottom_bar.dart"
Cohesion: 0.12
Nodes (11): AppBottomBar, build, destinations, onAdd, onDestinationSelected, selectedIndex, BottomNavItem, build (+3 more)

### Community 217 - "preferences_view_model.dart"
Cohesion: 0.10
Nodes (18): baseCurrency, _changed, _cloudCurrency, _currencyCode, _exchangeRates, load, loadCachedRates, normalizeCurrencyCode (+10 more)

### Community 230 - "auth_dialogs.dart"
Cohesion: 0.14
Nodes (10): guest, of, openAuthScreen, showFirstRunCloudDialog, showFirstRunGuestDialog, showGuestToCloudWarningDialog, showPostSignInSyncDialog, controller (+2 more)

### Community 232 - "categories_dao.dart"
Cohesion: 0.24
Nodes (7): all, findById, upsert, watchAll, _, CategoriesDaoManager, managers

### Community 234 - "export_result.dart"
Cohesion: 0.13
Nodes (14): byteCount, content, contentsLabel, CsvExport, exportCountLabel, ExportKind, file, fileName (+6 more)

### Community 235 - "dashboard_data_widget_test.dart"
Cohesion: 0.06
Nodes (21): TransactionHistoryItem, accountById, build, categoryById, currency, DashboardRecentTransactions, onSeeAll, recentRows (+13 more)

### Community 237 - "export_ready_sheet.dart"
Cohesion: 0.14
Nodes (10): ExportResult, build, ExportReadySheet, presentExportResult, result, showExportReadySheet, build, ExportReadyContent (+2 more)

### Community 238 - "transaction_draft.dart"
Cohesion: 0.13
Nodes (14): accountId, amountText, attachmentPath, categoryId, copyWith, date, frequency, hour (+6 more)

### Community 239 - "account_repository.dart"
Cohesion: 0.09
Nodes (19): AccountRepository, add, all, allIncludingDeleted, db, _defaultFields, delete, deviceId (+11 more)

### Community 240 - "snapshot_service.dart"
Cohesion: 0.13
Nodes (14): allTotals, AppSnapshotResult, AppSnapshotService, budgetCents, budgets, build, categoryBudgetLimits, categorySpend (+6 more)

### Community 241 - "account_editor_form.dart"
Cohesion: 0.13
Nodes (14): AccountEditorForm, build, currency, isDefault, nameController, noteController, onCurrencyChanged, onDefaultChanged (+6 more)

### Community 242 - "filter_sheet.dart"
Cohesion: 0.10
Nodes (11): _accountId, _categoryId, createState, dispose, initial, _max, _min, _pickRange (+3 more)

### Community 245 - "category_editor_form.dart"
Cohesion: 0.13
Nodes (14): archived, build, CategoryEditorForm, colorValue, iconName, nameController, onArchivedChanged, onColorSelected (+6 more)

### Community 246 - "analytics_service.dart"
Cohesion: 0.15
Nodes (12): AnalyticsRange, AnalyticsRangeX, AnalyticsService, balance, expense, income, label, percentOf (+4 more)

### Community 250 - "category_budget_tile.dart"
Cohesion: 0.07
Nodes (25): build, category, CategoryBudgetTile, currencyCode, fraction, limitCents, onEdit, spentCents (+17 more)

### Community 256 - "List"
Cohesion: 0.05
Nodes (34): accounts, categories, OwnerChangeResult, pendingGuestBackup, resetCurrencyCode, hasMore, HistoryPage, items (+26 more)

### Community 258 - "goal_editor_form_fields.dart"
Cohesion: 0.14
Nodes (13): build, currencyCode, goal, GoalEditorFormFields, goalIcons, iconName, nameController, onIconChanged (+5 more)

### Community 259 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.08
Nodes (16): _host, main, main, main, signOut, main, setup, wrap (+8 more)

### Community 265 - "formatters.dart"
Cohesion: 0.15
Nodes (10): AppFormatters, compactMoney, date, dateAndTime, dateShort, money, month, percent (+2 more)

### Community 266 - "accounts_view_model.dart"
Cohesion: 0.12
Nodes (15): _accountCurrencies, accountCurrency, accountName, _accounts, _accountSummaries, _changed, defaultAccountId, deleteAccount (+7 more)

### Community 268 - "AppDatabase"
Cohesion: 0.09
Nodes (18): AppDatabase, accounts, AppOwnerCleanupService, categories, clear, db, exchange, queueDefaultsIfNeeded (+10 more)

### Community 269 - "analytics_series_selector.dart"
Cohesion: 0.14
Nodes (13): build, color, expenseColor, incomeColor, label, onToggleExpense, onToggleIncome, selected (+5 more)

### Community 270 - "app_guest_handoff_service.dart"
Cohesion: 0.15
Nodes (11): AppGuestHandoffService, backup, captureGuestBackup, commitHandoff, db, discardCapturedBackup, goals, hasGuestData (+3 more)

### Community 271 - "goals_screen.dart"
Cohesion: 0.20
Nodes (4): build, GoalsScreen, GoalsViewModel, main

### Community 274 - "transaction_search_field.dart"
Cohesion: 0.15
Nodes (10): build, _controller, createState, _debounce, didUpdateWidget, dispose, initState, onChanged (+2 more)

### Community 275 - "app_dialog_actions.dart"
Cohesion: 0.05
Nodes (34): build, ExportDetailRow, icon, label, value, AppDialogActions, build, cancelLabel (+26 more)

### Community 276 - "secure_key_store_test.dart"
Cohesion: 0.29
Nodes (5): delete, main, read, values, write

### Community 277 - "package:expense_manager/core/constants/enums.dart"
Cohesion: 0.08
Nodes (20): BackupValidator, validate, build, onChanged, TransactionTypeSelector, value, amountCents, categoryId (+12 more)

### Community 290 - "budget_service.dart"
Cohesion: 0.17
Nodes (11): BudgetService, hasBudget, isOverBudget, limitCents, remainingCents, shouldNotify, snapshot, spentCents (+3 more)

### Community 292 - "sync_queue_dao.dart"
Cohesion: 0.18
Nodes (10): all, clear, dequeue, dequeueEntity, enqueue, recordFailure, watchCount, _ (+2 more)

### Community 293 - "budgets_dao.dart"
Cohesion: 0.19
Nodes (8): allCategoryBudgetRows, month, upsertBudget, upsertCategoryBudget, watchMonth, _, BudgetsDaoManager, managers

### Community 298 - "settings_dao.dart"
Cohesion: 0.21
Nodes (8): allValues, clear, remove, setValue, value, _, managers, SettingsDaoManager

### Community 325 - "recurring_rules_table.dart"
Cohesion: 0.17
Nodes (11): accountId, amountCents, categoryId, frequency, isActive, lastCreatedAt, name, nextRunDate (+3 more)

### Community 330 - "goal_repository.dart"
Cohesion: 0.07
Nodes (25): add, addContribution, all, contribute, db, delete, deviceId, find (+17 more)

### Community 332 - "analytics_category_card.dart"
Cohesion: 0.18
Nodes (10): build, centerLabel, centerValue, currencyCode, legendEntries, onSelected, sections, _AnalyticsCategoryCard (+2 more)

### Community 333 - "exchange_rates_dao.dart"
Cohesion: 0.27
Nodes (6): all, rate, upsert, _, ExchangeRatesDaoManager, managers

### Community 334 - "export_share_service.dart"
Cohesion: 0.22
Nodes (6): _defaultSender, _defaultWriter, ExportShareService, prepareExport, shareExport, _writer

### Community 336 - "recurring_dao.dart"
Cohesion: 0.24
Nodes (7): all, findById, upsert, watchAll, _, managers, RecurringDaoManager

### Community 337 - "transactions_table.dart"
Cohesion: 0.18
Nodes (10): accountId, amountCents, attachmentPath, categoryId, isRecurring, note, occurredAt, primaryKey (+2 more)

### Community 339 - "transaction_history_item.dart"
Cohesion: 0.18
Nodes (10): accountName, amountCents, categoryName, colorValue, currencyCode, iconName, id, occurredAt (+2 more)

### Community 340 - "State"
Cohesion: 0.11
Nodes (20): AnalyticsScreen, _AnalyticsScreenState, BudgetAmountField, _BudgetAmountFieldState, build, _controller, createState, currencyCode (+12 more)

### Community 341 - "pie_legend.dart"
Cohesion: 0.10
Nodes (17): build, categoryName, currencyCode, entries, index, onSelected, PieLegend, PieLegendEntry (+9 more)

### Community 342 - "sync_columns.dart"
Cohesion: 0.20
Nodes (9): baseSnapshot, baseUpdatedAt, createdAt, deletedAt, fieldRevisions, id, syncStatus, updatedAt (+1 more)

### Community 343 - "sync_queue_table.dart"
Cohesion: 0.20
Nodes (9): attempts, createdAt, entity, entityId, id, lastError, operation, primaryKey (+1 more)

### Community 345 - "analytics_chart_data.dart"
Cohesion: 0.20
Nodes (9): color, label, legendEntries, series, _AnalyticsChartData, _AnalyticsSeries, line, pieSections (+1 more)

### Community 346 - "goal_card.dart"
Cohesion: 0.20
Nodes (7): build, currencyCode, GoalCard, onContribute, onDelete, onEdit, progress

### Community 347 - "goals_table.dart"
Cohesion: 0.25
Nodes (6): iconName, name, primaryKey, savedCents, targetCents, targetDate

### Community 350 - "accounts.dart"
Cohesion: 0.22
Nodes (8): defaultAccountIdFor, defaultAccountIds, defaultAccountIdsFor, DefaultAccountSpec, defaultAccountSpecs, isDefault, name, type

### Community 351 - "categories_table.dart"
Cohesion: 0.22
Nodes (8): archived, colorValue, iconName, isCustom, name, primaryKey, sortOrder, type

### Community 352 - "account_tile.dart"
Cohesion: 0.25
Nodes (6): AccountTile, build, _iconFor, onTap, summary, typeLabel

### Community 353 - "int?"
Cohesion: 0.09
Nodes (18): colorValue, HistoryCategoryLabel, iconName, id, name, build, currency, DashboardChartAmountLabel (+10 more)

### Community 354 - "transaction_form_provider_test.dart"
Cohesion: 0.20
Nodes (7): app, db, loadDraft, main, path, pickAttachmentPath, picker

### Community 355 - "type_chip.dart"
Cohesion: 0.22
Nodes (8): build, cents, color, currency, onPressed, selected, type, TypeChip

### Community 356 - "analytics_snapshot.dart"
Cohesion: 0.15
Nodes (12): AnalyticsSnapshot, balanceCents, categoryTotalCents, categoryTotals, expenseCents, fromTransactions, incomeCents, labelEvery (+4 more)

### Community 357 - "export_ready_sheet_test.dart"
Cohesion: 0.29
Nodes (4): harness, main, result, tempDir

### Community 360 - "transaction_list_app_bar.dart"
Cohesion: 0.25
Nodes (4): build, onExport, preferredSize, TransactionListAppBar

### Community 361 - "history_item_projector.dart"
Cohesion: 0.18
Nodes (4): accountNames, call, categories, HistoryItemProjector

### Community 362 - "json"
Cohesion: 0.29
Nodes (5): main(), MatrixError, parse_args(), _steps(), validate_matrix()

### Community 363 - "category_account_total.dart"
Cohesion: 0.33
Nodes (5): accountId, amountCents, CategoryAccountTotal, categoryId, type

### Community 364 - "guest_handoff.dart"
Cohesion: 0.33
Nodes (5): AuthHandoffOutcome, disposition, GuestHandoffDisposition, GuestHandoffPort, signedIn

### Community 365 - "analytics_pie_chart.dart"
Cohesion: 0.25
Nodes (7): build, centerLabel, centerValue, currencyCode, onSelected, sections, _AnalyticsPieChart

### Community 366 - "dashboard_summary_cards.dart"
Cohesion: 0.25
Nodes (7): allExpense, allIncome, balanceCents, build, currency, DashboardSummaryCards, onOpenType

### Community 367 - "goal_progress.dart"
Cohesion: 0.29
Nodes (5): fraction, fromGoal, goal, GoalProgress, percent

### Community 368 - "database_migration_test.dart"
Cohesion: 0.29
Nodes (4): main, migration, schemaVersion, V1AppDatabase

### Community 369 - "dashboard_budget_card.dart"
Cohesion: 0.11
Nodes (10): BudgetSnapshot, _editCategoryBudget, budget, build, currency, DashboardBudgetCard, onOpenBudgets, build (+2 more)

### Community 371 - "analytics_summary_cards.dart"
Cohesion: 0.29
Nodes (6): build, _AnalyticsSummaryCards, expenses, income, savings, savingsRate

### Community 372 - "appium"
Cohesion: 0.40
Nodes (4): ANDROID_HOME, PATH, /opt/homebrew/opt/node@24/bin/npx, appium

### Community 373 - "account_type_total.dart"
Cohesion: 0.40
Nodes (4): accountId, AccountTypeTotal, amountCents, type

### Community 374 - "attachment_picker.dart"
Cohesion: 0.40
Nodes (4): AttachmentPicker, FilePickerAttachmentPicker, pickAttachmentPath, _FakeAttachmentPicker

### Community 375 - "transactions_dao.g.dart"
Cohesion: 0.50
Nodes (3): _, managers, TransactionsDaoManager

### Community 410 - "analytics_content.dart"
Cohesion: 0.33
Nodes (5): build, controller, _AnalyticsContent, categories, currency

### Community 432 - "VoidCallback?"
Cohesion: 0.06
Nodes (25): build, cloudAvailable, DashboardCloudPromptCard, onOpen, build, DashboardSyncChip, onSync, statusLabel (+17 more)

### Community 921 - "transaction_attachment_field.dart"
Cohesion: 0.33
Nodes (5): attachmentName, build, onClear, onPick, TransactionAttachmentField

## Knowledge Gaps
- **1835 isolated node(s):** `title`, `value`, `icon`, `color`, `subtitle` (+1830 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 2904 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **750 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `freezed` connect `dev_dependencies` to `recurring_input.dart`, `transaction_input.dart`, `transaction_entity.dart`?**
  _High betweenness centrality (0.016) - this node is a cross-community bridge._
- **What connects `title`, `value`, `icon` to the rest of the system?**
  _1835 weakly-connected nodes found - possible missing edges._
- **Should `app_database.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.02669169012615994 - nodes in this community are weakly interconnected._
- **Why does `dev_dependencies` connect `dev_dependencies` to `dependencies`?**
  _High betweenness centrality (0.016) - this node is a cross-community bridge._
- **Should `transactions_dao.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.06451612903225806 - nodes in this community are weakly interconnected._
- **Why does `AppDatabase` connect `AppDatabase` to `app_database.dart`, `integration_helpers.dart`, `app_owner_service.dart`, `app_stream_bridge.dart`, `app_guest_handoff_service.dart`, `sync_engine_test.dart`, `@DriftAccessor`, `package:expense_manager/core/utils.dart`, `sync_service.dart`, `package:provider/provider.dart`, `export_provider_test.dart`, `settings_repository.dart`, `package:expense_manager/data/local/app_database.dart`, `goal_repository.dart`, `recurring_repository.dart`, `backup_service.dart`, `package:expense_manager/data/local/app_database.dart`, `repository_behavior_test.dart`, `backup_roundtrip_test.dart`, `transaction_form_provider_test.dart`, `sync_view_model.dart`, `transaction_repository.dart`, `account_repository.dart`, `database_migration_test.dart`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **Should `dependencies` be split into smaller, more focused modules?**
  _Cohesion score 0.047619047619047616 - nodes in this community are weakly interconnected._