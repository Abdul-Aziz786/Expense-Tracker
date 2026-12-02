# Expense Manager — Manual QA Test Case Matrix

## Scope

- **Audience:** a person testing the Android app on a physical device or emulator. This is a manual QA deliverable, not an automated test suite.
- **Source of truth:** `docs/App Details.md` (sections 1–30, Documentation, Bonus). Test case IDs mirror the spec sections: `TC-03-04` covers §3.
- **Builds to test:** guest/local-only APK and cloud APK compiled from `.env` with Supabase credentials. Test both with Wi‑Fi/mobile data ON and with airplane mode ON.
- **Accounts needed:** two Supabase email/password accounts (User A and User B) for isolation tests, plus a guest install that has never signed in.
- **Data safety:** use a dedicated test project/test accounts. §24 tests can lock you out — use a disposable install and know how to clear app data (`adb shell pm clear <package>`).
- **Status legend:**
  - **PASS** — behavior is already asserted by an existing automated test at time of writing; still spot-check on device.
  - **FAIL** — confirmed defect at time of writing (see Known failures below); record reproduction, do not mark retest as pass until fixed.
  - **NOT AUTOMATED** — no automated test exists; run manually and log the result.
  - **MANUAL ONLY** — needs a human, device, network manipulation, or visual judgment; not automatable in this suite.
- **General precondition (applies to all cases unless overridden):** app installed, local data reset (`Settings → Clear Local Data`) or a fresh install, device clock correct, and the intended build mode known.
- **Currency convention:** example amounts use the product default INR (`₹`) unless a case explicitly names another test currency.

## Known failures at time of writing

| # | Spec section | Finding (verbatim from audit) | Severity |
|---|---|---|---|
| KF-01 | §1 Dashboard | Dashboard labels month income/expense as "Total income/expenses" but balance is all-time, so stated formula doesn't hold. | High |
| KF-02 | §3 Transaction History | Note search never implemented (repository only resolves category/account names). No single-date filter. Date-range end excludes final day. | High |
| KF-03 | §4 Edit & Delete | Analytics screen does not refresh after edit/delete (cached FutureBuilder). | Medium |
| KF-04 | §5 Analytics | Pie chart has no category names/legend; trend x-values can duplicate. | Medium |
| KF-05 | §7 Monthly Budget | Budget warnings fire only at app startup, not when thresholds are crossed mid-session; over-budget text is raw cents. | High |
| KF-06 | §10 Recurring Transactions | Recurring generation only at launch or manual button; "rent due tomorrow" reminder is dead code. | High |
| KF-07 | §11 Savings Goals | Goal form has no icon picker; saving resets icon to 'savings'. | Medium |
| KF-08 | §13 JSON Backup & Restore | Backup/restore omits category budgets and recurring rules, deletes them on restore, and ignores exported themeMode; restored rows are marked pending but never queued for upload. | Critical |
| KF-09 | §14 CSV Export | Filtered CSV uses paginated in-memory history (20 rows), silently truncating. | High |
| KF-10 | §15 Offline-First Architecture | Network sync is awaited before first UI render; no HTTP timeout. | Critical |
| KF-11 | §16 Local → Cloud Synchronization | SyncStatus.failed never assigned; one failed push item aborts the rest of the batch. | High |
| KF-12 | §17 Cloud → Local Synchronization | lastSyncAt not reset on sign-in/out; dashboard aggregates stale after cloud pull. | High |
| KF-13 | §20 Authentication | Cross-user leak: signing in as another user retags ALL local rows to the new user and uploads them. | Critical |
| KF-14 | §21 Sync Status | Going offline doesn't update status; sync errors aren't displayed. | Medium |
| KF-15 | §22 Custom Categories | No color picker; editing a category wipes its color. | Medium |
| KF-16 | §23 Notifications | Notification permission never requested on Android 13+; recurring reminder never scheduled. | High |
| KF-17 | §24 App Security | In-app PIN setup could leave the app unopenable; data rendered before lock check; resume didn't re-lock; named routes weren't guarded; biometric auth had no timeout. Superseded: App Lock now uses the device's own PIN/pattern/password/biometric (GPay-style). | Critical |
| KF-18 | §25 Settings | Monthly budget only on Budgets tab, no Settings tile. | Low |
| KF-19 | §28 Testing | Missing: integration tests, balance/analytics/insights unit tests, Add Transaction/filter/theme/budget-warning widget tests; CI only runs on main. | Medium |
| KF-20 | §30 Advanced / Stretch | Multi-currency conversion service was unused; no 10k stress test. Both now have automated coverage, including the real history screen at 10,001 rows (human jank timing remains manual). | Medium — resolved |

## Fixes applied after the audit (retest before signing off)

The matrix below is the original audit record, not the current truth. Most audit-time `FAIL`/`NOT AUTOMATED` rows have since been resolved; their cells were updated in place with the current evidence. Any cell still explicitly marked **MANUAL ONLY**, **PARTIAL**, or **GAP** needs the stated device check or has deliberately limited automation. `flutter analyze` is clean and `flutter test` is green at time of writing (run it for the current test count).

| Finding | Resolution | Automated evidence |
|---|---|---|
| KF-01 | Dashboard income/expense/net cards now use all-time totals, so `balance = income − expenses` holds for the displayed values. | `test/dashboard_data_widget_test.dart` |
| KF-02 | Note search added as an OR with category/account/amount search; `to` dates now include the whole final day. A dedicated single-date picker is still not provided — set from/to to the same day. | `test/repository_behavior_test.dart` |
| KF-03 | Analytics reloads when `AppProvider.dataRevision` changes after an edit/delete or cloud pull. | `test/dashboard_data_widget_test.dart` |
| KF-04 | Pie slices now have a category/amount legend; trend spots use positional x-values. | manual visual check |
| KF-05 | Budget checks run on every provider refresh with per-threshold dedupe; over-budget text uses formatted currency. | `test/domain_calculations_test.dart`, `test/budget_service_test.dart`, `test/filters_theme_budget_widget_test.dart` |
| KF-06 | Recurring reminders are scheduled for active rules. Generation still happens at launch or via the manual button — verify due-date creation on device. | manual device check |
| KF-07 | Goal editor has an icon picker and preserves the selected icon on edit. | manual device check |
| KF-08 | Backup exports/imports all budgets, category budgets, recurring rules and theme mode; restored rows are queued in the outbox. | `test/backup_roundtrip_test.dart` |
| KF-09 | Filtered CSV export queries all matching rows, not the loaded page. | `test/csv_export_test.dart` |
| KF-10 | Cloud fetch/upload calls have a 20-second timeout; Supabase is still initialized before the first render. | manual offline-launch check |
| KF-11 | Failed uploads set `SyncStatus.failed`, keep the outbox row for retry, and no longer abort later records; report state is `failed`. | `test/sync_engine_test.dart` |
| KF-12 | On sign-in/out the sync watermark is reset when the account changes, and providers refresh after a cloud pull. | `test/sync_engine_test.dart` |
| KF-13 | Local rows are never retagged across accounts; switching accounts clears local data and re-seeds defaults for the new user with owner-scoped ids that cannot collide with another account's cloud rows. | `test/repository_behavior_test.dart`, `test/sync_engine_test.dart`; A→B device switch check |
| KF-14 | Connectivity loss updates status to offline and sync errors are shown in Settings. | `maestro/flows/phases/phase_10_offline_persistence.yaml` for offline status; `test/sync_engine_test.dart` for failed-state display text |
| KF-15 | Category editor has a colour palette and preserves the existing colour. | manual device check |
| KF-16 | Android 13+ notification permission is requested at initialization and recurring reminders are scheduled. | manual device check |
| KF-17 | App Lock now uses Android device credentials (PIN/pattern/password/biometric), not an app PIN; all routes are gated while locked; failed opt-in leaves the lock off and auth times out after 30s. | `test/app_lock_widget_test.dart`, `maestro/flows/phases/phase_11_app_lock.yaml` |
| KF-18 | Settings has a monthly budget tile that opens the budget screen. | manual device check |
| KF-19 | Unit, widget and integration tests added; CI now runs analyze/test/build on every push and pull request. Device smoke flows added for navigation and transaction creation. | `test/`, `integration_test/`, `.github/workflows/ci.yml`, `maestro/flows/` |
| KF-20 | Multi-currency conversion is used by Dashboard/Analytics with cached online rates and last-known offline rates. Transaction history is paginated and virtualized; the real screen/provider is exercised at 10,001 rows. Only human jank timing remains a device check. | `test/multi_currency_test.dart`, `test/large_history_performance_test.dart` |
| KF-21 | Cold start with a restored cloud session no longer awaits a full sync before `runApp`; notifications, reminders, WorkManager and legacy-key cleanup moved off the pre-frame path. Sign-in/sign-up calls have a 15s timeout and a sync run has a 30s timeout. | `flutter test`; configured APK relaunch via Maestro cloud suite |
| KF-22 | Branded Android splash added for light/dark and Android 12+ using the existing launcher icon. | configured APK visual check |
| KF-23 | Amounts and bottom-bar labels are constrained to one line; the custom bottom bar exposes full accessibility labels, and summary cards use a text-scale-aware column count. | `test/responsive_layout_test.dart` — AppShell labels and large amounts |
| KF-24 | Every local write now schedules a debounced sync from the durable outbox stream; writes during an active sync trigger one more run, and unchanged failed queue counts do not loop. | `test/sync_engine_test.dart` — automatic queue-driven sync group |
| KF-25 | Default accounts/categories use deterministic UUID-v5 IDs scoped to the cloud owner, so one account's defaults cannot collide with another account's rows under RLS. Seeding runs after the first pull and adopts any existing rows, avoiding duplicates; guest→cloud switches clear all synced tables first. | `test/repository_test.dart`, `test/repository_behavior_test.dart`, `test/sync_engine_test.dart` |
| KF-26 | Maestro cloud suite signs in once and resets local rows per flow; Supabase demo data can be reset deterministically with `supabase/seed_test_user.sql` or `supabase/reset_test_user.py`. The per-flow cloud clear script removes test-created rows but reinserts the deterministic **Emergency Fund** goal and **Monthly Rent** recurring rule so generated cloud variants keep valid seeded fixtures. The Python runner uses the OS CA bundle so it works on macOS Python builds without certifi. | `maestro/generate_cloud_flows.py`, `maestro/clear_cloud_test_data.py`; `python3 supabase/reset_test_user.py` inserted 246 demo rows, including 220 transactions |
| KF-27 | Every `TextField` and `TextFormField` now unfocuses on taps outside, dismissing the keyboard and clearing focus across auth, forms, search/filter sheets, categories, budgets, accounts, goals and recurring rules. | `test/input_focus_test.dart`; Maestro add-transaction form check |
| KF-28 | Analytics pull-to-refresh no longer passes an async expression to `setState`; the future is assigned in a synchronous callback before `refreshAll()` is awaited. | `test/dashboard_data_widget_test.dart` — analytics pull-to-refresh regression |
| KF-29 | Dashboard and analytics charts now use a shared modern visual language (gradients, soft grid, rounded tooltips, labelled axes, tappable legends) and expose touch tooltips, slice/series selection and tap-through filtering. | `lib/features/common/chart_styles.dart`; `test/dashboard_data_widget_test.dart` — chart interaction regressions |
| KF-30 | Chart grids use a rounded 1/2/5×10ⁿ interval derived from the data instead of a fixed 1 unit. The old 1-cent interval made fl_chart draw hundreds of thousands of grid lines, which froze the Home page and caused the emulator's low-memory killer to close the app. | `ChartStyles.gridInterval`; `test/dashboard_data_widget_test.dart` — grid interval regression |
| KF-31 | Transactions search field and filter chip share one compact row; the result count moved to the app bar, so the list starts one row higher. Labels/hints keep Maestro and widget-test selectors stable. | `lib/features/transactions/view/transaction_list_screen.dart`; `test/filters_theme_budget_widget_test.dart` |
| KF-32 | App-wide visual refresh: indigo Material 3 seed, tinted/elevated cards, rounded inputs/chips/buttons, card-style transaction rows with category icons and amount badges, tinted summary cards, pill-shaped selected nav item, and an icon-bearing full-width appearance picker. Behavior and all label/hint selectors are unchanged. | `lib/core/theme.dart`, `lib/features/common/widgets/`, `lib/app/app_shell.dart`, `lib/features/settings/view/settings_screen.dart`; Maestro settings/transaction pass |
| KF-33 | Every text style now has an explicit brightness-correct colour, and buttons, chips, dialogs, snackbars, tooltips and the primary text theme set explicit foregrounds. This prevents white text inherited from button/tooltip themes from disappearing on Light surfaces. | `lib/core/theme.dart`; `test/theme_contrast_test.dart` — light/dark contrast regression |
| KF-34 | The bottom bar is now Dashboard / Analytics / (+) / Transactions / Settings. The centre docked `+` opens the transaction form from anywhere; the four tabs keep single-line large-text labels. Budgets remains reachable from the Dashboard budget card and the Settings tile. | `lib/app/app_shell.dart`, `lib/features/dashboard/view/dashboard_screen.dart`; `test/responsive_layout_test.dart`; Maestro smoke and centre-add flows |
| KF-35 | Removed the duplicate add-transaction FABs from Dashboard and Transactions; the centre `+` is the only add entry point. Removed the obsolete app-lock PIN hash key and its startup cleanup while keeping the current device-credential App Lock. | `lib/features/dashboard/view/dashboard_screen.dart`, `lib/features/transactions/view/transaction_list_screen.dart`, `lib/core/services/secure_key_store.dart`, `lib/main.dart`; `test/dashboard_data_widget_test.dart` |
| KF-36 | Accounts can hold any supported currency, not just the default. Dashboard/Analytics aggregate per account in SQL and convert each group into the display (base) currency with cached rates. Rates refresh when online and the last-known value is reused offline; static fallbacks cover first launch. | `lib/features/settings/domain/exchange_rate_service.dart`, `lib/app/state/app_provider.dart`, `lib/features/*/data/local/`, `lib/features/dashboard/view/dashboard_screen.dart`, `lib/features/analytics/view/analytics_screen.dart`; `test/multi_currency_test.dart` |
| KF-37 | Transaction History is paginated (20 rows per page) and backed by a composite `(deleted_at, occurred_at, created_at)` index plus account/category indexes. The list owns its paging state and issues one-shot bounded queries, so a page append never rebuilds Dashboard/Analytics. A 10,000-row seed test verifies bounded `LIMIT`/`OFFSET` page reads, virtualized list children and the index in the query plan. | `lib/features/*/data/local/`, `lib/app/data/app_database.dart`, `lib/features/*/data/local/`, `lib/features/transactions/view/transaction_list_screen.dart`; `test/large_history_performance_test.dart` |
| KF-38 | Local SQLite uses SQLite3MultipleCiphers with a 256-bit key generated once and kept in Android Keystore. The key store is injectable for tests; integration checks verify `pragma cipher` and that a known transaction note never appears in the raw database file. | `lib/core/services/secure_key_store.dart`, `lib/app/data/app_database.dart`, `pubspec.yaml`; `test/secure_key_store_test.dart`, `test/integration_helpers.dart` |
| KF-39 | Settings display currency is the account-wide default for reports (INR on a fresh install). Signed-in users mirror the choice to `public.user_preferences` (one RLS-scoped row per `auth.uid()`); a second device applies it after sign-in/sync. Offline choices are queued with their owner id, retried on the next successful sync, and never leaked to another account. Changing identity resets the local currency to the account default before the cloud value is pulled; guest choices stay local. | `supabase/migrations/20261126000000_user_preferences.sql`, `supabase/migrations/20261126010000_default_currency_inr.sql`, `lib/features/settings/data/services/currency_preference_service.dart`, `lib/features/sync/data/remote/supabase_data_source.dart`, `lib/app/state/app_provider.dart`, `lib/features/sync/state/sync_provider.dart`; `test/currency_preference_test.dart` |
| KF-40 | Sync correctness hardened: merged rows are re-pushed with combined field revisions, the watermark advances from remote `updated_at` rather than the device clock, and a newer restore can beat a stale remote tombstone. | `lib/features/sync/domain/sync_engine.dart`, `lib/features/sync/domain/conflict_resolver.dart`; `test/sync_engine_test.dart`, `test/conflict_resolver_test.dart` |
| KF-41 | Seeded default accounts/categories wait for the first pull before uploading, and recurring schedule advances now update sync metadata with month-end-safe advancement. | `lib/features/accounts/data/repositories/account_repository.dart`, `lib/features/categories/data/repositories/category_repository.dart`, `lib/features/recurring/data/repositories/recurring_repository.dart`; `test/sync_engine_test.dart`, `test/repository_test.dart`, `test/repository_behavior_test.dart` |
| KF-42 | Transaction search is debounced, the header shows the full matching count from a row-free live count query, `hasMoreHistory` is set from the authoritative filter count, history paging uses the `infinite_scroll_pagination` package with an animated loader, and the Transactions export shows an **Export Ready** summary before the optional share. | `lib/features/transactions/view/transaction_list_screen.dart`, `lib/app/state/app_provider.dart`; `test/filters_theme_budget_widget_test.dart`, `test/large_history_performance_test.dart`, `test/transaction_history_loading_test.dart` |
| KF-43 | A filter/reset while a page request is in flight now kicks a fresh bounded fetch, so the list cannot stay on the first-page spinner. Cloud Maestro flows were refreshed for the seeded budget/goal/recurring rows and the new **Export Ready** sheet; the undo/regression step now waits for the snackbar and form keyboard to clear before returning to the list. | `lib/features/transactions/view/transaction_list_screen.dart`, `maestro/generate_cloud_flows.py`, `maestro/flows/phases/`; `test/transaction_history_loading_test.dart`, cloud Maestro suite |
| KF-44 | Sign-out is offline-first: Supabase's local session removal happens before its optional network revoke, so a failed/offline revoke no longer leaves the app half-signed-in or throws an unhandled exception. Guest state, settings and sync state are committed regardless, and cleanup failures are surfaced as a friendly error instead of crashing. | `lib/features/auth/state/auth_provider.dart`; `test/auth_sign_out_test.dart` |
| KF-45 | Applied incremental feature-first ownership from the flutter-skills rules: app bootstrap/navigation and app-wide state live under `lib/app/`, feature views under each `features/<feature>/view/`, auth/security state and backup data with their features, and sync state under `lib/features/sync/state/`. Imports were rewritten without changing class names, routes, constructor signatures, labels, keys, packages, generated Drift files or behavior. | `lib/app/`, `lib/features/*/view/`, `lib/features/auth/state/`, `lib/features/security/state/`, `lib/features/backup/data/`, `lib/features/sync/state/`; `flutter analyze`, `flutter test`, Maestro smoke flows |
| KF-46 | Split the shared UI file into cohesive responsibilities: section headers, summary cards/grid, transaction tiles, empty states and loading skeletons. Each consumer now imports only the widgets it uses; public widget names, constructors, strings, keys and rendering are unchanged. | `lib/features/common/widgets/`; `test/widget_test.dart`, `test/dashboard_data_widget_test.dart`, `test/responsive_layout_test.dart`; `flutter analyze`, `flutter test` |
| KF-47 | Split the one-file constants dump into focused modules for enums, built-in accounts, default categories, icon keys, currencies and app-wide values. `lib/core/constants.dart` is now a thin re-export barrel, and every consumer imports only the constants it uses; values, IDs and generated Drift defaults are unchanged. | `lib/core/constants/`; `lib/app/data/app_database.dart`; `flutter analyze`, `flutter test` |
| KF-48 | Replaced widget-returning helper methods in state classes with real private widget classes: bottom navigation, analytics pie centre/legend, dashboard type chips, history loader and swipeable history tile. All labels, semantics, keys, tooltips, routes, callbacks and rendered output are preserved. | `lib/app/widgets/app_bottom_bar.dart`, `lib/features/analytics/view/widgets/`, `lib/features/dashboard/view/widgets/type_chip.dart`, `lib/features/transactions/view/widgets/`; `test/responsive_layout_test.dart`, `test/dashboard_data_widget_test.dart`, `test/transaction_delete_widget_test.dart`, `test/transaction_history_loading_test.dart` |
| KF-49 | Fixed export truncation and persistence: CSV and JSON exports are saved as complete timestamped files in a user-visible `Expense Manager` folder (`Download/Expense Manager` on Android via MediaStore, `Documents/Expense Manager` elsewhere), then shared as file attachments instead of very large share text. Writes are staged through `.part` files so a failed write cannot leave a partial export. Android keeps a temporary shareable copy because share_plus shares file paths, not MediaStore URIs. Transactions and Backup screens share the same provider-owned service, filenames keep `.csv`/`.json`, and all existing filters still apply. | `lib/features/backup/data/export_file_writer.dart`, `lib/features/backup/data/export_share_service.dart`, `android/app/src/main/kotlin/com/expensemanager/expense_manager/MainActivity.kt`, `android/app/src/main/AndroidManifest.xml`, `lib/core/constants/app.dart`, `lib/app/state/app_provider.dart`, `lib/features/transactions/view/transaction_list_screen.dart`, `lib/features/backup/view/backup_screen.dart`; `test/export_share_service_test.dart`, `test/csv_export_test.dart`, `test/backup_roundtrip_test.dart` |
| KF-50 | First launch now opens an explicit auth chooser with Sign In, Create Account and Continue as Guest. Each choice shows a confirmation explaining sync versus local-only behavior. A guest opening sign-in from Settings or the dashboard now gets a warning that guest data is local only and will be offered an explicit choice after sign-in, rather than being silently deleted or uploaded. The choice is persisted with `auth_choice_made`, so later launches skip the chooser and sign-out returns to the guest app. | `lib/core/settings_keys.dart`, `lib/features/auth/state/auth_provider.dart`, `lib/features/auth/view/welcome_screen.dart`, `lib/features/auth/view/auth_dialogs.dart`, `lib/features/auth/view/auth_screen.dart`, `lib/features/dashboard/view/dashboard_screen.dart`, `lib/features/settings/view/settings_screen.dart`, `lib/main.dart`, `maestro/`; `test/first_run_auth_test.dart`, `test/responsive_layout_test.dart` |
| KF-51 | Exports no longer jump straight into the system share sheet. Each export is written first, then an **Export Ready** sheet shows the exact file name, save folder, record counts and size with **Done** and **Share File** actions. The same flow powers JSON, all CSV and filtered CSV from both Backup & Export and Transactions. | `lib/features/backup/data/export_result.dart`, `lib/features/backup/view/export_ready_sheet.dart`, `lib/features/backup/data/export_share_service.dart`, `lib/app/state/app_provider.dart`, `lib/features/backup/view/backup_screen.dart`, `lib/features/transactions/view/transaction_list_screen.dart`, `maestro/flows/phases/`; `test/export_share_service_test.dart`, `test/export_ready_sheet_test.dart` |
| KF-52 | Export follows the vertical-slice dependency rule: widgets pass only `ExportKind` to `AppProvider.prepareExport()`, which owns content selection, counts, labels, filenames and file writing through `BackupService`/`ExportShareService`. `ExportReadySheet` renders the returned result and forwards `AppProvider.shareExport()`; no repository, count or file logic remains in widgets. | `lib/features/backup/data/export_result.dart`, `lib/app/state/app_provider.dart`, `lib/features/backup/view/export_ready_sheet.dart`, `lib/features/backup/view/backup_screen.dart`, `lib/features/transactions/view/transaction_list_screen.dart`; `test/export_provider_test.dart`, `test/export_ready_sheet_test.dart` |
| KF-53 | All screens follow Widget → Provider → Repository → Local DB ↕ Sync Engine ↕ Cloud. Forms (transactions, filters, budgets, goals, recurring rules) send drafts/raw text; the provider owns money parsing, date composition, validation, recurring-rule creation and file picking. Analytics, accounts, budgets and goals receive precomputed read models instead of calculating in `build`. Lifecycle lock/sync side effects moved out of `AppShell` into `AppLifecycleCoordinator`. | `lib/core/money_input.dart`, `lib/features/analytics/domain/analytics_snapshot.dart`, `lib/features/accounts/domain/account_summary.dart`, `lib/features/budgets/domain/budget_progress.dart`, `lib/features/goals/domain/goal_progress.dart`, `lib/features/transactions/data/transaction_draft.dart`, `lib/features/transactions/data/attachment_picker.dart`, `lib/app/state/app_lifecycle_coordinator.dart`, `lib/app/state/app_provider.dart`, `lib/app/app_shell.dart`, `lib/features/**/view/*.dart`; `test/transaction_form_provider_test.dart`, `test/read_model_provider_test.dart` |
| KF-54 | Remaining widget-boundary violations are closed: auth credential rules and account currency fallback live in providers, recurring default dates come from `AppProvider`, and history paging state/async orchestration lives in `HistoryPagingController`. The list renders `PagingState` and forwards intents only. Undo is serialized after an in-flight soft delete, and controller callbacks are ignored after the list is disposed. | `lib/features/auth/state/auth_provider.dart`, `lib/features/auth/view/auth_screen.dart`, `lib/features/accounts/view/accounts_screen.dart`, `lib/features/recurring/view/recurring_screen.dart`, `lib/features/transactions/state/history_paging_controller.dart`, `lib/features/transactions/view/transaction_list_screen.dart`, `lib/app/state/app_provider.dart`; `test/auth_sign_out_test.dart`, `test/provider_policy_test.dart`, `test/transaction_history_loading_test.dart`, `test/transaction_delete_widget_test.dart` |
| KF-55 | A restore that beats a stale remote tombstone now reports how many outbox rows the merge re-queued, and `SyncProvider` immediately schedules another pass. Undo after swipe-delete therefore uploads the restored row in the same sync cycle instead of waiting for an unrelated change. | `lib/features/sync/domain/sync_engine.dart`, `lib/features/sync/state/sync_provider.dart`; `test/sync_engine_test.dart`, cloud `phase_02_transactions_crud.yaml` |
| KF-56 | Successful sign-in with guest rows asks **Sync Guest Data?** with **Sync Now** / **Not Now**. The snapshot is persisted before sign-in clears local rows, so a force-close at the prompt is treated as **Not Now**. **Not Now** leaves the rows off the cloud and restores them on the next sign-out; **Sync Now** imports them under the signed-in user so they queue for upload and clears the staged key. A failed sign-in discards the snapshot. The first-run cloud confirmation and guest-to-cloud warning copy were updated to match. | `lib/core/settings_keys.dart`, `lib/app/state/app_provider.dart`, `lib/features/auth/view/auth_screen.dart`, `lib/features/auth/view/auth_dialogs.dart`; `test/guest_handoff_test.dart`, `test/first_run_auth_test.dart`, `test/app_dialog_widget_test.dart`, `maestro/cloud_flows/guest_data_sync_prompt.yaml` |
| KF-57 | Swipe-to-delete Maestro steps in phases 2 and 10 now anchor on the transaction note with `direction: LEFT` instead of fixed viewport percentages. The offline edit in phase 10 changes row ordering after a cold restart, so the old 25% coordinate could miss the intended row and never open the confirmation dialog. | `maestro/flows/phases/phase_02_transactions_crud.yaml`, `maestro/flows/phases/phase_10_offline_persistence.yaml`, `maestro/generate_cloud_flows.py`; generated cloud variants |

## Build, backend setup, and bug reporting

### 1. Cloud test APK

```bash
# repo root; .env is gitignored
cp .env.example .env
# edit .env:
#   SUPABASE_URL=https://YOUR-PROJECT.supabase.co
#   SUPABASE_ANON_KEY=sb_publishable_xxxxx
flutter pub get
flutter build apk --release --dart-define-from-file=.env
```

- Output: `build/app/outputs/flutter-apk/app-release.apk`.
- Sanity check: `Settings → Cloud Account` shows **Sign In to Enable Sync**, not **Guest Mode — Cloud Not Configured in This Build**.
- If either value in `.env` is empty, or is wrapped in quotes, the build falls back to guest mode — write bare `KEY=value` lines and verify the Settings tile before starting cloud cases.
- For interactive debugging instead of an APK: `flutter run --dart-define-from-file=.env`.

### 2. Guest APK

```bash
flutter build apk --release
# or: flutter run   (no --dart-define / no --dart-define-from-file)
```

- Sanity check: Settings shows **Guest Mode — Cloud Not Configured in This Build**; dashboard banner reads **Cloud Not Configured**; sync status reads **Local Only**.
- CI builds this variant only.

### 3. Apply the Supabase migration

1. Supabase dashboard → **SQL Editor** → run `supabase/migrations/20261125000000_initial_schema.sql`, then `supabase/migrations/20261126000000_user_preferences.sql`. Both are idempotent and can be re-run.
2. Alternative with CLI linked to the project: `supabase link --project-ref <ref>` then `supabase db push`.
3. **Authentication → Providers** → enable Email (email/password sign-up). Create test users A and B.
4. Verify in **Table Editor** that `accounts`, `categories`, `transactions`, `budgets`, `category_budgets`, `goals`, `recurring_rules` and `user_preferences` exist and RLS is enabled on all eight.
5. Copy the project URL and publishable (anon) key into `.env` (step 1 above) and rebuild the cloud APK.
6. For the standard QA dataset, run `supabase/seed_test_user.sql` or `python3 supabase/reset_test_user.py` after creating test user A (`test@email.com`). Both reset only that user's seven synchronized tables and insert deterministic accounts, categories, transactions, budgets, a goal and a recurring rule. `reset_test_user.py` also clears the user's currency preference so QA starts from `INR`.

### 4. How to report a bug

Copy this block verbatim into the issue; do not paraphrase errors.

```
Title: [§XX] <one-line symptom>
Build mode: guest release APK | cloud release APK (--dart-define-from-file=.env) | flutter run debug | CI artifact
App version / commit:
Device + Android version:
Network state: airplane mode | Wi-Fi | mobile data | proxy/throttled
Supabase project (name only):              Test user: A / B / guest
Exact error text (copy/paste verbatim, including punctuation and numbers):
  <paste the full SnackBar / dialog / console text here>
Steps to reproduce:
  1.
  2.
  3.
Expected result (spec section + wording):
Actual result:
Screenshot / screen recording:
Logs: adb logcat -d | grep -i flutter   (attach full log, not a summary)
```

- Always state the **build mode** (guest vs cloud, release vs debug) and the **exact error text**; "sync failed" alone is not a valid report.
- Include the budget/CSV amounts in cents when reporting formatting bugs.

### 5. Appium end-to-end specs

The Maestro flows were removed. Device UI checks now live in `appium/`: Appium 4
with the UiAutomator2 driver, WebdriverIO and Mocha. They were written from
scratch against the labels the app exposes. Setup and commands are in
`appium/README.md`. Every spec clears app data and runs as a guest, so use a
guest debug build (no Supabase `--dart-define`):

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
cd appium && npm install && npm run setup
npm run appium            # terminal 1
npm test                  # terminal 2
```

| Spec | Coverage (App Details §) | Result |
|---|---|---|
| `01-onboarding-navigation` | First-run chooser, cancel/confirm Guest, empty dashboard, every tab, centre **+** from each tab (§§1, 20, 26) | PASS (5) |
| `02-transactions-crud` | Add income and expense, dashboard totals, history, search/clear, swipe-right edit, swipe-left delete with Cancel / Undo / confirm (§§1–4) | PASS (7) |
| `03-budget-warnings` | Save monthly budget, 75% warning, "Budget exceeded by ₹125.00" (§7) | PASS (3) |
| `04-offline-persistence` | Wi-Fi and data off: view, add, edit, delete; force-close and relaunch; changes persist; works after reconnect (§§15, 29) | PASS (4) |
| `05-theme-analytics` | Dark theme persists across restart; analytics totals for Week / Month / 3 Months / Year (§§5, 12) | PASS (3) |
| `06-accounts-categories` | Default accounts, add/rename/remove, per-account and combined balances, default account used for new transactions; custom category create/rename/archive (§§9, 22) | PASS (6) |
| `07-goals-recurring` | Goal create/progress/Add Money/edit/delete; recurring validation, create, pause/resume, generate, delete (§§10, 11) | PASS (11) |
| `08-backup-export` | JSON backup keys, Export Ready / Done / Share File, CSV format, filtered CSV, restore via the Android file picker (§§13, 14) | PASS (6) |
| `09-app-lock-landscape` | App Lock prompts for device verification, cancel leaves it off; landscape navigation and add (§§24, 26) | PASS (7); locked launch is opt-in with `DEVICE_PIN` (3 skipped) |
| `10-cloud-auth` | Chooser with cloud, confirmation Cancel, form validation, mode toggle; with `TEST_EMAIL`/`TEST_PASSWORD`: wrong password, sign in, restart keeps session, sign out to guest, guest hand-off Not Now / Sync Now (§20) | PASS (4 without credentials); 9 need a test account (not yet run) |
| `11-cloud-signup` | Create Account mode, duplicate address, new registration, first synced transaction (§20) | Needs `TEST_SIGNUP_EMAIL` (not yet run) |
| `12-cloud-sync` | Upload, offline edit/delete/add with "Offline • 3 changes will sync later", outbox across restart, reconnect, fresh-device pull without the tombstoned row (§§15–21, 29) | Needs a test account (not yet run) |

52 passed and 8 opt-in tests were skipped on `emulator-5554` (Android 13) against
a guest debug APK on 2026-12-01. Specs 01–09 also passed (52/52) as guest on a
cloud build (`--dart-define-from-file=.env`), and the 4 credential-free tests
in spec 10 passed there. The credentialed cloud tests have to be run by the
project owner against the hosted Supabase project. See `appium/README.md`.

**Bug found by Appium:** after clearing a history search and then editing a
transaction, returning to the list reopened the keyboard on the search field
and hid the bottom navigation bar. The Clear button called
`FocusScope.of(context).unfocus()`, which unfocuses the route's scope but leaves
the search field as that scope's remembered child, so the route pop
refocused it. It now unfocuses the field itself, and every push of the
transaction form goes through `pushWithoutFocus` (`lib/core/focus_utils.dart`).
The regression is covered by `test/search_focus_restore_test.dart`.

**Also found by Appium (accounts and recurring specs):**

- New transactions defaulted to the alphabetically first account rather than
  the account marked default. Adding an account named, for example,
  "Appium Wallet" silently made it the target of every new transaction.
  `TransactionUseCases` and the recurring rule editor now prefer the flagged
  default account. Covered by `test/transaction_form_provider_test.dart` and
  `test/recurring_editor_widget_test.dart`.
- Submitting an incomplete recurring rule showed its validation SnackBar on the
  page beneath the modal sheet, out of view, so the button appeared to do
  nothing. The message is now shown inline in the sheet. Covered by
  `test/recurring_editor_widget_test.dart`.

## TC-01 — Dashboard (§1)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-01-01 | Dashboard shows balance, income, expenses, budget, recent transactions, overview | Guest build; income + expenses in current month; 6 transactions | 1. Launch app. 2. Observe cards, budget bar, income-vs-expense chart, recent list. | All dashboard elements render with data; 5–10 recent transactions shown (implementation shows 6). | MANUAL ONLY |
| TC-01-02 | `Total Balance = Total Income − Total Expenses` | Cloud or guest build; add $1,000 income last month, $100 income this month, $40 expense this month | 1. Read **Total Balance**. 2. Read **Total Income** and **Total Expenses**. 3. Compute displayed income − displayed expenses and compare with balance. | Stated formula holds because all three cards now use all-time totals. See `test/dashboard_data_widget_test.dart`. | PASS |
| TC-01-03 | Monthly income/expense labels are honest about scope | Same data as TC-01-02 | 1. Observe card titles and subtitles. 2. Switch device date to next month and relaunch. 3. Observe labels again. | Card subtitles describe the all-time scope consistently; monthly figures remain on the budget/analytics screens. See `test/dashboard_data_widget_test.dart`. | PASS |
| TC-01-04 | Budget progress: budget / spent / remaining / % used | Monthly Budget $2,000; expenses $1,450 this month | 1. Open Dashboard. 2. Read budget card. | Shows $2,000 limit, $1,450 spent, $550 remaining, 72.5% used; progress bar matches. | MANUAL ONLY |
| TC-01-05 | Monthly income vs expense overview | Income $2,500 and expenses $1,450 this month | 1. Open Dashboard and view chart. | Two bars, green income and red expenses, heights proportional to values with labels. | MANUAL ONLY |
| TC-01-06 | Quick Add Transaction action | Dashboard visible | 1. Tap centre **+** FAB (or dashboard FAB). 2. Fill amount/category/account and save. | Add Transaction form opens; new transaction appears in recent list and totals update. | MANUAL ONLY |
| TC-01-07 | Empty dashboard state | Fresh install, no transactions | 1. Launch app. 2. Observe recent section and insights. | Empty state with title/message, zero-valued cards, no crash. | PASS |
| TC-01-08 | Interactive income vs expenses chart | Current-month income and expenses | 1. Tap either bar. 2. Read the tooltip/caption. 3. Tap the matching legend chip. | Bar highlights, tooltip and caption show the exact formatted value; chip opens Transactions filtered to that type. | PASS |
| TC-01-09 | Chart rendering does not freeze or exhaust memory | Large cent-denominated amounts on Home/Analytics | 1. Open Dashboard with income/expenses in the hundreds of thousands of cents. 2. Leave it idle. 3. Navigate to Analytics and back. | Grid uses a rounded interval based on the values; app stays responsive and is not killed by the OS for low memory. | PASS |

## TC-02 — Add Transaction (§2)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-02-01 | All required fields present; date defaults to today | Guest build; default accounts/categories seeded | 1. Open **+** form. 2. Inspect fields and default date. | Amount, type, category, account, note, date, time, optional attachment, recurring toggle; date = today, time = now. | MANUAL ONLY |
| TC-02-02 | Expense category list | Add form open, type = Expense | 1. Open category picker. 2. Compare with spec list. | Food, Travel, Shopping, Bills, Rent, Entertainment, Health, Education, Subscription, Other. | MANUAL ONLY |
| TC-02-03 | Income category list | Add form open, type = Income | 1. Switch type to Income. 2. Open category picker. | Salary, Freelance, Business, Investment, Gift, Other. | MANUAL ONLY |
| TC-02-04 | Save expense and update state | Account exists; $25.50 Food expense | 1. Enter amount 25.50, choose Food/Cash, note "Lunch", save. 2. Check history and dashboard. | Row appears immediately with category icon, note, account, amount, expense indicator; totals and budget update offline. | MANUAL ONLY |
| TC-02-05 | Save income and update state | $2,500 Salary to Bank | 1. Add income with note "Monthly Salary". 2. Check dashboard and account balance. | Income appears with income indicator; balance increases by $2,500. | MANUAL ONLY |
| TC-02-06 | Integer-cent precision | Add amount 0.01 and 1234.56 | 1. Save both. 2. Inspect list/CSV or export JSON. | No floating-point drift; values stored/displayed as 1 cent and 123456 cents. | PASS |
| TC-02-07 | Recurring toggle on add | Add form open | 1. Enable recurring toggle. 2. Save a $15 monthly Netflix expense. | Transaction is flagged recurring and a corresponding rule is visible in Settings → Recurring Rules. | MANUAL ONLY |
| TC-02-08 | Optional attachment and validation | Add form open | 1. Try attaching an image if a control exists. 2. Submit blank amount. 3. Submit amount with no account/category. | Attachment optional; invalid/incomplete submissions are rejected with a clear message; no crash. | MANUAL ONLY |

## TC-03 — Transaction History (§3)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-03-01 | Each row shows icon, category, note, date, account, amount, type indicator | At least 3 varied transactions | 1. Open **Transactions** tab. 2. Inspect rows. | All seven pieces of information visible; income/expense visually distinct. | MANUAL ONLY |
| TC-03-02 | Filters are combinable (type + category + account + range + amount) | Seed: Expense/Food/Cash $25, Expense/Food/Bank $40, Income/Salary/Bank $2500 | 1. Tap **Filters**. 2. Select Expense + Food + Cash, min $10 max $30. 3. Apply. | Only the $25 row remains; filter chip count updates; clearing filters restores all rows. | MANUAL ONLY |
| TC-03-03 | Date range includes both endpoints | Transactions on 1, 15 and 31 July | 1. Choose range 1 July–31 July. 2. Apply and count rows. | All three rows, including 31 July, are shown. See `test/repository_behavior_test.dart`. | PASS |
| TC-03-04 | Single-date filter | Transactions on 15 July and 16 July | 1. Open Filters and look for a single-date control. 2. Try to select only 15 July. | No dedicated single-date control; set From and To to the same day to select one day. This is documented rather than a defect. | PARTIAL |
| TC-03-05 | Search by note | Transaction with note "Lunch" and another with "Dinner" | 1. Type "Lunch" in search. 2. Clear and type "Dinner". | Matching note rows returned. See `test/repository_behavior_test.dart` and `test/filters_theme_budget_widget_test.dart`. | PASS |
| TC-03-06 | Search by category / account name | Food and Travel expenses | 1. Search "Food". 2. Search "Cash". | Relevant rows returned via category/account name resolution. | PASS |
| TC-03-07 | Search by amount | $25.00 and $250.00 transactions | 1. Search "25.00". 2. Search "250.00". | Correct rows returned; no false positives. | PASS |
| TC-03-08 | Paginated history | 60+ transactions, all unfiltered | 1. Open Transactions. 2. Scroll to the bottom repeatedly. | `infinite_scroll_pagination` loads the next page automatically; page size bounded; all 60 reachable. | PASS |
| TC-03-09 | Compact modern search/filter header | Any transaction history | 1. Open **Transactions**. 2. Observe search, **Filters** chip and result count. 3. Type a query, then apply filters. | Search field and Filters chip share one row with a filled rounded field and tuned filter chip; result count stays visible in the app bar; list begins directly below the row. | PASS |
| TC-03-10 | Card-style transaction rows | At least 3 transactions with distinct categories | 1. Open **Transactions**. 2. Inspect rows in light and dark mode. | Each row is a separated rounded card with a tinted category icon and a colour-coded amount badge; swipe-to-edit/delete and tap-to-open still work. | PASS |
| TC-03-11 | Sort order applies to paged and live history | Five rows inside/outside a July filter range | 1. Apply the range. 2. Choose **Amount High To Low**, **Amount Low To High** and **Oldest First**. | Bounded pages and the live stream both return only in-range rows in the selected order. See `test/transaction_sort_date_filter_test.dart`. | PASS |

## TC-04 — Edit & Delete (§4)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-04-01 | Edit via swipe/tap, values persisted | Transaction "Lunch $25" | 1. Swipe row right (or tap row). 2. Change amount to $30 and note to "Late lunch". 3. Save and reopen row. | Editor prefilled; saved values appear in history after restart. | MANUAL ONLY |
| TC-04-02 | Edit updates balance and budget | Monthly Budget $100; $25 expense | 1. Edit expense to $50. 2. Check Dashboard and Budgets. | Balance decreases by additional $25; spent becomes $50; progress recalculated. | MANUAL ONLY |
| TC-04-03 | Edit updates analytics and insights | Analytics screen already open with known totals; $25 expense | 1. Open Analytics, note totals. 2. Navigate to Transactions and edit to $50. 3. Return to the **same Analytics screen** (do not relaunch). | Analytics totals, category breakdown and insights reflect $50 via `AppProvider.dataRevision`. See `test/dashboard_data_widget_test.dart`. | PASS |
| TC-04-04 | Delete with confirmation | Transaction present | 1. Swipe row left. 2. Tap **Cancel** in confirmation. 3. Swipe left again and confirm **Delete**. | Cancel keeps row; confirm removes row from history and offers Undo. | MANUAL ONLY |
| TC-04-05 | Undo restores deleted transaction | Row just deleted, snackbar visible | 1. Tap **Undo** before snackbar expires. 2. Check history and totals. | Row reappears with original values; totals restored. | MANUAL ONLY |
| TC-04-06 | Delete updates all aggregates and soft-delete state | $100 expense; totals currently include it | 1. Delete and confirm. 2. Check totals, analytics (after fresh launch), and row in local DB/JSON export. | Aggregates update; tombstone kept locally (`deletedAt` set, `pendingDelete`), not a hard delete. | PASS |

## TC-05 — Analytics (§5)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-05-01 | Monthly income, expenses, net savings, savings rate | Income $2,500, expenses $1,450 this month | 1. Open **Analytics**. 2. Read summary cards. | Income $2,500, expenses $1,450, net $1,050, savings rate 42%. | MANUAL ONLY |
| TC-05-02 | Range switch Week / Month / 3 Months / Year | Transactions across last 400 days | 1. Switch through all four segments. 2. Observe totals and trend header after each. | Each range recomputes totals/trend for the selected period; no stale data or crash. | MANUAL ONLY |
| TC-05-03 | Category-wise expenses pie/donut with names/legend | Expenses in Food, Travel, Bills | 1. Open Analytics and inspect pie chart. 2. Try to identify which slice is which category. | Slices are accompanied by a tappable legend with category names and values. See `test/dashboard_data_widget_test.dart`. | PASS |
| TC-05-04 | Daily/weekly/monthly trend x-values unique and ordered | 3+ transactions in one bucket, Year range | 1. Switch range to **Year**. 2. Inspect trend line points/x-axis. | One point per time bucket in chronological order; no duplicate x-values. See `test/domain_calculations_test.dart`. | PASS |
| TC-05-05 | Category totals match seeded data | Food $25 + $40, Travel $15 this month | 1. Open Analytics. 2. Compare category totals with source transactions. | Food $65, Travel $15; no income counted as expense; net savings = income − expenses. | MANUAL ONLY |
| TC-05-06 | Refresh after external edit/delete | Analytics open; edit transaction in another tab | 1. Open Analytics. 2. Edit/delete a transaction via Transactions. 3. Return without relaunching. | Charts refresh to new values through `dataRevision`; see `test/dashboard_data_widget_test.dart`. | PASS |
| TC-05-07 | Pull-to-refresh has no async setState crash | Analytics open with data | 1. Pull down to refresh. 2. Observe logcat/console and refreshed values. | No `setState() callback argument returned a Future` error; spinner completes and values stay correct. | PASS |
| TC-05-08 | Interactive donut and trend charts | Expenses in several categories; income and expenses in several buckets | 1. Tap a donut slice or legend chip. 2. Tap the trend line. 3. Toggle Income/Expenses legend chips. | Selected slice expands and center shows its category/value; trend tooltip shows bucket, series and value; toggling hides/shows series without leaving an empty state crash. | PASS |

## TC-06 — Smart Insights (§6)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-06-01 | Insights derived from local data, not hard-coded | Fresh install, no data → then add varied transactions | 1. Note empty insight state. 2. Add income/expenses across categories. 3. Reopen Dashboard. | Insight text changes with data; no generic placeholder appears when data exists. | MANUAL ONLY |
| TC-06-02 | "Spent X% more this week than last week" | Last week $100 expenses, this week $120 | 1. Seed dates accordingly. 2. Open Dashboard insights. | Insight reports 20% more with correct direction; if spending falls, a decrease insight appears. See `test/domain_calculations_test.dart`. | PASS |
| TC-06-03 | "Food is your highest expense category this month" | Food $300, Travel $100, Bills $50 this month | 1. Seed transactions. 2. Check insights. | Food named as highest expense category with correct amount. See `test/domain_calculations_test.dart`. | PASS |
| TC-06-04 | "You have spent 75% of your monthly budget" | Budget $200, expenses $150 this month | 1. Set budget and expenses. 2. Check insights. | 75% figure shown and matches budget card. See `test/domain_calculations_test.dart`. | PASS |
| TC-06-05 | Average daily spending / month-over-month decrease | $540 spent over 30 days; previous month $600 | 1. Seed transactions. 2. Check insights. | Average daily spending shows $18; decrease of 10% vs last month (or no misleading statement). See `test/domain_calculations_test.dart`. | PASS |

## TC-07 — Monthly Budget (§7)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-07-01 | Configure monthly budget and progress | Fresh install | 1. Open **Budgets**. 2. Set $2,000 for current month. 3. View Dashboard. | Budget card shows limit, spent, remaining, percentage and progress bar. | MANUAL ONLY |
| TC-07-02 | Budget math with several expenses | Budget $1,000; expenses $250 + $150 + $100 | 1. Add expenses. 2. Read budget card. | Spent $500, remaining $500, used 50%. | PASS |
| TC-07-03 | Warnings at 50/75/90/100% | Budget $1,000; app launched with $0 spent, notifications enabled, permission granted | 1. Without restarting, add $500 expense. 2. Add $250, then $150, then $100 more. 3. Observe warnings/notifications after each. | Warning at each crossed threshold, e.g. "You have used 90% of your July budget." Threshold checks run on every provider refresh and dedupe by threshold; see `test/domain_calculations_test.dart` and `test/filters_theme_budget_widget_test.dart`. | PASS |
| TC-07-04 | Over-budget message formatting | Budget $1,000; expenses $1,125 | 1. Restart app so warning logic runs. 2. Read over-budget text. | "Budget exceeded by ₹125.00." Text uses formatted currency rather than raw cents; see `test/domain_calculations_test.dart`. | PASS |
| TC-07-05 | Budget scoped to month | Budget set for July; device date moved to August | 1. Set July budget. 2. Change device date to August and relaunch. 3. Observe budget state. | New month starts with fresh/unset budget; July history intact. | MANUAL ONLY |
| TC-07-06 | Remove/zero budget | Existing monthly budget | 1. Set budget to 0 or remove it. 2. Check Dashboard. | No budget warning; progress card shows unset state, no division-by-zero crash. | PASS |

## TC-08 — Category Budgets (§8)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-08-01 | Create per-category budgets | Food $400, Travel $150 for current month | 1. Open **Budgets**. 2. Add both category budgets. | Both appear with their limits for the current month. | MANUAL ONLY |
| TC-08-02 | Independent progress tracking | Food $400, Travel $150; $200 Food and $120 Travel expenses | 1. Add expenses. 2. Inspect each category budget row. | Food 50%, Travel 80%; monthly overall budget unaffected by per-category settings. | MANUAL ONLY |
| TC-08-03 | Edit category budget limit | Food budget $400 → $300 | 1. Edit Food budget. 2. Check progress. | New limit applied immediately; progress recalculated against $300. | MANUAL ONLY |
| TC-08-04 | Delete/archive category budget | Existing category budget | 1. Remove or archive budget. 2. Check Budgets/Dashboard. | Category budget removed from tracking; monthly budget and transactions remain. | MANUAL ONLY |

## TC-09 — Accounts & Wallets (§9)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-09-01 | Default accounts present | Fresh install | 1. Open Settings → **Accounts & Wallets**. | Cash, Bank Account, Credit Card, Wallet, Savings Account available. | PASS |
| TC-09-02 | Add and edit an account | Account screen open | 1. Add custom "Investment Bank" of type bank. 2. Rename/change type/currency. 3. Relaunch. | Account persists with edited fields. | MANUAL ONLY |
| TC-09-03 | Every transaction belongs to an account | Add form open | 1. Try saving a transaction without an account. 2. Save with an account. | Missing account blocks save; saved row shows chosen account in history. | MANUAL ONLY |
| TC-09-04 | Individual account balances | Cash +$100 income, −$30 expense; Bank +$2,500 income | 1. Open Accounts screen. 2. Read balances. | Cash $70, Bank $2,500; other accounts $0. | MANUAL ONLY |
| TC-09-05 | Combined Balance across accounts | Same data as TC-09-04 | 1. Compare Accounts combined total with Dashboard balance. | Combined = $2,570 and matches Dashboard **Total Balance** (subject to KF-01 labelling). | MANUAL ONLY |

## TC-10 — Recurring Transactions (§10)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-10-01 | Create Rules for all frequencies | Settings → **Recurring Rules** | 1. Create Daily, Weekly, Monthly and Yearly rules (e.g. Netflix $15 Monthly). 2. Relaunch and inspect list. | All four frequencies saved and displayed with amount/category/account. | MANUAL ONLY |
| TC-10-02 | Automatic creation/identification on due date | Monthly rent rule due tomorrow; app left open across the trigger time | 1. Keep app open past due date. 2. Check Transactions. 3. Force-stop/relaunch and check again. | Generation is deterministic and duplicate-free via `test/repository_behavior_test.dart`; automatic creation while the app remains open for days is still a manual device check. | PARTIAL |
| TC-10-03 | "Rent due tomorrow" reminder | Monthly rent rule due tomorrow; Android 13+ device | 1. Create Rule. 2. Wait until next day without launching app. 3. Check notification shade. | Reminder scheduling is implemented; actual notification delivery needs an Android 13+ device check with permission granted. | MANUAL ONLY |
| TC-10-04 | No duplicate transactions on repeated launches | Active monthly rule already generated | 1. Launch app three times; tap manual generate if available. 2. Count generated rows. | One transaction per due date, no duplicates. | MANUAL ONLY |
| TC-10-05 | Edit/deactivate rule | Active rule | 1. Change amount/frequency. 2. Deactivate rule. 3. Advance date and relaunch. | Edited rule used for future generation; deactivated rule generates nothing. | MANUAL ONLY |

## TC-11 — Savings Goals (§11)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-11-01 | Create goal with all fields | Settings → **Savings Goals** | 1. Add "New Laptop", target $1,500, saved $850, target date next year. 2. Save. | Goal card shows name, target, saved, progress ~57%, date. | MANUAL ONLY |
| TC-11-02 | Icon picker on goal form | Goal editor open | 1. Look for an icon selector. 2. Try to choose a flight/home icon. | An icon can be chosen and persists. Icon picker implemented; visual device check recorded separately. | MANUAL ONLY |
| TC-11-03 | Progress and contributions | Goal target $1,500, saved $850 | 1. Tap **Add Money**, contribute $150. 2. Check progress. | Saved becomes $1,000; progress recalculated (66.7%); no over-target crash. | MANUAL ONLY |
| TC-11-04 | Editing a goal preserves its icon | Goal with non-default icon (e.g. imported from backup) | 1. Edit the goal name and save. 2. Observe icon. | Icon is preserved on edit; `test/backup_roundtrip_test.dart` covers icon round-tripping. | MANUAL ONLY |
| TC-11-05 | Delete goal | Existing goal | 1. Tap **Delete**. 2. Relaunch. | Goal removed; transactions/accounts untouched. | MANUAL ONLY |

## TC-12 — Theme System (§12)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-12-01 | Light, Dark, System Default available | Settings → Appearance | 1. Switch through all three segments on Dashboard and Analytics. | Each mode applies consistently; text contrast readable. See `test/filters_theme_budget_widget_test.dart` and `test/theme_contrast_test.dart`. | PASS |
| TC-12-02 | Theme preference survives restart | Theme set to Dark | 1. Force-stop app. 2. Relaunch. | Dark theme still active; preference persistence is asserted in `test/filters_theme_budget_widget_test.dart`. | PASS |
| TC-12-03 | System Default follows OS setting | Theme = System Default | 1. Change Android display from light to dark and back. 2. Observe app. | App follows system each time without restart. OS-level toggle remains a manual device check. | MANUAL ONLY |
| TC-12-04 | No theme flash / crash on cold start | Any theme | 1. Kill app, relaunch, observe first frame. | No white flash with dark content, no crash. | MANUAL ONLY |
| TC-12-05 | Modern appearance picker | Settings → Appearance | 1. Observe the Appearance card. 2. Switch between System Default, Light and Dark. | Full-width segmented control with mode icons and tinted palette header; each choice applies immediately and remains accessible to Maestro/widget tests. | PASS |
| TC-12-06 | No white-on-light text | Theme = Light | 1. Switch to Light. 2. Inspect app bar titles, list rows, chips, dialogs, snackbars and tooltips on every tab. | All foreground text is dark enough to read; no label inherits white from a button or tooltip text theme. | PASS |

## TC-13 — JSON Backup & Restore (§13)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-13-01 | Export envelope matches spec | Data seeded: transactions, categories, accounts, budgets, goals, category budgets, recurring rules; theme Dark | 1. Settings → Backup & Export → **Export JSON Backup**. 2. Review the **Export Ready** summary, tap **Share File**, and inspect the saved JSON keys. | `version`, `transactions`, `categories`, `accounts`, `budgets`, `goals`, `settings` present; `categoryBudgets` and `recurringRules` included in complete data. See `test/backup_roundtrip_test.dart`. | PASS |
| TC-13-02 | Invalid backup rejected before data changes | Local data with known values; malformed JSON file ready | 1. Restore a backup with unsupported version, negative amount, bad type, missing `goals`. 2. Check local data. | Each rejected with validation message; no row modified. | PASS |
| TC-13-03 | Restore valid backup | Valid exported backup; local data different | 1. Restore. 2. Compare transactions/accounts/categories/budgets/goals. | Data replaced with backup contents; success snackbar shown. `test/backup_roundtrip_test.dart` compares restored rows; the snackbar remains a device spot-check. | PASS |
| TC-13-04 | Category Budgets and recurring rules survive round-trip | Export with Food $400 budget and monthly Netflix rule, then clear local data | 1. Restore the export. 2. Open Budgets and Recurring Rules. | Both restored. See `test/backup_roundtrip_test.dart`. | PASS |
| TC-13-05 | Exported themeMode honoured on restore | Export made in Dark mode; device now in Light mode | 1. Restore backup. 2. Check Appearance. | Theme becomes Dark. See `test/backup_roundtrip_test.dart`. | PASS |
| TC-13-06 | Restored rows queue for upload | Cloud build signed in as User A; restore valid backup while online | 1. Restore. 2. Check sync status and cloud table. | Restored rows are `pendingCreate`, queue an outbox entry for every table, and upload on the next sync. See `test/backup_roundtrip_test.dart` and `test/sync_engine_test.dart`. | PASS |
| TC-13-07 | Restore failure leaves data intact | Backup with one invalid transaction among valid rows | 1. Attempt restore. 2. Re-open Transactions. | Validation error displayed; local rows unchanged (atomic pre-validation). | PASS |
| TC-13-08 | Export summary explains the backup | Seeded data with transactions and supporting records | 1. Tap **Export JSON Backup**. 2. Read the **Export Ready** sheet. 3. Tap **Done**. | Sheet shows file name, `Download/Expense Manager` or `Documents/Expense Manager` folder, exact transaction/supporting-record counts and file size; no share sheet opens and **Done** only closes the sheet. See `test/export_ready_sheet_test.dart` and `test/export_share_service_test.dart`. | PASS |

## TC-14 — CSV Export (§14)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-14-01 | CSV header and row format | Two transactions: 2026-07-01 expense Food Cash 25 "Lunch"; 2026-07-02 income Salary Bank 2500 "Monthly Salary" | 1. Settings → Backup & Export → **All Transactions as CSV**. 2. Inspect file. | Header `Date,Type,Category,Account,Amount,Note`; rows in spec format with plain amounts. See `test/csv_export_test.dart`. | PASS |
| TC-14-02 | All-transactions export not truncated | 60 transactions | 1. Export all CSV from Backup screen. 2. Count rows. | All 60 rows present. The exporter queries `allActive()` directly; see `test/csv_export_test.dart`. | PASS |
| TC-14-03 | Filtered export includes all matching rows | 60 July expenses; apply July + Expenses + Food filter (60 matches) | 1. From Transactions tap export icon, or Backup → **Filtered Transactions as CSV**. 2. Count rows. | 60 rows exported. `test/csv_export_test.dart` asserts all 60 rows despite a 20-row UI page. | PASS |
| TC-14-04 | Filters applied to CSV match on-screen filters | Mixed type/category/account data | 1. Apply Expense + Food + July. 2. Export Filtered CSV. 3. Compare with on-screen "N shown". | Same set of rows; the header uses the full filtered count (`TransactionRepository.count`). See `test/csv_export_test.dart` and `test/filters_theme_budget_widget_test.dart`. | PASS |
| TC-14-05 | Notes with commas/quotes and currency formatting | Note "Lunch, then coffee", amount 12.34 | 1. Export CSV. 2. Open in spreadsheet. | Fields parse into correct columns; no broken rows. CSV escaping is produced by the `csv` package; spreadsheet rendering remains a manual check. | MANUAL ONLY |
| TC-14-06 | Filtered/all CSV summary is explicit | Mixed transaction history with an active filter | 1. Tap the Transactions export icon. 2. Read the **Export Ready** sheet and tap **Done**. 3. Export all CSV from Backup & Export. | First sheet says "in Current Filter"; second says "in All History". Both show folder, file name, size and **Share File**; neither shares until that button is tapped. See `test/export_ready_sheet_test.dart` and Maestro `phase_03`/`phase_09`. | PASS |

## TC-15 — Offline-First Architecture (§15, critical)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-15-01 | Local data displayed immediately with no network | Guest build; 20 local transactions | 1. Enable airplane mode. 2. Force-stop and launch app. 3. Time to first dashboard render. | Dashboard with local data appears immediately from encrypted local DB; no spinner waiting on cloud. | MANUAL ONLY |
| TC-15-02 | Full CRUD offline | Guest or cloud build, airplane mode on | 1. Add, edit and delete transactions offline. 2. Force-stop/relaunch offline. | All changes persisted and visible; no error dialogs. | MANUAL ONLY |
| TC-15-03 | Cloud build signed out behaves local-only | Cloud APK, no sign-in, airplane mode on | 1. Launch and perform CRUD. 2. Check sync tile. | Reads **Local Only** / guest state; no network attempts. | MANUAL ONLY |
| TC-15-04 | UI does not wait for network before first render | Cloud APK signed in as User A; network unreachable (airplane mode or firewall/proxy blackhole) | 1. Force-stop app. 2. Launch and time first dashboard render. | Local dashboard renders before sync work; startup sync is scheduled after the first frame. Verified by the configured-APK Maestro cloud relaunch. | PASS |
| TC-15-05 | Network calls cannot hang forever | Cloud APK signed in; use proxy that accepts connection but never responds | 1. Launch app and tap sync. 2. Wait 60 seconds. | HTTP timeout surfaces a failure and UI stays usable. Timeouts are configured in the datasource/auth paths; a blackhole-proxy timing check remains manual. | MANUAL ONLY |
| TC-15-06 | Sync failure does not block offline work | Cloud APK signed in, network blackholed after TC-15-05 | 1. Add/edit/delete while sync cannot complete. 2. Observe UI. | UI remains fully interactive; changes queued locally. | MANUAL ONLY |

## TC-16 — Local → Cloud Synchronization (§16)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-16-01 | Sync metadata fields exist | Cloud build signed in; one new transaction | 1. Add Transaction. 2. Inspect JSON export / Supabase row. | `id`, `userId`, `createdAt`, `updatedAt`, `deletedAt`, `syncStatus` present. Repository and sync-engine tests assert these wire fields; see `test/repository_test.dart` and `test/sync_engine_test.dart`. | PASS |
| TC-16-02 | New row marked pendingCreate then synced | Cloud APK signed in, online | 1. Add $9 expense. 2. Observe status immediately, then after sync. | Immediately `pendingCreate`, then `synced` after upload and queued outbox entry cleared. | PASS |
| TC-16-03 | Edit/delete produce pendingUpdate / pendingDelete | Synced transaction exists | 1. Edit amount. 2. Delete another synced row. 3. Observe statuses before sync completes. | Correct pending statuses and outbox entries for both. See `test/repository_test.dart` and `test/repository_behavior_test.dart`. | PASS |
| TC-16-04 | Upload after reconnect | Cloud APK signed in, airplane mode; 3 new transactions | 1. Add 3 rows offline. 2. Restore network and wait for sync. 3. Query Supabase `transactions` for User A. | All 3 rows present with correct `user_id` and values. Covered by `integration_test/offline_sync_test.dart` and the cloud phase-10 Maestro flow. | PASS |
| TC-16-05 | `failed` sync state assigned on rejection | Supabase SQL editor: temporarily `revoke insert on public.transactions from authenticated` (restore after test); 2 queued rows | 1. Trigger sync. 2. Check sync status. | Status becomes "Sync Failed"/`failed` with visible reason. Verified by `test/sync_engine_test.dart`. | PASS |
| TC-16-06 | One failed item does not abort the batch | As TC-16-05 but one queued account row and one transaction row, only transaction insert rejected | 1. Trigger sync. 2. Check whether account row uploaded. | Valid rows still upload and clear from outbox. Verified by `test/sync_engine_test.dart`. | PASS |
| TC-16-07 | Cloud Rows Always Use Synced Status | Cloud build signed in, online; create, edit and soft-delete a row | 1. Sync once. 2. Inspect pushed rows in Supabase. | `sync_status` is `synced` for every cloud row, including tombstones; pending statuses stay local. Verified by `test/sync_engine_test.dart` and `test/sync_clean_architecture_test.dart`. | PASS |

## TC-17 — Cloud → Local Synchronization (§17)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-17-01 | `lastSyncAt` stored and displayed | Cloud APK signed in, online | 1. Sync once. 2. Check Settings → Synchronization line. | Timestamp is stored from the cloud watermark and shown in Settings; it advances after later syncs. See `test/sync_engine_test.dart`. | PASS |
| TC-17-02 | Incremental pull uses updated-after-last-sync | Two devices A1 and A2 signed in as same User A | 1. On A1 add row. 2. On A2 sync once, then sync again with no changes. 3. Observe network/rows. | New row appears after first sync; the watermark comes from remote `updated_at` and the second sync skips older rows. See `test/sync_engine_test.dart`. | PASS |
| TC-17-03 | `lastSyncAt` reset on sign-in/out | Device with User A data synced; then User B account available | 1. Note lastSyncAt. 2. Sign Out; sign in as User B. 3. Check lastSyncAt and rows. | lastSyncAt cleared/reset so User B performs a full pull. Verified by `test/sync_engine_test.dart` account-switch regression. | PASS |
| TC-17-04 | Dashboard aggregates update after cloud pull | User A's device A1 has old totals; device A2 adds $500 income remotely | 1. On A1 pull changes. 2. Check Dashboard cards. | Balance/income/expenses reflect pulled row. Verified by provider refresh after pull in the cloud Maestro suite. | PASS |
| TC-17-05 | Pulled tombstones stay deleted locally | Row deleted on A1 and synced | 1. Sync on A2. 2. Check history and restart. | Deleted row does not reappear; tombstone respected. See `test/sync_engine_test.dart` — `soft delete pushes a tombstone and the pull cannot resurrect it`. | PASS |

## TC-18 — Sync Conflict Handling (§18, required field-level merge)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-18-01 | Non-conflicting field edits merge | Two devices A and B with same base transaction (note "old", $10) | 1. A changes note to "new note"; B changes amount to $25. 2. Sync both. | Note "new note" and amount $25 both survive. | PASS |
| TC-18-02 | Field changed on only one side wins | Same base row; B edits note only | 1. Sync A unchanged, B edited. 2. Inspect merged row. | Remote note accepted; amount unchanged. | PASS |
| TC-18-03 | Same-field conflict uses field-level LWW | A edits note at T1, B edits same note at T2>T1 | 1. Sync. 2. Inspect note. | Later revision wins for that field only; conflict recorded. | PASS |
| TC-18-04 | Equal timestamps use deterministic device tie-breaker | Two revisions with identical timestamps, deviceIds Z and A | 1. Resolve. 2. Inspect result. | The lexicographically larger device id wins deterministically on both devices; `test/conflict_resolver_test.dart` uses local device Z against remote device A. | PASS |
| TC-18-05 | Delete wins over simultaneous edits | A edits row; B deletes same row | 1. Sync both. 2. Inspect history. | Row stays deleted; no resurrection. | PASS |
| TC-18-06 | Malformed revision metadata does not crash | Cloud row with invalid `field_revisions` JSON | 1. Pull row on device. 2. Observe behavior. | Metadata treated as empty; app does not crash; data still shows. | PASS |

## TC-19 — Syncing Deleted Records (§19)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-19-01 | Delete sets tombstone, not hard delete | Synced transaction | 1. Delete and confirm. 2. Inspect local DB/JSON before sync. | Row retained with `deletedAt` set and `pendingDelete`. | PASS |
| TC-19-02 | Tombstone syncs to cloud | Deleted row in cloud build, online | 1. Sync. 2. Query Supabase row. | Cloud `deleted_at` set; row still present server-side (soft delete). See `test/sync_engine_test.dart`. | PASS |
| TC-19-03 | Deleted row stays gone after next pull | Same as TC-19-02 | 1. Force sync / restart / pull again. 2. Check Transactions. | Row does not reappear locally. See `test/sync_engine_test.dart` — pull cannot resurrect a tombstone. | PASS |
| TC-19-04 | Undo before sync cancels pendingDelete | Row just deleted, offline, undo snackbar visible | 1. Tap Undo. 2. Go online, sync. | Row restored, `deletedAt` cleared, and the restore is pushed with bumped `deletedAt` provenance. See `test/repository_behavior_test.dart` and `test/sync_engine_test.dart`. | PASS |
| TC-19-05 | Totals exclude tombstoned rows | $100 expense deleted | 1. Check Dashboard after delete and after restart. | Income/expense/balance totals exclude deleted row. | PASS |

## TC-20 — Authentication (§20) — includes security/privacy case

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-20-01 | Email/password sign-in | Cloud APK, test user A created, online | 1. Settings → Cloud Account → **Sign In**. 2. Enter credentials. | Signed In state with user label; sync tile becomes active. Covered by `cloud_bootstrap_sign_in.yaml` and `sign_in_sign_out.yaml`. | PASS |
| TC-20-02 | Logout returns to local-only state, including offline | Signed In as User A; optionally offline with queued edits | 1. Tap **Sign Out**. 2. Check Cloud Account tile, sync status and a cold restart. | Signed out even when the remote revoke cannot be reached; no unhandled exception/force close; local data stays viewable; no cloud writes; guest state persists after restart. Covered by `test/auth_sign_out_test.dart` and `sign_in_sign_out.yaml`. | PASS |
| TC-20-03 | Bad credentials show actionable error | Sign-in screen, online | 1. Enter wrong password. 2. Read message. | "Email or password is incorrect" style message (no raw stack trace). | PASS |
| TC-20-04 | Unconfirmed email message | Test user with unconfirmed email | 1. Attempt sign-in. 2. Read message. | Message tells user to confirm email. | PASS |
| TC-20-08 | Invalid email address message | Cloud sign-up screen, online | 1. Enter an address Supabase rejects. 2. Read message. | Friendly "email address is not accepted" message, not a raw `AuthApiException`. | PASS |
| TC-20-05 | Guest/local-only mode | Guest APK installed | 1. Launch, add transactions, restart. 2. Tap cloud banner. | Everything works locally; screen explains cloud unavailable; nothing sent over network. | MANUAL ONLY |
| TC-20-06 | **Security/privacy: cross-user isolation** | Cloud APK, User A (`test@email.com`) and User B (`testa@email.com`) exist | 1. Sign out of A. 2. Sign In as **User B** on the same device without closing the app. 3. Wait for sync. 4. Inspect cloud rows and User B's history. | Both accounts reach **Synced**; A's rows stay owned by A and are never visible to B or uploaded under B's id. Owner-scoped default ids prevent RLS upsert collisions on the second account. Verified on `emulator-5554` with a two-account Maestro flow plus `test/repository_behavior_test.dart` and `test/sync_engine_test.dart`. | PASS |
| TC-20-07 | Server-side RLS boundary independent of client | Supabase SQL Editor; rows correctly owned by A and B | 1. Query `public.transactions` as authenticated B (`select *` in SQL editor won't simulate JWT; use a second device signed in as B). 2. Try direct PostgREST select of A's id from B's session. | RLS policies return zero rows from A to B on all seven tables; anon has no table privileges. | MANUAL ONLY |

## TC-21 — Sync Status (§21)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-21-01 | Status labels for synced/syncing/pending | Cloud APK signed in, online | 1. Add a transaction. 2. Watch Dashboard chip and Settings → Synchronization. | Shows ✓ Synced / ↻ Syncing... / "N Changes Waiting" appropriately. Verified in the cloud Maestro suite and `test/sync_engine_test.dart`. | PASS |
| TC-21-02 | Pending count while offline | Airplane mode, 3 local changes | 1. Check status chip. | "Offline • 3 changes will sync later" or equivalent pending-count status. | PASS |
| TC-21-03 | Status changes when connectivity is lost | Cloud APK signed in and synced; toggle airplane mode ON without restarting | 1. Toggle airplane mode. 2. Observe status within seconds. | Status switches to Offline/pending. Verified in the cloud Maestro phase-10 flow. | PASS |
| TC-21-04 | Sync errors displayed | Force sync rejection per TC-16-05 | 1. Trigger sync. 2. Observe status/snackbar. | `SyncState.failed` is surfaced as "Sync Failed" with pending count; asserted in `test/sync_engine_test.dart`. | PASS |
| TC-21-05 | CRUD while status is stale/offline | Cloud APK, airplane mode, stale "Synced" label | 1. Add/edit/delete transactions. 2. Check they persist and appear. | Operations succeed regardless of status label. | MANUAL ONLY |

## TC-22 — Custom Categories (§22)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-22-01 | Create custom category with name/icon/type/color | Settings → Custom Categories | 1. Create "Coffee" expense category with an icon and color. 2. Use it on a transaction. | Category appears in pickers with chosen icon/color. See `test/filters_theme_budget_widget_test.dart` and `test/repository_behavior_test.dart`. | PASS |
| TC-22-02 | Color picker available | Category editor open | 1. Look for a color control. 2. Try changing color. | Optional color swatches are shown in the category editor and saved via `colorValue`. See `lib/features/categories/view/categories_screen.dart`. | PASS |
| TC-22-03 | Editing category preserves color | Custom Category with a non-default color | 1. Edit name/type and save. 2. Observe icon/color in list and transactions. | Color unchanged. See `test/repository_behavior_test.dart` — custom category colour preservation. | PASS |
| TC-22-04 | Archive custom category | Custom Category in use | 1. Archive it. 2. Check add-form picker and existing transactions. | Not offered for new transactions; historical transactions still display name/icon. | MANUAL ONLY |
| TC-22-05 | Income vs expense category type separation | Create custom income and expense categories | 1. Open add form with each type. 2. Verify lists. | Each type only shows its own categories plus defaults. | MANUAL ONLY |

## TC-23 — Notifications (§23)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-23-01 | Runtime notification permission requested on Android 13+ | Fresh install on Android 13+; notifications toggle ON in app | 1. Launch app and enable app notifications setting. 2. Check Android Settings → Notifications for this app. | Permission is requested through the plugin on Android 13+ before notifications are expected. The OS prompt itself still needs a device check. | MANUAL ONLY |
| TC-23-02 | Budget notification at threshold | Budget $100, 80% spent, permission granted | 1. Restart app so warning logic runs. 2. Check notification shade. | "80% of your monthly budget has been used." (or equivalent threshold alert) appears once. | MANUAL ONLY |
| TC-23-03 | Recurring "rent due tomorrow" notification | Monthly rent rule due tomorrow | 1. Create Rule, leave app closed overnight. 2. Check notification shade next morning. | Local reminder is scheduled for active rules; actual delivery depends on OS notification permission and needs an overnight device check. | MANUAL ONLY |
| TC-23-04 | No duplicate/unnecessary notifications | Same threshold crossed twice after restart | 1. Cross 50% again on next launch. 2. Count notifications. | Dedupe prevents repeated alerts for the same threshold. | PASS |
| TC-23-05 | App notification toggle | Settings → Budget Notifications | 1. Toggle OFF, cross a threshold, restart. 2. Toggle ON, cross next threshold. | No notifications while OFF; alerts resume while ON. | MANUAL ONLY |

## TC-24 — App Security (§24)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-24-01 | Device credential confirmation when enabling | Disposable install; Settings → App Lock OFF; device PIN set | 1. Turn App Lock ON. 2. Confirm with the device PIN/pattern/password/biometric. | Lock enables only after OS confirmation; no app-specific PIN dialog. | PASS |
| TC-24-02 | Failed confirmation must NOT enable lock | Disposable install; device credential available | 1. Tap App Lock ON. 2. Cancel/fail the system prompt. 3. Relaunch app. | Lock stays OFF and app opens normally. Widget test covers rejected confirmation; there is no in-app PIN to save. | PASS |
| TC-24-03 | Sensitive data hidden before authentication | Lock enabled with device credential | 1. Force-stop and relaunch. 2. Observe first frame before unlock. | No balances, transaction rows or insights visible until OS authentication succeeds. | PASS |
| TC-24-04 | Valid device credential unlocks; invalid rejected | Lock enabled; emulator PIN `1234` | 1. Relaunch. 2. Enter wrong PIN, then correct PIN (or biometric) at the system prompt. | Wrong credential rejected with data still hidden; correct credential unlocks to Dashboard. Maestro covers the valid path; `test/app_lock_widget_test.dart` covers rejection/retry. | PASS |
| TC-24-05 | Re-lock on resume | Lock enabled, app unlocked | 1. Background app (Home button). 2. Wait 10 seconds, return to app. | Lock screen shown again. Lifecycle hook is implemented; still needs a manual device check. | MANUAL ONLY |
| TC-24-06 | Named routes are guarded while locked | Lock enabled, app locked at startup | 1. Try to reach /auth via dashboard banner or deep link/`adb shell am start` to app activity with route extra. 2. Observe screen. | All routes require authentication; no financial data shown. Gate is implemented; deep-link check is manual. | MANUAL ONLY |
| TC-24-07 | Device-auth timeout | Lock enabled with device credential | 1. Lock app, invoke the system prompt. 2. Leave it untouched past the app's 30s timeout. | Prompt cancels and the lock screen offers **Try Again**; data remains hidden. Timeout path asserted in `test/app_lock_widget_test.dart`. | PASS |
| TC-24-08 | Local DB encrypted at rest | Root-capable emulator or rooted test device; seed unique note "SecretTestNote" | 1. Locate app database file under `/data/data/<package>/databases/`. 2. Run `strings <db-file>` and search output for `SecretTestNote`. 3. Try opening with plain `sqlite3`. | Note not found in plaintext; plain SQLite cannot read the file without key. | MANUAL ONLY |

## TC-25 — Settings (§25)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-25-01 | Settings inventory | Settings screen open | 1. Inspect all tiles vs §25 list. | Theme, Currency, Monthly Budget, Categories, Accounts, Notifications, App Lock, JSON export/import, CSV, Cloud sync + last sync, Logout, Reset local data all reachable (some via sub-screens). Verified by `maestro/flows/phases/phase_09_settings_backup.yaml` and widget tests. | PASS |
| TC-25-02 | Monthly Budget tile in Settings | Settings screen open | 1. Search the screen for a Monthly Budget tile. 2. Try to set the budget directly from Settings. | Tile present and opens the budget screen; covered by `maestro/flows/phases/phase_09_settings_backup.yaml`. | PASS |
| TC-25-03 | Theme and currency controls | Settings → Appearance | 1. Change theme and display currency (e.g. INR → EUR). 2. Relaunch. | Both persist and reflect across screens. | MANUAL ONLY |
| TC-25-04 | Notifications and App Lock toggles | Settings | 1. Toggle each and verify state after restart. | States persist; toggles behave per TC-23/TC-24. | MANUAL ONLY |
| TC-25-05 | Cloud sync tile and last sync time | Cloud APK signed in | 1. Observe Synchronization tile. 2. Tap refresh icon. | Status + last sync time shown, manual sync works. | MANUAL ONLY |
| TC-25-06 | Logout and Reset local data | Cloud APK with test data; backup exported first | 1. Sign Out and verify no cloud writes. 2. Settings → Clear Local Data → **Delete Everything**. 3. Relaunch. | Logout works; reset requires confirmation and removes all local rows. | MANUAL ONLY |
| TC-25-07 | Account-wide display currency | Cloud APK signed in as the same user on two devices | 1. On device A choose EUR and wait for sync. 2. On device B clear local data (keeping the session) and relaunch. 3. Observe Settings. 4. Repeat after choosing while offline. | EUR is restored on B from `user_preferences`; an offline choice is retried on reconnect and is never applied to another account. | PASS |

## TC-26 — UI/UX Requirements (§26)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-26-01 | Material 3 look, typography, spacing | Any screen | 1. Compare colors, shapes, type scale across Dashboard/Settings/Transactions. | Consistent Material 3 styling, no clipped text or overlapping controls. | MANUAL ONLY |
| TC-26-02 | Responsive layout at 360dp and 1.3× text | Device/emulator 360×640, large font setting | 1. Visit all 12 screens. 2. Rotate device. | No overflow/crash; charts and lists reflow. | PASS |
| TC-26-03 | Loading, empty and error states | Fresh install; offline; forced sync error | 1. Observe Dashboard/Analytics/Backup screens in each state. | Skeleton/spinner for loading, friendly empty states, error messages with retry path. | PASS |
| TC-26-04 | Swipe gestures, snackbars, bottom sheets, confirmation dialogs | Transactions loaded | 1. Swipe row both ways. 2. Open Filters sheet. 3. Delete a row. | Swipe edit/delete affordances, draggable filter sheet, undo snackbar and delete confirmation all work. | MANUAL ONLY |
| TC-26-05 | Smooth animations and no jank | 100+ transactions | 1. Scroll history, switch tabs, open sheets. | Transitions smooth; no visible stutter on mid-range device. | MANUAL ONLY |
| TC-26-06 | Suggested nav with centre + | App launched | 1. Inspect bottom nav: Dashboard / Analytics / (+) / Transactions / Settings. 2. Tap +. | Layout matches suggestion; centre + opens Add Transaction. | PASS |
| TC-26-07 | Tap outside text fields hides keyboard and focus | Any screen with a text field | 1. Tap a text field and confirm the keyboard opens. 2. Tap a neutral area or another control. | Keyboard closes and the field no longer holds focus; the tapped control still works. | PASS |
| TC-26-08 | No duplicate add-transaction FAB | Dashboard and Transactions open | 1. Inspect both screens. 2. Tap the centre `+`. | Neither screen shows its own add FAB; the centre `+` is the only add-transaction control and opens the form. | PASS |
| TC-26-09 | Multi-currency accounts convert into the display base | An account with a non-default currency and cached rates | 1. Add a transaction in that account. 2. View Dashboard and Analytics. 3. Go offline and reload. | Both screens show the converted amount in the display currency; offline uses the last cached rate without blocking. | PASS |
| TC-26-10 | 10k-row history stays smooth | Local DB seeded with 10,000+ transactions | 1. Open Transactions. 2. Scroll to the bottom repeatedly. 3. Change a filter while a page is loading. | Only one 20-row page is held initially; `infinite_scroll_pagination` loads further pages on demand with an animated loader; page reads stay bounded and the list remains virtualized. A mid-flight reset cannot strand the list on the spinner. `test/large_history_performance_test.dart` exercises the real screen/provider at 10,001 rows; `test/transaction_history_loading_test.dart` covers the loader and reset cases. | PASS |
| TC-26-11 | Database encrypted at rest | Device/emulator with Keystore | 1. Insert a transaction with a known note. 2. Inspect the raw database file. | `pragma cipher` is present and the note does not appear in the file bytes. Verified by `integration_test/offline_sync_test.dart` on `emulator-5554`. | PASS |

## TC-27 — Architecture (§27)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-27-01 | Widget → Provider → Repository → Local DB flow | Source checkout available; run `grep -R "Supabase.instance" lib/features` | 1. Review feature widgets for direct cloud/DB calls. 2. Trace one add operation. | Widgets delegate to providers; no business logic or network calls in widgets. | MANUAL ONLY |
| TC-27-02 | UI does not query cloud on every render | Cloud APK signed in; proxy or firewall logging outbound requests (e.g. Charles/mitmproxy) | 1. Open Dashboard, scroll, switch tabs repeatedly. 2. Inspect request log. | No PostgREST request per UI rebuild; reads come from local DB. | MANUAL ONLY |
| TC-27-03 | Repository writes sync metadata and outbox | Fresh transaction added offline | 1. Inspect local DB/export. | `syncStatus`, timestamps, tombstone and outbox entry written by repository, not widget. | PASS |
| TC-27-04 | Restart resilience | Offline CRUD then force-stop | 1. Force-stop, relaunch, check rows and provider state. | All local changes survive; app reinitialises from DB without data loss. | MANUAL ONLY |

## TC-28 — Testing & CI (§28)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-28-01 | GitHub Actions runs analyze/test on every push | Repo with CI workflow; push to a feature branch (not main) | 1. Push commit to feature branch. 2. Check Actions tab. | `.github/workflows/ci.yml` triggers on every push and pull request and runs `flutter analyze` plus `flutter test`. | PASS |
| TC-28-02 | CI builds release APK artifact | Push to main | 1. Open workflow run. 2. Download artifact. | `flutter analyze`, `flutter test`, build_runner and guest release APK build succeed; artifact is uploaded. | PASS |
| TC-28-03 | Unit tests: balance/budget/analytics/insights | `flutter test` locally | 1. Run `flutter test`. 2. Inspect `test/` files. | `test/domain_calculations_test.dart` covers balance, budget, analytics and insights; `test/budget_service_test.dart` covers thresholds. | PASS |
| TC-28-04 | Widget tests: Dashboard, Add Transaction, filters, theme, budget warnings | `flutter test` locally | 1. List widget tests. 2. Check named coverage. | Dashboard, transaction form, filters, theme and warnings are covered by `test/dashboard_data_widget_test.dart`, `test/transaction_form_widget_test.dart` and `test/filters_theme_budget_widget_test.dart`. | PASS |
| TC-28-05 | Integration tests: Create→View→Edit→Delete and offline→sync | `integration_test/` directory | 1. Check for directory and run `flutter test integration_test`. | `integration_test/app_test.dart` and `integration_test/offline_sync_test.dart` cover full CRUD and offline/reconnect sync; both passed on `emulator-5554`. | PASS |
| TC-28-06 | Conflict field-level merge has automated regression | `test/conflict_resolver_test.dart` | 1. Run `flutter test test/conflict_resolver_test.dart`. | All 9 conflict tests pass, including non-conflicting field merge. | PASS |

## TC-29 — Required Offline Test (§29) — run this script verbatim

### TC-29-01 — Master offline script (spec-mandated)

**Requirement:** Turn off internet completely, then open app, view existing transactions, add one, edit it, delete another, close app, reopen, verify changes remain, restore internet, verify pending changes synchronise with cloud.

**Preconditions:** Cloud APK signed in as User A with at least 3 synced transactions; Supabase table `public.transactions` accessible for verification; fully charged device; airplane mode available.

**Steps / checkpoints:**

| Step | Action | Checkpoint / expected result | Status |
|---|---|---|---|
| 1 | With network ON, note 3 existing transaction ids/notes and Supabase rows for User A. | Baseline recorded. | MANUAL ONLY |
| 2 | Enable airplane mode (Wi‑Fi and mobile data OFF). Confirm no connectivity. | Device offline. | MANUAL ONLY |
| 3 | Force-stop app and launch it. | Open → local DB init → local transactions → dashboard renders immediately; startup sync is now post-frame (KF-10 resolved). | PASS |
| 4 | Open Transactions, scroll and view existing rows. | All local rows render; no "cannot connect" errors. | MANUAL ONLY |
| 5 | Add a new expense $12.34 with note "Offline Added" using Cash/Food. | Row appears immediately in history and dashboard totals; status indicates pending/offline (KF-14 resolved). | PASS |
| 6 | Edit that new transaction to $23.45, note "Offline Edited". | Updated row and totals visible immediately offline. | MANUAL ONLY |
| 7 | Delete a different existing transaction; confirm; tap Undo once, then delete again and let Undo expire. | Undo restores first time; second deletion removes row and shows tombstone behavior. | MANUAL ONLY |
| 8 | Force-stop app (do not just background it). | App closed. | MANUAL ONLY |
| 9 | Reopen app while still offline. | New/edited row present with $23.45; deleted row absent; budgets/analytics consistent with local data (KF-03 resolved). | MANUAL ONLY |
| 10 | Keep airplane mode for 2 minutes; add one more transaction; force-stop and reopen again. | Every change persists across multiple restarts; no data loss. | MANUAL ONLY |
| 11 | Disable airplane mode, restore network, wait for sync (or tap refresh). | Pending changes upload; Supabase shows "Offline Added"/"Offline Edited" with correct amount and the deletion tombstone. | MANUAL ONLY |
| 12 | Query Supabase: `select note, amount_cents, deleted_at, user_id from public.transactions where note like 'Offline%';` | Rows owned by User A, amounts 2345 cents, and deleted row has `deleted_at` set. Batch upload and tombstone propagation are asserted in `test/sync_engine_test.dart`; cloud query is the device spot-check. | PASS |
| 13 | Re-launch app once more and inspect Dashboard. | Totals match cloud data after provider refresh; asserted by `test/dashboard_data_widget_test.dart` and the cloud Maestro suite. | PASS |

**Overall rule (spec):** the app fails the offline-first requirement if normal transaction management depends on internet connectivity. Steps 3–10 must succeed regardless of connectivity.

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-29-02 | Offline CRUD after reinstall of cloud build while signed out | Fresh cloud APK install, no sign-in | 1. Airplane mode ON. 2. Add/edit/delete. 3. Restart offline. | All operations work; no cloud dependency. | MANUAL ONLY |
| TC-29-03 | Pending changes sync after internet restored | Cloud build, signed in, 5 offline changes | 1. Restore network. 2. Wait for sync; check cloud rows. | All 5 changes present in Supabase. Covered by `integration_test/offline_sync_test.dart`, `test/sync_engine_test.dart` and the cloud phase-10 flow. | PASS |
| TC-29-04 | Guest Mode never attempts cloud sync | Guest APK, airplane mode ON/OFF cycles | 1. Perform CRUD with network both states. 2. Inspect status/logcat. | Status stays local-only; no network errors or retries. | MANUAL ONLY |

## TC-30 — Advanced / Stretch (§30)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-30-01 | Non-default account currency | Accounts screen; EUR account available | 1. Set account currency to EUR. 2. Add EUR transaction. 3. Check history. | Account shows EUR and transaction stored in account currency. | MANUAL ONLY |
| TC-30-02 | Dashboard/analytics convert to base currency using cached rate | Explicit USD test base; EUR account with €100 expense; online once to fetch rate, then offline | 1. Online: fetch rate and note it. 2. Offline: check Dashboard and Analytics totals. | Converted amounts use the cached rate; last-known rate used offline. See `test/multi_currency_test.dart`. | PASS |
| TC-30-03 | Cached exchange rate refresh when online | Same as TC-30-02 with changed rate | 1. Change simulated rate online. 2. Check conversion updates. | New rate used online; offline keeps last known. See `test/multi_currency_test.dart`. | PASS |
| TC-30-04 | 10,000+ transaction list stays smooth | Local DB seeded with 10,001 transactions | 1. Seed DB. 2. Scroll Transactions to bottom, apply filters, switch ranges. 3. Measure jank/time. | Smooth paginated/virtualized list, no OOM or multi-second load. Page appends no longer notify the whole provider tree, and filters use one-shot count/page queries. `test/large_history_performance_test.dart` now drives the real `TransactionListScreen`/`AppProvider` with 10,001 rows; device jank timing remains manual. | PASS |
| TC-30-05 | Encrypted local database | Same as TC-24-08 | 1. Verify cipher at startup and DB file contents. | Encrypted at rest; app refuses to open unencrypted DB. `integration_test/offline_sync_test.dart` and `test/secure_key_store_test.dart` cover the key/cipher path; raw-file inspection remains manual. | MANUAL ONLY |
| TC-30-06 | Conversion correctness on income and expenses | Explicit USD test base, EUR and GBP accounts, multiple transactions | 1. Add mixed-currency income/expenses. 2. Compare Dashboard/Analytics net. | Net Savings computed after conversion to base currency. See `test/multi_currency_test.dart`. | PASS |

## TC-DOC — Documentation / README

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-DOC-01 | README project overview and features | Source checkout | 1. Read README top section. | Overview matches actual app; no advertised missing core feature. | MANUAL ONLY |
| TC-DOC-02 | Architecture, DB design and local setup documented | README + source | 1. Compare described flow/layout with `lib/` tree. 2. Follow local setup commands from scratch. | Commands work; described architecture matches code. | MANUAL ONLY |
| TC-DOC-03 | Cloud setup, sync and conflict-resolution strategy documented | README + Supabase project | 1. Follow the cloud setup steps. 2. Read conflict strategy section. | Migration, defines and sign-in work; field-level merge described per §18. | MANUAL ONLY |
| TC-DOC-04 | Installation, testing, known limitations, screenshots | README | 1. Check each heading. 2. Attempt install from APK. | All headings present; screenshots included; limitations list includes findings in this matrix. | MANUAL ONLY |

## TC-BONUS — Bonus Features (extra credit; spot-check only)

| ID | Requirement | Preconditions | Steps | Expected result | Status |
|---|---|---|---|---|---|
| TC-BONUS-01 | Any bonus features claimed in README exist on device | README claims reviewed; installed build | 1. List claimed bonuses. 2. Look for each in UI (widget, heatmap, tags, receipt images, duplicate detection, etc.). | Claimed features actually exist and work; unclaimed features not assumed. | MANUAL ONLY |
| TC-BONUS-02 | Bonus feature does not break core offline CRUD | One bonus feature present (if any) | 1. Airplane mode ON. 2. Perform core add/edit/delete. | Bonus feature does not block or corrupt core flows. | MANUAL ONLY |
| TC-BONUS-03 | No hard-coded bonus data | Bonus feature with visible data (if any) | 1. Add/remove transactions. 2. Recheck bonus output. | Output changes with real data, not static samples. | MANUAL ONLY |

---

## Automated coverage map

| Spec section | Automated coverage (file / test name) | Status |
|---|---|---|
| §1 Dashboard | `test/widget_test.dart`, `test/dashboard_data_widget_test.dart` — totals, chart tooltip/tap-through, grid interval; `test/domain_calculations_test.dart` — balance | Covered |
| §2 Add Transaction | `test/transaction_form_widget_test.dart`; `test/repository_test.dart` — integer cents and outbox metadata | Covered |
| §3 Transaction History | `test/repository_behavior_test.dart` — search/date filters; `test/transaction_sort_date_filter_test.dart` — inclusive date range and all sort orders; `test/filters_theme_budget_widget_test.dart` — filter sheet; `test/large_history_performance_test.dart` — real screen at 10k | Covered |
| §4 Edit & Delete | `test/dashboard_data_widget_test.dart` — analytics refresh; `test/repository_behavior_test.dart` — restore and metadata | Covered |
| §5 Analytics | `test/dashboard_data_widget_test.dart`, `test/domain_calculations_test.dart` — ranges, charts, ordering, pull-to-refresh | Covered |
| §6 Smart Insights | `test/domain_calculations_test.dart` — data-derived insight text | Covered |
| §7 Monthly Budget | `test/budget_service_test.dart`, `test/domain_calculations_test.dart`, `test/filters_theme_budget_widget_test.dart` — math, thresholds, formatting | Covered |
| §8 Category Budgets | `test/domain_calculations_test.dart` — independent category budgets | Covered |
| §9 Accounts & Wallets | `test/repository_test.dart`, `test/repository_behavior_test.dart` — stable defaults and account CRUD | Covered |
| §10 Recurring Transactions | `test/repository_behavior_test.dart` — all frequencies, month-end advance, outbox metadata | Covered |
| §11 Savings Goals | `test/backup_roundtrip_test.dart` and widget/phase-7 Maestro flows | Covered |
| §12 Theme System | `test/filters_theme_budget_widget_test.dart`, `test/theme_contrast_test.dart` — persistence and light/dark contrast | Covered |
| §13 JSON Backup & Restore | `test/backup_validator_test.dart`, `test/backup_roundtrip_test.dart` — envelope, validation, theme, budgets, rules, outbox | Covered |
| §14 CSV Export | `test/csv_export_test.dart` — header, format and full filtered export | Covered |
| §15 Offline-First Architecture | `test/sync_engine_test.dart`, `integration_test/offline_sync_test.dart`, `phase_10_offline_persistence.yaml` | Covered |
| §16 Local → Cloud Synchronization | `test/repository_test.dart`, `test/repository_behavior_test.dart`, `test/sync_engine_test.dart` — metadata, outbox, retry, merged re-push | Covered |
| §17 Cloud → Local Synchronization | `test/sync_engine_test.dart` — remote watermark, field merge, tombstones; Maestro cloud pass | Covered |
| §18 Sync Conflict Handling | `test/conflict_resolver_test.dart`, `test/sync_engine_test.dart` — merge, LWW, tie-break, restore | Covered |
| §19 Syncing Deleted Records | `test/repository_test.dart`, `test/repository_behavior_test.dart`, `test/sync_engine_test.dart` — tombstone, undo, restore | Covered |
| §20 Authentication | `test/auth_error_test.dart`, `test/currency_preference_test.dart`, `test/repository_behavior_test.dart`; Maestro cloud bootstrap, `account_switch.yaml` | Covered for same-device switch; direct JWT RLS probe manual |
| §21 Sync Status | `test/sync_engine_test.dart`; `phase_10_offline_persistence.yaml` (guest and cloud) | Covered |
| §22 Custom Categories | `test/filters_theme_budget_widget_test.dart`, `test/repository_behavior_test.dart` — create/edit/colour/archive | Covered |
| §23 Notifications | `test/budget_service_test.dart` — dedupe logic; OS prompt/delivery remains manual | Partial |
| §24 App Security | `test/app_lock_widget_test.dart`, `phase_11_app_lock.yaml`, `integration_test/offline_sync_test.dart` — device credentials, lock paths, encrypted DB | Covered |
| §25 Settings | `test/filters_theme_budget_widget_test.dart`, `test/currency_preference_test.dart`; Maestro phase 9 and cloud currency flow | Covered |
| §26 UI/UX | `test/dashboard_data_widget_test.dart`, `test/responsive_layout_test.dart`, `test/input_focus_test.dart`, `test/theme_contrast_test.dart`, `test/large_history_performance_test.dart` | Covered |
| §27 Architecture | None (code-review/manual only) | Gap |
| §28 Testing & CI | `.github/workflows/ci.yml` runs analyze/test/build on every push and PR; `test/`, `integration_test/`, 14 guest and 16 cloud Maestro flows passed on Android 33 | Covered |
| §29 Required Offline Test | `integration_test/offline_sync_test.dart`; `phase_10_offline_persistence.yaml` passed in guest and cloud modes | Covered |
| §30 Advanced / Stretch | `test/multi_currency_test.dart`, `test/large_history_performance_test.dart`, `test/secure_key_store_test.dart`, encrypted-DB integration check | Covered |
| Documentation / Bonus | Manual review only | Gap |

### Gaps

1. **Architecture review** (§27) is partly automated by `test/architecture_boundary_test.dart`, which forbids direct infrastructure construction and widget helper methods in view files. Manual review still covers deeper layering rules such as domain calculations and parsing in widgets.
2. **Direct RLS probing with a second JWT** is still manual. Same-device cross-account isolation was verified with two real accounts (`test@email.com` → `testa@email.com`), including a direct A→B switch without a cold restart and a permanent `account_switch.yaml` cloud flow.
3. **OS-dependent checks:** Android 13 notification permission/delivery, real biometric hardware, airplane-mode timing, blackhole-proxy timeout, root-level DB byte inspection and human jank timing remain manual.
4. **Device flows are not in CI:** `.github/workflows/ci.yml` runs analyze/unit/widget tests and a guest-only release APK build on every push/PR; Maestro and `integration_test` need an emulator/device and cloud credentials.
5. **Screenshots are not bundled**; `README.md` documents how to capture them.

> The matrix is an audit record. A `PASS` cell means there is automated evidence at time of writing; still spot-check the listed device steps before sign-off.
