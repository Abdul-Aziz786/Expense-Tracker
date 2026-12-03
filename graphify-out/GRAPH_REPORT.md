# Graph Report - Expense Tracker  (2026-12-04)

## Corpus Check
- 319 files · ~297,795 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 21 file(s) not represented in the graph (top: .xml 11, (none) 5, .properties 2)

## Summary
- 4194 nodes · 6120 edges · 926 communities (175 shown, 751 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f3791550`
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
- auth_screen.dart
- DataClass
- sync_engine_test.dart
- @DriftAccessor
- AppDatabase
- package.json
- with
- 20261125000000_initial_schema.sql
- sync_service.dart
- package:flutter_test/flutter_test.dart
- .agents/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py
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
- signup_session_test.dart
- dashboard_screen.dart
- Table
- AppLockViewModel
- export_file_writer.dart
- chart_styles.dart
- analysis_options.yaml
- MainActivity.kt
- accounts_dao.dart
- package:flutter/material.dart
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
- analytics_trend_chart.dart
- CategoriesViewModel
- accounts_table.dart
- auth_view_model.dart
- currency_preference_test.dart
- recurring_rule_form_fields.dart
- Set
- architecture_boundary_test.dart
- filters_theme_budget_widget_test.dart
- transaction_input.dart
- app.dart
- currencies.dart
- static const
- app_dialog.dart
- analytics_view_model.dart
- goals_dao.dart
- app_lock_widget_test.dart
- categories_screen.dart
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
- accounts_view_model.dart
- package:expense_manager/core/utils.dart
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
- transaction_tile.dart
- List
- goal_editor_form_fields.dart
- first_run_auth_test.dart
- pubspec.yaml
- repository_behavior_test.dart
- exchange_rate_service.dart
- analytics_screen.dart
- package:expense_manager/data/repositories/settings_repository.dart
- goals_screen.dart
- transaction_search_field.dart
- empty_state.dart
- secure_key_store_test.dart
- transaction_type_selector.dart
- export_detail_row.dart
- sync_queue_dao.dart
- budgets_dao.dart
- settings_dao.dart
- recurring_rules_table.dart
- State
- analytics_category_card.dart
- exchange_rates_dao.dart
- export_share_service.dart
- recurring_dao.dart
- transactions_table.dart
- transaction_history_item.dart
- budget_amount_field.dart
- pie_legend.dart
- sync_columns.dart
- sync_queue_table.dart
- analytics_chart_data.dart
- sync_slow_first_pass_test.dart
- goals_table.dart
- accounts.dart
- categories_table.dart
- app_dialog_actions.dart
- int?
- dashboard_bar_chart.dart
- type_chip.dart
- analytics_snapshot.dart
- export_ready_sheet_test.dart
- release.sh
- transaction_date_time_fields.dart
- history_item_projector.dart
- history_tile.dart
- category_account_total.dart
- guest_handoff.dart
- analytics_pie_chart.dart
- dashboard_chart_type_chips.dart
- app_lock_widget_test.dart
- app_dialog_header.dart
- history_list_view.dart
- offline_sync_test.dart
- analytics_summary_cards.dart
- appium
- account_type_total.dart
- attachment_picker.dart
- transactions_dao.g.dart
- export_share_service_test.dart
- VoidCallback?
- SupabaseClient
- bottom_nav_item.dart
- auth_notice_card.dart
- dashboard_sync_chip.dart
- package:expense_manager/core/constants/currencies.dart

## God Nodes (most connected - your core abstractions)
1. `StatelessWidget` - 90 edges
2. `AppDatabase` - 42 edges
3. `byLabel()` - 38 edges
4. `_` - 31 edges
5. `dependencies` - 27 edges
6. `Ui` - 25 edges
7. `goTo()` - 25 edges
8. `TransactionsViewModel` - 24 edges
9. `CategoriesViewModel` - 23 edges
10. `AuthViewModel` - 23 edges

## Surprising Connections (you probably didn't know these)
- `ControllableSyncEngine` --inherits--> `SyncEngine`  [EXTRACTED]
  test/sync_engine_test.dart → lib/sync/sync_service.dart
- `_SlowEngine` --inherits--> `SyncEngine`  [EXTRACTED]
  test/sync_slow_first_pass_test.dart → lib/sync/sync_service.dart
- `FakeSupabaseDataSource` --inherits--> `SupabaseDataSource`  [EXTRACTED]
  test/sync_engine_test.dart → lib/data/remote/supabase_data_source.dart
- `_OfflineRevokeRemote` --inherits--> `SupabaseDataSource`  [EXTRACTED]
  test/auth_sign_out_test.dart → lib/data/remote/supabase_data_source.dart
- `_SuccessfulSignInAuth` --inherits--> `AuthViewModel`  [EXTRACTED]
  test/auth_handoff_command_test.dart → lib/providers/auth_view_model.dart

## Import Cycles
- None detected.

## Communities (926 total, 751 thin omitted)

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
Cohesion: 0.07
Nodes (28): dependencies, connectivity_plus, crypto, csv, cupertino_icons, drift, drift_flutter, file_picker (+20 more)

### Community 5 - "filters_theme_budget_widget_test.dart"
Cohesion: 0.07
Nodes (16): accountById, build, categoryById, currency, DashboardRecentTransactions, onSeeAll, recentRows, createState (+8 more)

### Community 6 - "integration_helpers.dart"
Cohesion: 0.04
Nodes (43): accounts, app, applyIntegrationDatabaseKey, auth, buildApp, bytes, categories, cipher (+35 more)

### Community 7 - "app_owner_service.dart"
Cohesion: 0.04
Nodes (42): AppGuestHandoffService, backup, captureGuestBackup, commitHandoff, db, discardCapturedBackup, goals, hasGuestData (+34 more)

### Community 9 - "transactions_view_model.dart"
Cohesion: 0.05
Nodes (33): addTransaction, _attachmentPicker, _changed, deleteTransaction, fetchHistoryPage, _filter, filterFromInputs, _hasMoreHistory (+25 more)

### Community 10 - "utils.dart"
Cohesion: 0.07
Nodes (23): AppFormatters, compactMoney, date, dateAndTime, dateShort, money, month, percent (+15 more)

### Community 11 - "app_stream_bridge.dart"
Cohesion: 0.06
Nodes (28): accounts, AppStreamBridge, budgets, categories, db, dispose, goals, _historyCountSubscription (+20 more)

### Community 13 - "flows.js"
Cohesion: 0.06
Nodes (79): openBudgets(), setNetwork(), isSelected(), listExports(), newExport(), readExport(), appLockSwitch, cancelSystemPrompt() (+71 more)

### Community 14 - "transaction_query.dart"
Cohesion: 0.09
Nodes (20): accountId, accountIds, amountCents, amountLowToHigh, categoryId, categoryIds, copyWith, from (+12 more)

### Community 15 - "auth_screen.dart"
Cohesion: 0.11
Nodes (13): args, AuthScreen, AuthScreenArgs, _AuthScreenState, createState, dispose, _email, _formKey (+5 more)

### Community 16 - "DataClass"
Cohesion: 0.16
Nodes (20): Account, AccountsCompanion, Budget, BudgetsCompanion, CategoriesCompanion, Category, CategoryBudget, CategoryBudgetsCompanion (+12 more)

### Community 17 - "sync_engine_test.dart"
Cohesion: 0.06
Nodes (32): accountId, accounts, categories, categoryId, channel, cloudRow, cloudRows, db (+24 more)

### Community 18 - "@DriftAccessor"
Cohesion: 0.14
Nodes (9): AccountsDao, BudgetsDao, CategoriesDao, ExchangeRatesDao, GoalsDao, RecurringDao, SettingsDao, SyncQueueDao (+1 more)

### Community 19 - "AppDatabase"
Cohesion: 0.07
Nodes (23): AppDatabase, add, all, CategoryRepository, db, _defaultFields, deviceId, find (+15 more)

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
Cohesion: 0.08
Nodes (23): conflicts, db, error, _findById, lockTimeout, _mergeRevisions, _normalize, normalizeWire (+15 more)

### Community 25 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.07
Nodes (21): build, DashboardInsightsSection, _iconForInsight, appStateProviders, main, main, app, db (+13 more)

### Community 26 - ".agents/skills/flutter-device-testing/scripts/run_lifecycle_matrix.py"
Cohesion: 0.06
Nodes (46): deep_link_command(), lifecycle_command(), main(), MatrixError, normalize_lifecycle_result(), normalize_preflight_result(), parse_args(), preflight_commands() (+38 more)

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
Nodes (28): AuthGuestButton, AuthModeToggle, AuthSubmitButton, build, busy, enabled, onPressed, onToggle (+20 more)

### Community 43 - "currency_preference_service.dart"
Cohesion: 0.14
Nodes (12): CurrencyPreferenceRemote, canSync, _clearPending, CurrencyPreferenceService, _lastOperation, mirror, _mirror, pull (+4 more)

### Community 45 - "signup_session_test.dart"
Cohesion: 0.14
Nodes (9): SupabaseDataSource, main, _OfflineRevokeRemote, signOut, auth, client, main, remote (+1 more)

### Community 46 - "dashboard_screen.dart"
Cohesion: 0.12
Nodes (14): initState, BudgetScreen, build, _editCategoryBudget, build, DashboardScreen, onOpenBudgets, _openType (+6 more)

### Community 52 - "Table"
Cohesion: 0.36
Nodes (8): Accounts, Budgets, Categories, CategoryBudgets, Goals, RecurringRules, SyncColumns, Transactions

### Community 56 - "AppLockViewModel"
Cohesion: 0.13
Nodes (14): _authenticate, build, _busy, createState, initState, LockScreen, _LockScreenState, AppLifecycleCoordinator (+6 more)

### Community 58 - "export_file_writer.dart"
Cohesion: 0.18
Nodes (10): AndroidDownloadsExportFileWriter, _channel, DocumentsExportFileWriter, ExportFileWriter, file, locationLabel, partial, _saveToDownloads (+2 more)

### Community 60 - "chart_styles.dart"
Cohesion: 0.14
Nodes (10): border, ChartStyles, color, gradient, grid, gridInterval, palette, tooltipPadding (+2 more)

### Community 61 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 64 - "accounts_dao.dart"
Cohesion: 0.21
Nodes (8): all, allIncludingDeleted, findById, upsert, watchAll, _, AccountsDaoManager, managers

### Community 67 - "package:flutter/material.dart"
Cohesion: 0.13
Nodes (8): categoryIcons, iconForName, of, unfocusOnTapOutside, build, LoadingSkeleton, goalIconForName, main

### Community 71 - "recurring_rule_editor.dart"
Cohesion: 0.07
Nodes (27): build, _generateDue, RecurringScreen, _accountId, _amount, _categoriesOf, _categoryId, context (+19 more)

### Community 72 - "categories.dart"
Cohesion: 0.18
Nodes (10): colorValue, DefaultCategory, defaultCategoryIdFor, defaultCategoryIds, defaultCategoryIdsFor, defaultExpenseCategories, defaultIncomeCategories, iconName (+2 more)

### Community 73 - "dev_dependencies"
Cohesion: 0.20
Nodes (10): dev_dependencies, build_runner, drift_dev, flutter_lints, flutter_test, freezed, integration_test, mocktail (+2 more)

### Community 76 - "backup_service.dart"
Cohesion: 0.07
Nodes (21): db, deviceId, entity, exportCsv, exportCsvEntities, exportJson, exportJsonString, exportTransactionsCsv (+13 more)

### Community 77 - "package:expense_manager/data/local/app_database.dart"
Cohesion: 0.07
Nodes (24): account, AccountSummary, balanceCents, fromTotals, category, CategoryBudgetProgress, limitCents, spentCents (+16 more)

### Community 80 - "secure_key_store.dart"
Cohesion: 0.15
Nodes (11): clearDatabaseKey, databaseKey, databaseKeyName, delete, FlutterSecureKeyValueStore, read, SecureKeyStore, SecureKeyValueStore (+3 more)

### Community 83 - "repository_behavior_test.dart"
Cohesion: 0.06
Nodes (31): TransactionSort, BackupService, TransactionRepository, build, FilterSortField, onChanged, value, accounts (+23 more)

### Community 84 - "backup_roundtrip_test.dart"
Cohesion: 0.06
Nodes (30): AccountRepository, accounts, AppOwnerCleanupService, categories, clear, db, exchange, queueDefaultsIfNeeded (+22 more)

### Community 90 - "transaction_form_body.dart"
Cohesion: 0.05
Nodes (31): accountId, accounts, amountController, attachmentName, build, categories, categoryId, currencyCode (+23 more)

### Community 95 - "package:expense_manager/core/formatters.dart"
Cohesion: 0.06
Nodes (28): AccountBalanceCard, balanceCents, build, currencyCode, AccountTile, build, _iconFor, onTap (+20 more)

### Community 97 - "devtools_options.yaml"
Cohesion: 0.29
Nodes (6): description, documentation, extensions, drift, get_it, provider

### Community 99 - "sync_view_model.dart"
Cohesion: 0.07
Nodes (27): _connectivitySubscription, db, dispose, _disposed, engine, error, _finishRun, initialize (+19 more)

### Community 100 - "supabase_data_source.dart"
Cohesion: 0.13
Nodes (13): client, currentUser, currentUserId, fetchCurrencyPreference, fetchSince, isSignedIn, pageSize, signIn (+5 more)

### Community 106 - "transaction_form_screen.dart"
Cohesion: 0.10
Nodes (19): _accountId, _amount, _attachmentPath, _categoryId, createState, _date, dispose, _formKey (+11 more)

### Community 107 - "transaction_repository.dart"
Cohesion: 0.08
Nodes (22): add, allActive, allMatching, _buildSearch, count, db, deviceId, exportJson (+14 more)

### Community 108 - "dashboard_income_expense_chart.dart"
Cohesion: 0.14
Nodes (10): build, createState, currency, DashboardIncomeExpenseChart, _DashboardIncomeExpenseChartState, monthExpense, monthIncome, _onBarTouch (+2 more)

### Community 110 - "analytics_trend_chart.dart"
Cohesion: 0.22
Nodes (8): build, currencyCode, gridStep, labelEvery, maxY, series, trend, _TrendLineChart

### Community 112 - "CategoriesViewModel"
Cohesion: 0.20
Nodes (12): AccountsScreen, build, _showEditor, build, build, build, _load, build (+4 more)

### Community 114 - "accounts_table.dart"
Cohesion: 0.22
Nodes (7): colorValue, currencyCode, isDefault, name, note, primaryKey, type

### Community 117 - "auth_view_model.dart"
Cohesion: 0.09
Nodes (21): AuthState, busy, chooseGuest, cloudAvailable, email, error, friendlyAuthError, message (+13 more)

### Community 119 - "currency_preference_test.dart"
Cohesion: 0.15
Nodes (11): currentUserId, failRead, failWrite, fetchCurrencyPreference, harness, isSignedIn, main, reads (+3 more)

### Community 120 - "recurring_rule_form_fields.dart"
Cohesion: 0.10
Nodes (20): accountId, accounts, amountController, build, categories, categoryId, currencyCode, errorText (+12 more)

### Community 121 - "Set"
Cohesion: 0.15
Nodes (9): currencyCode, ExchangeRates, fetchedAt, primaryKey, rateToBase, key, primaryKey, Settings (+1 more)

### Community 124 - "architecture_boundary_test.dart"
Cohesion: 0.20
Nodes (7): _dartFilesUnder, data, directory, main, providers, views, _violations

### Community 125 - "filters_theme_budget_widget_test.dart"
Cohesion: 0.13
Nodes (10): _Harness, inSheet, main, seedTransaction, selectDropdownText, setup, themedWrap, useTallSurface (+2 more)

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
Cohesion: 0.08
Nodes (22): build, _submit, build, _continueAsGuest, _openCloudForm, WelcomeScreen, app, auth (+14 more)

### Community 162 - "categories_screen.dart"
Cohesion: 0.13
Nodes (8): build, CategoriesScreen, _showEditor, budget, build, currency, DashboardBudgetCard, onOpenBudgets

### Community 164 - "transaction_list_screen.dart"
Cohesion: 0.13
Nodes (12): BackupScreen, _BackupScreenState, build, _busy, createState, _exportCsv, _exportJson, _importJson (+4 more)

### Community 167 - "export_provider_test.dart"
Cohesion: 0.17
Nodes (10): app, captured, contents, db, main, path, picker, pickJsonPath (+2 more)

### Community 168 - "budget_summary_card.dart"
Cohesion: 0.11
Nodes (14): amountText, BudgetSummaryCard, build, currencyCode, isOverBudget, progressFraction, summaryText, title (+6 more)

### Community 170 - "goal_editor_sheet.dart"
Cohesion: 0.09
Nodes (19): build, context, createState, currencyCode, dispose, goal, _goalIcons, goals (+11 more)

### Community 171 - "_"
Cohesion: 0.25
Nodes (8): _, centsOrZero, displayText, MoneyInput, optionalCents, parseCents, tryParseCents, validate

### Community 172 - "dart:io"
Cohesion: 0.33
Nodes (5): BackupFilePicker, FilePickerBackupFilePicker, pickJsonPath, read, _FakeBackupFilePicker

### Community 175 - "package:expense_manager/core/focus_utils.dart"
Cohesion: 0.08
Nodes (20): AuthEmailField, AuthPasswordField, build, controller, obscure, onToggleObscure, validator, build (+12 more)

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

### Community 192 - "accounts_view_model.dart"
Cohesion: 0.05
Nodes (38): _accountCurrencies, accountCurrency, accountName, _accounts, _accountSummaries, _changed, defaultAccountId, deleteAccount (+30 more)

### Community 195 - "package:expense_manager/core/utils.dart"
Cohesion: 0.04
Nodes (41): build, detail, icon, Insight, InsightsService, title, allCategoryBudgets, amountFor (+33 more)

### Community 198 - "snapshot_view_model.dart"
Cohesion: 0.11
Nodes (12): AppSnapshotService, _allTotals, apply, balanceCents, build, _currentMonth, _dataRevision, _insights (+4 more)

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
Cohesion: 0.12
Nodes (16): dismiss, _dismissedIds, dispose, _disposed, fetchNextPage, _filterKey, _generation, _loadedCount (+8 more)

### Community 212 - "transaction_filters_bar.dart"
Cohesion: 0.12
Nodes (11): TransactionFilter, build, filter, filterCount, onOpenFilters, onSearchChanged, TransactionFiltersBar, main (+3 more)

### Community 216 - "app_bottom_bar.dart"
Cohesion: 0.22
Nodes (6): AppBottomBar, build, destinations, onAdd, onDestinationSelected, selectedIndex

### Community 217 - "preferences_view_model.dart"
Cohesion: 0.10
Nodes (18): baseCurrency, _changed, _cloudCurrency, _currencyCode, _exchangeRates, load, loadCachedRates, normalizeCurrencyCode (+10 more)

### Community 230 - "auth_dialogs.dart"
Cohesion: 0.18
Nodes (8): guest, of, openAuthScreen, showFirstRunCloudDialog, showFirstRunGuestDialog, showGuestToCloudWarningDialog, showPostSignInSyncDialog, main

### Community 232 - "categories_dao.dart"
Cohesion: 0.24
Nodes (7): all, findById, upsert, watchAll, _, CategoriesDaoManager, managers

### Community 234 - "export_result.dart"
Cohesion: 0.13
Nodes (14): byteCount, content, contentsLabel, CsvExport, exportCountLabel, ExportKind, file, fileName (+6 more)

### Community 235 - "dashboard_data_widget_test.dart"
Cohesion: 0.12
Nodes (7): _Harness, main, pumpDashboard, seed, setup, valueInSummaryCard, wrap

### Community 237 - "export_ready_sheet.dart"
Cohesion: 0.14
Nodes (10): ExportResult, build, ExportReadySheet, presentExportResult, result, showExportReadySheet, build, ExportReadyContent (+2 more)

### Community 238 - "transaction_draft.dart"
Cohesion: 0.13
Nodes (14): accountId, amountText, attachmentPath, categoryId, copyWith, date, frequency, hour (+6 more)

### Community 239 - "account_repository.dart"
Cohesion: 0.13
Nodes (14): add, all, allIncludingDeleted, db, _defaultFields, delete, deviceId, find (+6 more)

### Community 240 - "snapshot_service.dart"
Cohesion: 0.14
Nodes (13): allTotals, AppSnapshotResult, budgetCents, budgets, build, categoryBudgetLimits, categorySpend, categorySpendInBase (+5 more)

### Community 241 - "account_editor_form.dart"
Cohesion: 0.13
Nodes (14): AccountEditorForm, build, currency, isDefault, nameController, noteController, onCurrencyChanged, onDefaultChanged (+6 more)

### Community 242 - "filter_sheet.dart"
Cohesion: 0.08
Nodes (19): build, _accountId, _apply, _categoryId, createState, dispose, FilterSheet, _FilterSheetState (+11 more)

### Community 245 - "category_editor_form.dart"
Cohesion: 0.13
Nodes (14): archived, build, CategoryEditorForm, colorValue, iconName, nameController, onArchivedChanged, onColorSelected (+6 more)

### Community 246 - "analytics_service.dart"
Cohesion: 0.17
Nodes (12): AnalyticsRange, AnalyticsRangeX, AnalyticsService, balance, expense, income, label, percentOf (+4 more)

### Community 250 - "transaction_tile.dart"
Cohesion: 0.14
Nodes (13): accountName, amountCents, build, categoryName, colorValue, currencyCode, iconName, occurredAt (+5 more)

### Community 256 - "List"
Cohesion: 0.05
Nodes (34): accounts, categories, OwnerChangeResult, pendingGuestBackup, resetCurrencyCode, hasMore, HistoryPage, items (+26 more)

### Community 258 - "goal_editor_form_fields.dart"
Cohesion: 0.14
Nodes (13): build, currencyCode, goal, GoalEditorFormFields, goalIcons, iconName, nameController, onIconChanged (+5 more)

### Community 259 - "first_run_auth_test.dart"
Cohesion: 0.17
Nodes (5): _host, main, main, setup, wrap

### Community 265 - "pubspec.yaml"
Cohesion: 0.14
Nodes (13): description, environment, sdk, flutter, assets, uses-material-design, hooks, user_defines (+5 more)

### Community 266 - "repository_behavior_test.dart"
Cohesion: 0.15
Nodes (12): account, accounts, addTransaction, categories, category, db, expectNoGuestRows, goals (+4 more)

### Community 268 - "exchange_rate_service.dart"
Cohesion: 0.18
Nodes (9): cachedRates, convert, convertWith, db, _endpoint, ExchangeRateService, rateBase, refresh (+1 more)

### Community 269 - "analytics_screen.dart"
Cohesion: 0.11
Nodes (26): build, controller, createState, build, _controller, dispose, build, onSelected (+18 more)

### Community 270 - "package:expense_manager/data/repositories/settings_repository.dart"
Cohesion: 0.17
Nodes (8): calls, completedSyncNow, confirmSync, hasGuestData, main, port, _PortLog, signIn

### Community 271 - "goals_screen.dart"
Cohesion: 0.16
Nodes (6): build, GoalsScreen, controller, ok, showGoalContributionDialog, GoalsViewModel

### Community 274 - "transaction_search_field.dart"
Cohesion: 0.15
Nodes (12): build, _controller, createState, _debounce, didUpdateWidget, dispose, initState, onChanged (+4 more)

### Community 275 - "empty_state.dart"
Cohesion: 0.15
Nodes (10): action, build, EmptyState, icon, message, title, action, build (+2 more)

### Community 276 - "secure_key_store_test.dart"
Cohesion: 0.25
Nodes (6): delete, main, _MemoryKeystore, read, values, write

### Community 277 - "transaction_type_selector.dart"
Cohesion: 0.40
Nodes (4): build, onChanged, TransactionTypeSelector, value

### Community 290 - "export_detail_row.dart"
Cohesion: 0.17
Nodes (9): build, ExportDetailRow, icon, label, value, BottomNavDestination, icon, label (+1 more)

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

### Community 330 - "State"
Cohesion: 0.24
Nodes (8): AnalyticsScreen, _AnalyticsScreenState, _GoalEditorSheet, _GoalEditorSheetState, AppShell, _AppShellState, LottieSplash, _LottieSplashState

### Community 332 - "analytics_category_card.dart"
Cohesion: 0.18
Nodes (10): build, centerLabel, centerValue, currencyCode, legendEntries, onSelected, sections, _AnalyticsCategoryCard (+2 more)

### Community 333 - "exchange_rates_dao.dart"
Cohesion: 0.27
Nodes (6): all, rate, upsert, _, ExchangeRatesDaoManager, managers

### Community 334 - "export_share_service.dart"
Cohesion: 0.20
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

### Community 340 - "budget_amount_field.dart"
Cohesion: 0.20
Nodes (10): BudgetAmountField, _BudgetAmountFieldState, build, _controller, createState, currencyCode, didUpdateWidget, dispose (+2 more)

### Community 341 - "pie_legend.dart"
Cohesion: 0.18
Nodes (10): build, categoryName, currencyCode, entries, index, onSelected, PieLegend, PieLegendEntry (+2 more)

### Community 342 - "sync_columns.dart"
Cohesion: 0.20
Nodes (9): baseSnapshot, baseUpdatedAt, createdAt, deletedAt, fieldRevisions, id, syncStatus, updatedAt (+1 more)

### Community 343 - "sync_queue_table.dart"
Cohesion: 0.20
Nodes (9): attempts, createdAt, entity, entityId, id, lastError, operation, primaryKey (+1 more)

### Community 345 - "analytics_chart_data.dart"
Cohesion: 0.20
Nodes (9): color, label, legendEntries, series, _AnalyticsChartData, _AnalyticsSeries, line, pieSections (+1 more)

### Community 346 - "sync_slow_first_pass_test.dart"
Cohesion: 0.20
Nodes (7): SyncEngine, SyncReport, ControllableSyncEngine, main, pass, run, _SlowEngine

### Community 347 - "goals_table.dart"
Cohesion: 0.25
Nodes (6): iconName, name, primaryKey, savedCents, targetCents, targetDate

### Community 350 - "accounts.dart"
Cohesion: 0.22
Nodes (8): defaultAccountIdFor, defaultAccountIds, defaultAccountIdsFor, DefaultAccountSpec, defaultAccountSpecs, isDefault, name, type

### Community 351 - "categories_table.dart"
Cohesion: 0.22
Nodes (8): archived, colorValue, iconName, isCustom, name, primaryKey, sortOrder, type

### Community 352 - "app_dialog_actions.dart"
Cohesion: 0.20
Nodes (9): AppDialogActions, build, cancelLabel, confirmLabel, onCancel, onConfirm, onPrimaryColor, outlineColor (+1 more)

### Community 353 - "int?"
Cohesion: 0.14
Nodes (11): colorValue, HistoryCategoryLabel, iconName, id, name, build, currency, DashboardChartAmountLabel (+3 more)

### Community 354 - "dashboard_bar_chart.dart"
Cohesion: 0.20
Nodes (7): _bar, build, currency, DashboardBarChart, monthExpense, monthIncome, touchedBar

### Community 355 - "type_chip.dart"
Cohesion: 0.22
Nodes (8): build, cents, color, currency, onPressed, selected, type, TypeChip

### Community 356 - "analytics_snapshot.dart"
Cohesion: 0.05
Nodes (36): BudgetService, BudgetSnapshot, hasBudget, isOverBudget, limitCents, remainingCents, shouldNotify, snapshot (+28 more)

### Community 357 - "export_ready_sheet_test.dart"
Cohesion: 0.29
Nodes (4): harness, main, result, tempDir

### Community 360 - "transaction_date_time_fields.dart"
Cohesion: 0.20
Nodes (8): build, date, onDatePicked, onTimePicked, _pickDate, _pickTime, time, TransactionDateTimeFields

### Community 361 - "history_item_projector.dart"
Cohesion: 0.25
Nodes (4): accountNames, call, categories, HistoryItemProjector

### Community 362 - "history_tile.dart"
Cohesion: 0.22
Nodes (7): TransactionHistoryItem, build, HistoryTile, item, onDelete, onEdit, onUndoDelete

### Community 363 - "category_account_total.dart"
Cohesion: 0.33
Nodes (5): accountId, amountCents, CategoryAccountTotal, categoryId, type

### Community 364 - "guest_handoff.dart"
Cohesion: 0.33
Nodes (5): AuthHandoffOutcome, disposition, GuestHandoffDisposition, GuestHandoffPort, signedIn

### Community 365 - "analytics_pie_chart.dart"
Cohesion: 0.25
Nodes (7): build, centerLabel, centerValue, currencyCode, onSelected, sections, _AnalyticsPieChart

### Community 366 - "dashboard_chart_type_chips.dart"
Cohesion: 0.22
Nodes (7): build, currency, DashboardChartTypeChips, monthExpense, monthIncome, onOpenType, selectedIndex

### Community 367 - "app_lock_widget_test.dart"
Cohesion: 0.22
Nodes (5): calls, _localAuthChannel, main, mockDeviceAuth, remaining

### Community 368 - "app_dialog_header.dart"
Cohesion: 0.25
Nodes (6): AppDialogHeader, build, icon, iconContainerColor, iconForegroundColor, title

### Community 369 - "history_list_view.dart"
Cohesion: 0.25
Nodes (4): build, HistoryListView, onFetchNextPage, state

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

### Community 410 - "export_share_service_test.dart"
Cohesion: 0.25
Nodes (5): captured, main, service, shareRoot, storageRoot

### Community 432 - "VoidCallback?"
Cohesion: 0.05
Nodes (32): build, category, CategoryBudgetTile, currencyCode, fraction, limitCents, onEdit, spentCents (+24 more)

### Community 921 - "SupabaseClient"
Cohesion: 0.38
Nodes (4): MockGoTrueClient, MockSupabaseClient, MockSupabaseClient, _MockClient

### Community 922 - "bottom_nav_item.dart"
Cohesion: 0.29
Nodes (5): BottomNavItem, build, destination, onTap, selected

### Community 923 - "auth_notice_card.dart"
Cohesion: 0.33
Nodes (4): AuthNoticeCard, build, message, padding

### Community 924 - "dashboard_sync_chip.dart"
Cohesion: 0.33
Nodes (5): build, DashboardSyncChip, onSync, statusLabel, synced

## Knowledge Gaps
- **1836 isolated node(s):** `state`, `pushed`, `pulled`, `conflicts`, `requeued` (+1831 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 2905 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **751 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `freezed` connect `dev_dependencies` to `recurring_input.dart`, `transaction_input.dart`, `transaction_entity.dart`?**
  _High betweenness centrality (0.024) - this node is a cross-community bridge._
- **What connects `state`, `pushed`, `pulled` to the rest of the system?**
  _1836 weakly-connected nodes found - possible missing edges._
- **Should `app_database.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.02669169012615994 - nodes in this community are weakly interconnected._
- **Why does `_` connect `_` to `accounts_view_model.dart`, `categories_screen.dart`, `package:expense_manager/core/utils.dart`, `app_stream_bridge.dart`, `backup_service.dart`, `package:expense_manager/data/local/app_database.dart`, `repository_behavior_test.dart`, `analytics_view_model.dart`, `package:expense_manager/core/constants/currencies.dart`, `package:expense_manager/core/formatters.dart`?**
  _High betweenness centrality (0.019) - this node is a cross-community bridge._
- **Should `transactions_dao.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.06451612903225806 - nodes in this community are weakly interconnected._
- **Why does `dev_dependencies` connect `dev_dependencies` to `pubspec.yaml`?**
  _High betweenness centrality (0.017) - this node is a cross-community bridge._
- **Should `dependencies` be split into smaller, more focused modules?**
  _Cohesion score 0.07142857142857142 - nodes in this community are weakly interconnected._