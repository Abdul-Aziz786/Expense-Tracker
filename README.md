# Expense Manager
App Link - https://drive.google.com/file/d/1-HXd9yUGtEGXsuz6KQLP2XVk7QMDVusX/view?usp=sharing

An offline-first personal expense manager for Android. Every screen reads from a
local encrypted database, so the app works with no network at all. When Supabase
credentials are compiled in and the user signs in, changes sync in the
background without ever blocking the UI.


<p align="center"><img src="screenshots/app-tour.gif" width="260" alt="App tour"></p>

## Features

- **Dashboard** — all-time income, expenses and balance (`balance = income −
  expenses`), monthly budget progress, recent transactions and spending insights.
- **Transactions** — create/edit/delete income and expenses, swipe to edit or
  delete with undo, search by note/amount/category/account, filter by type,
  category, account, date range and amount, auto-loading infinite-scrolled
  history via `infinite_scroll_pagination`.
- **Analytics** — interactive category donut with tap-to-highlight details,
  interactive income/expense trend with tooltips and toggleable series, and
  month-over-month comparison. The dashboard bar chart also has value tooltips
  and tap-through filtering.
- **Budgets** — monthly overall budget plus per-category budgets, with local
  notifications at 50%, 75%, 90% and 100% of the limit.
- **Accounts & categories** — multiple cash/bank/credit/wallet/savings accounts,
  each with its own currency (including non-default currencies), custom
  categories, icons, colors and archive support.
- **Multi-currency reporting** — dashboard and analytics convert every account
  into the display currency with rates cached on device; the last-known rate is
  reused offline and refreshed whenever the network is available. The Settings
  currency starts at INR, is the default for reports, and follows the signed-in
  account across devices (guest mode keeps it local).
- **Recurring Transactions** — daily/weekly/monthly/yearly rules generated once
  per due date, locally, on launch or on demand.
- **Goals** — savings targets with progress tracking.
- **Security** — SQLite database encrypted at rest with a 256-bit key held in
  the device keystore (Android Keystore / iOS Keychain), optional
  device-credential app lock
  (GPay-style PIN/pattern/password/biometric), and per-user cloud isolation with
  Row Level Security.
- **Portability** — full JSON backup/restore (validated before import) and CSV
  export of all or filtered transactions.
- **Themes & settings** — light/dark/system themes and multiple display
  currencies, with a Material 3 indigo palette, tinted cards, rounded controls,
  card-style transaction rows and a modern bottom bar: Dashboard | Analytics |
  (+) | Transactions | Settings, with the centre `+` as the only add-transaction
  control (no duplicate per-screen FAB).
- **Branded launch** — the bundled `assets/smartspend.json` Lottie animation
  plays as a Flutter splash after the Android launch theme hands off, without
  delaying data loading or the lock-screen gate.

## Architecture

Repository pattern with MVVM, using `provider` / `ChangeNotifier`:

```
Widget (features/)  ->  View model (providers/)  ->  Repository (data/repositories/)
                                                        |-> Drift DAO (data/local/) -> encrypted SQLite
                                                        '-> sync queue (sync/)  ->  Sync service  ->  Supabase (data/remote/)
```

For a screen-by-screen explanation, see
[Feature Explanation Diagrams](docs/Feature%20Explanation%20Diagrams.md). For a
dedicated sync walkthrough with worked examples, see
[Sync Engine Explanation](docs/Sync%20Engine%20Explanation.md).

- **Views** (`lib/features/<feature>/`) are widgets only. They watch the view
  model of the feature they render, e.g. `context.watch<AccountsViewModel>()`,
  render its state and call its methods. They never import a repository, DAO,
  the cloud client or `drift`.
- **View models** (`lib/providers/`) are one `ChangeNotifier` per feature:
  `AccountsViewModel`, `CategoriesViewModel`, `TransactionsViewModel`,
  `BudgetsViewModel`, `GoalsViewModel`, `RecurringViewModel`,
  `BackupViewModel`, `PreferencesViewModel`, `SnapshotViewModel`,
  `AnalyticsViewModel`, `AuthViewModel`, `SyncViewModel`, `AppLockViewModel`.
  Each holds its screen state, parses form text, normalizes currencies and
  calls concrete repositories directly. There are no use-case, port or
  adapter layers.
- **`AppProvider`** (`lib/providers/app_provider.dart`) is the app session. It
  builds every repository once, hands them to the view models, refreshes
  cross-feature totals after any write, owns start-up and live queries,
  switches local data between guest and signed-in owners, and serves reads
  that span features (analytics, display-currency conversion).
  `createAppServices()` (`lib/providers/app_services.dart`) opens the database,
  connects Supabase and builds the session, sync, auth and app-lock view
  models; `main.dart` only calls it. There is no DI container.
- **Repositories** (`lib/data/repositories/`) are plain classes over Drift
  DAOs, e.g. `AccountRepository.save/delete`. They are the only place that
  writes sync metadata (`syncStatus`, `baseSnapshot`, `fieldRevisions`,
  tombstones) and enqueues the durable outbox through `sync/sync_queue.dart`.
- **Models** (`lib/data/models/`) are plain value types shared by layers:
  `TransactionFilter`, `TransactionInput`, `TransactionEntity`, history items,
  `AccountSummary`, `GoalProgress`, `CategoryBudgetProgress`, `ExportResult`.
- **Sync** (`lib/sync/`): `sync_service.dart` (`SyncEngine`) is push-then-pull (pending edits merge with the cloud before upload),
  `conflict_resolver.dart` does the field-level merge, `sync_queue.dart` records
  revisions and outbox rows. It runs from a connectivity listener, on app
  resume, on sign-in and from a Workmanager periodic task (every 6 hours while
  connected). It never runs in guest mode.
- **Core** (`lib/core/`) holds constants, theme, formatters, `AppPolicies`
  calculations, and services: notifications, secure key store, file pickers,
  export writer/sharing, and the pure analytics, budget and insights
  calculators.
- History scrolling is owned by `HistoryPagingController`, which asks
  `TransactionsViewModel.fetchHistoryPage` for one 20-row page at a time.
- `test/architecture_boundary_test.dart` enforces the layering: views never
  reach repositories or the database, view models hold no widgets, and the
  data layer never depends on view models or views.
- All money is stored as **integer cents**; dates are stored as `DateTime` and
  serialized to UTC ISO-8601 on the wire. There are no floating-point amounts.

## Getting started

Requirements: a recent Flutter stable SDK (Dart 3.13+), Android SDK platform 37
with Java 17 for Android builds, and Supabase CLI or SQL editor access if you
want cloud sync.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```

`build_runner` regenerates the Drift `.g.dart` files and the freezed models in
`lib/data/models/`. Both are committed, so it is only necessary after changing a
table, DAO or freezed model.

### Guest Mode (no credentials)

Build and run without any `SUPABASE_*` defines:

```bash
flutter run
flutter build apk --release
```

The first launch opens a choice screen: **Sign In**, **Create Account** or
**Continue as Guest**. Each choice confirms what happens to local data. Picking
guest keeps every feature local; the sync status reads "Local Only", the cloud
sign-in screen explains that cloud is unavailable, and nothing is sent over the
network. The choice is saved, so later launches go straight to the dashboard.
Guest data is never merged into a cloud account automatically. In a
cloud-enabled build, signing in asks whether to **Sync Now** or keep the rows on
this device until you sign out (**Not Now**); a guest-mode build has no sign-in.

### Cloud mode

1. Create a Supabase project.
2. Run [`supabase/migrations/20261125000000_initial_schema.sql`](supabase/migrations/20261125000000_initial_schema.sql)
   in the SQL editor. It creates the seven synchronized tables, their indexes,
   `updated_at` triggers, and Row Level Security policies scoped to
   `(select auth.uid())` (cached once per statement). The script is idempotent
   and can be re-run. Then run the later migrations in `supabase/migrations/`
   in file-name order; `20261202000000_server_timestamp_on_insert.sql` makes the
   server stamp `updated_at` on inserts too, which incremental pulls rely on.
3. Enable email/password sign-up in **Authentication -> Providers**.
4. Copy the project URL and the publishable (anon) key from **Project Settings
   -> API**. The key is safe to ship in the client; RLS is the security boundary.
5. (Optional) Reset and seed deterministic QA data for `test@email.com` after
   creating that auth user: run
   [`supabase/seed_test_user.sql`](supabase/seed_test_user.sql) in the SQL editor,
   or `python3 supabase/reset_test_user.py`, which reads credentials from `.env`.
   Both scripts are idempotent and delete only that user's rows first. They seed
   220 transactions (the original ten curated rows plus 210 generated rows) so
   cloud pulls exercise multi-page history. For a stress dataset, run
   `SAMPLE_TRANSACTION_COUNT=10000 python3 supabase/reset_test_user.py`
   (10,010 transactions spread over about 14 months).
6. Build with defines:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxxxx

flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxxxx
```

Legacy anon JWT keys also work. If either define is missing or quoted, the build
falls back to guest mode — use bare `KEY=value` lines.

For VS Code, copy `.env.example` to `.env` and fill in the two values. The
`Expense Manager (cloud...)` launch configurations in `.vscode/launch.json`
pass that file with `--dart-define-from-file`, so no shell exports are needed.
The plain `Expense Manager` configurations launch in guest mode. The same file
works from the CLI:

```bash
flutter run --dart-define-from-file=.env
flutter build apk --release --dart-define-from-file=.env
```

Or use the release script, which picks up `.env` when it exists:

```bash
scripts/release.sh build              # build/app/outputs/flutter-apk/app-release.apk
scripts/release.sh run -d <device-id> # install and launch the release build
```

`.env` is gitignored; keep real credentials out of version control. Empty or
quoted values in `.env` select guest mode.

Sign In from **Settings -> Cloud Account** (or the dashboard sign-in card). To
prevent one account's data being uploaded into another account, the local
database belongs to a single account at a time: switching to a different user
clears local rows and re-seeds defaults before pulling that user's cloud data.
Signing in as the same user on a fresh install simply pulls their cloud rows.

## Offline-first sync and conflict resolution

Each synchronized row carries:

| Column | Purpose |
| --- | --- |
| `id` | Client-generated UUID; used as the upsert conflict key. |
| `user_id` | Owner; must equal `auth.uid()` on the server. |
| `created_at`, `updated_at` | Record timestamps (`updated_at` refreshed by a trigger server-side). |
| `deleted_at` | Soft-delete tombstone. Deletes always win over edits. |
| `sync_status` | Local outbox state: `synced`, `pendingCreate`, `pendingUpdate`, `pendingDelete`, `failed`. Supabase rows are always written as `synced`. |
| `base_snapshot` | JSON of the row as last seen in the cloud (the merge base). |
| `field_revisions` | JSON map of field name -> `{changedAt, deviceId}`. |
| `base_updated_at` | Cloud `updated_at` corresponding to the base snapshot. |

Writes go to SQLite first and add an outbox entry; the UI updates immediately
from a Drift stream. The engine later pushes queued rows and pulls rows with
`updated_at > lastSyncAt` in pages of 500. Pending statuses never leave the
device: `SyncRecord.toWire()` always writes `synced`, and tombstones are
identified by `deleted_at`. Existing cloud rows can be normalized with
`supabase/migrations/20261201000000_synced_cloud_status.sql`.

The server owns `updated_at` on every insert and update, so a row created
offline and uploaded later is still newer than other devices' watermarks; each
device runs one full pull after upgrading to recover rows an older trigger
missed. After an upload, the engine marks a row synced only if it is unchanged
since it was read, so an edit made during the upload stays queued. A
`sync_locked_at` setting keeps the app and the background WorkManager job from
running overlapping passes (a lock older than five minutes is treated as
stale), and the UI keeps its own guard until a timed-out pass really ends.
Recurring occurrences use ids derived from the rule and due date, so devices
that generate the same occurrence offline converge on one row.

After every pass the engine calls `AppProvider.refreshAfterRemoteData`, which
queues and seeds default accounts and categories for a new cloud owner. It
reloads the screens only when the pass pulled or re-queued rows, or when it
just seeded the defaults. An upload-only pass changes nothing visible, so the
history list, its scroll position and any swipe in progress are left alone.

When a pulled row already exists locally, `ConflictResolver` performs a
**three-way merge** using `base_snapshot`:

1. A field changed on only one side is accepted from that side.
2. If both sides changed the **same field** and the results differ, that field
   is resolved with **last-write-wins** using its `fieldRevisions` timestamp.
   Equal timestamps are broken deterministically by `deviceId`.
3. Changes to *different* fields always survive, even if the rest of the row
   was edited concurrently.
4. If either side is tombstoned, the row stays deleted. If the local row still
   had pending changes, they are re-queued against the merged record.

System metadata (`sync_status`, snapshots, revisions) is never merged as user
data. Corrupt or malformed revision JSON is treated as empty metadata instead
of throwing. Because the merge runs locally against the stored base, conflicts
never require a network round trip while the UI is rendering.

## Security and privacy

- The SQLite database is opened with **SQLite3MultipleCiphers** (via the
  `sqlite3` build hook in `pubspec.yaml`). A random key is generated once and
  stored in the Android Keystore through `flutter_secure_storage`. Startup
  verifies that the cipher is available and refuses to open an unencrypted
  database.
- Supabase credentials come only from `--dart-define`; no secrets are committed.
- RLS policies on every table restrict all reads and writes to rows where
  `user_id = (select auth.uid())`. Anonymous roles have no table privileges.
- The optional app lock uses Android's own BiometricPrompt — your device PIN,
  pattern, password or enrolled biometric — on launch/resume; no app-specific
  PIN is stored.
- Backups are plain JSON and contain your data in clear text. Store them
  accordingly.

## Backup and export

**Settings -> Backup & Export** can:

- Export a versioned JSON backup of transactions, accounts, categories, monthly
  budgets, category budgets, recurring rules, goals and display settings as a
  complete `.json` file. Sharing is optional.
- Restore from a JSON file. The `BackupValidator` checks the version and every
  required collection/field before a single row is replaced; a failed import
  leaves local data untouched. Restored rows are queued for sync.
- Export all transactions or the currently filtered history as a complete
  `.csv` file. JSON and CSV exports are saved before sharing in a user-visible
  `Expense Manager` folder: `Download/Expense Manager` on Android and
  `Documents/Expense Manager` on other platforms. An **Export Ready** sheet
  shows the file name, folder, exact record counts and size, then offers
  **Done** or **Share File**; nothing is shared until **Share File** is tapped.
  Share targets cannot truncate long histories, and the files remain available
  afterwards.

## Tests and CI

```bash
flutter analyze
flutter test
```

Tests cover conflict resolution (three-way merge, per-field LWW, delete wins,
corrupt metadata), budget threshold logic, balance/analytics/insights
calculations, repository/outbox behavior, backup/restore round trips, CSV
exports, sync failure handling, responsive layouts and feature widgets.
`test/view_models_test.dart` drives the view models against an in-memory
database, and `test/architecture_boundary_test.dart` fails the build if a
widget reaches a repository or the database, a view model imports widgets, or
the data layer depends on view models or views.
`integration_test/app_test.dart` contains the full create → view → edit → delete
flow and `integration_test/offline_sync_test.dart` covers offline → restart →
reconnect sync. Device runs need an Android emulator or phone:

```bash
flutter test integration_test/app_test.dart
flutter test integration_test/offline_sync_test.dart
```

These commands replace `build/app/outputs/flutter-apk/app-debug.apk` with an
integration-test driver, so rebuild the debug APK before running Appium.
`appium/` holds black-box Appium (UiAutomator2) end-to-end specs covering
onboarding, transaction CRUD and search, budgets, offline persistence, theme,
analytics, accounts, categories, goals, recurring rules, backup/restore/CSV,
app lock, landscape and (opt-in) cloud sign-in, sign-up and sync. By default
the feature specs run as a guest; with a cloud build, a dedicated test account
in `TEST_EMAIL`/`TEST_PASSWORD` and `SIGNED_IN=1`, they run every feature
signed in instead, emptying that account in Supabase before each spec:

```bash
cd appium
SIGNED_IN=1 npx mocha specs/0*.spec.js specs/10-*.spec.js specs/12-*.spec.js
```

See `appium/README.md` for setup (Appium 4 needs Node 22.22+, 24.15+ or 26+).
CI runs format checks,
generated-code verification, analysis, tests with coverage and a guest release
APK build on pushes and pull requests. Appium and integration runs need a
device.

## Project layout

```
lib/
  core/              constants, config, theme, formatters, AppPolicies, services
  data/local/        encrypted Drift database, tables and DAOs
  data/remote/       Supabase datasource
  data/models/       plain value types (filters, inputs, read models)
  data/repositories/ local-first writes, sync metadata, backup, exchange rates
  providers/         view models, AppProvider session, app start-up
  features/          widgets per feature (screens and their widgets)
  sync/              sync service, sync queue, conflict resolver
  main.dart
integration_test/    on-device CRUD and offline/sync flows
appium/              Appium (UiAutomator2) end-to-end specs
supabase/migrations/ SQL schema, RLS policies and later migrations
supabase/            seed_test_user.sql / reset_test_user.py QA data scripts
test/                unit, widget and architecture boundary tests
```

## Scope

This first release targets **Android only**. iOS/other platforms are not
configured (notification and background-work plugins are Android-oriented),
though most Dart code is platform-agnostic.

## Installation on a device

```bash
flutter pub get
flutter build apk --release                       # guest build
# or: flutter build apk --release --dart-define-from-file=.env   # cloud build
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The release build currently uses the debug signing config because no production
keystore is configured. For Play distribution, create a keystore and add a
`signingConfigs` block to `android/app/build.gradle.kts` before publishing.

## Screenshots

The animated tour at the top cycles through these screens.

<table>
  <tr><td align="center"><img src="screenshots/01-welcome.png" width="180" alt="Welcome"><br><sub>Welcome</sub></td><td align="center"><img src="screenshots/02-sign-in.png" width="180" alt="Cloud sign-in"><br><sub>Cloud sign-in</sub></td><td align="center"><img src="screenshots/06-dashboard.png" width="180" alt="Dashboard"><br><sub>Dashboard</sub></td><td align="center"><img src="screenshots/07-dashboard-insights.png" width="180" alt="Budget and income vs expenses"><br><sub>Budget and income vs expenses</sub></td></tr>
  <tr><td align="center"><img src="screenshots/08-transactions.png" width="180" alt="Transaction history"><br><sub>Transaction history</sub></td><td align="center"><img src="screenshots/09-filters.png" width="180" alt="Filters"><br><sub>Filters</sub></td><td align="center"><img src="screenshots/10-add-transaction.png" width="180" alt="Add transaction"><br><sub>Add transaction</sub></td><td align="center"><img src="screenshots/11-analytics.png" width="180" alt="Analytics"><br><sub>Analytics</sub></td></tr>
  <tr><td align="center"><img src="screenshots/12-analytics-trends.png" width="180" alt="Spending trend"><br><sub>Spending trend</sub></td><td align="center"><img src="screenshots/03-budgets.png" width="180" alt="Budgets"><br><sub>Budgets</sub></td><td align="center"><img src="screenshots/04-savings-goals.png" width="180" alt="Savings goals"><br><sub>Savings goals</sub></td><td align="center"><img src="screenshots/05-recurring.png" width="180" alt="Recurring rules"><br><sub>Recurring rules</sub></td></tr>
  <tr><td align="center"><img src="screenshots/13-accounts.png" width="180" alt="Accounts & wallets"><br><sub>Accounts & wallets</sub></td><td align="center"><img src="screenshots/14-categories.png" width="180" alt="Categories"><br><sub>Categories</sub></td><td align="center"><img src="screenshots/15-backup-export.png" width="180" alt="Backup & export"><br><sub>Backup & export</sub></td><td align="center"><img src="screenshots/16-export-ready.png" width="180" alt="Export ready"><br><sub>Export ready</sub></td></tr>
  <tr><td align="center"><img src="screenshots/17-settings.png" width="180" alt="Settings"><br><sub>Settings</sub></td><td align="center"><img src="screenshots/18-dashboard-dark.png" width="180" alt="Dashboard (dark)"><br><sub>Dashboard (dark)</sub></td><td align="center"><img src="screenshots/19-analytics-dark.png" width="180" alt="Analytics (dark)"><br><sub>Analytics (dark)</sub></td></tr>
</table>

Captured on an Android emulator (1080×2400) in guest mode with sample data.
To regenerate every screenshot, run `cd appium && node tools/screenshots.js`
with the Appium server and an emulator running (see `appium/README.md`).

## Local database schema

Drift tables (all synchronized tables include the sync columns described under
"Offline-first sync and conflict resolution"):

| Table | Columns beyond sync metadata |
|---|---|
| `accounts` | `name`, `type`, `currency_code`, `is_default`, `color_value`, `note` |
| `categories` | `name`, `type`, `icon_name`, `color_value`, `archived`, `is_custom`, `sort_order` |
| `transactions` | `account_id`, `category_id`, `type`, `amount_cents`, `note`, `occurred_at`, `attachment_path`, `is_recurring`, `recurring_rule_id` |
| `budgets` | `month_key`, `amount_cents` |
| `category_budgets` | `month_key`, `category_id`, `amount_cents` |
| `goals` | `name`, `target_cents`, `saved_cents`, `target_date`, `icon_name` |
| `recurring_rules` | `name`, `type`, `amount_cents`, `category_id`, `account_id`, `note`, `frequency`, `next_run_date`, `last_created_at`, `is_active` |
| `settings` | `key`, `value` (local cache: themes, currency, auth mode, watermarks) |
| `sync_queue` | `entity`, `entity_id`, `operation`, `created_at`, `attempts`, `last_error` (durable outbox) |
| `exchange_rates` | `currency_code`, `rate_to_base`, `fetched_at` (local cache) |

The database file is encrypted at rest; the matching server-side schema and RLS
policies live in `supabase/migrations/20261125000000_initial_schema.sql`, with
the account-wide currency preference in
`supabase/migrations/20261126000000_user_preferences.sql`.

## Known limitations

- **Android only**; no iOS/web/macOS runners are configured.
- **No production signing keystore**: release APKs use the debug signing config.
- **Supabase project not bundled**: cloud mode requires real build defines and
  the migration applied to your own project.
- **Single-account local store**: signing in as a different user clears local
  rows before pulling that user's data (this is deliberate isolation).
- **Single-day filtering**: use the same start and end date in the history date
  range filter.
- **Recurring generation** happens on launch or via the manual button; the
  "due tomorrow" notification is scheduled, but there is no background job that
  creates due transactions while the app is closed.
- **Concurrent multi-device edits** use last-write-wins for the display
  currency preference; transaction rows still use field-level conflict merge.
- **Guest builds cannot sign in** until compiled with Supabase defines.
