## Expense Manager App 

### Objective

Build a modern, production-quality personal expense management mobile application using Flutter, following an **Offline-First Architecture**.

Users should be able to use the complete application without internet access. Data must first be stored locally and displayed immediately. When internet connectivity is available, local changes should automatically synchronize with the cloud database.

### Required Technology

- Flutter
- Provider / ChangeNotifier for state management
- SQLite / Drift for local database, **encrypted at rest** (SQLCipher or Drift's encryption extension — plaintext local DB will be marked down)
- Supabase or Firebase for cloud synchronization
- Repository-based architecture
- JSON for backup and restore

### 1. Dashboard

Create a modern dashboard showing: current balance, total income, total expenses, monthly budget, remaining budget, percentage of budget used, recent 5–10 transactions, and monthly income vs expense overview.

`Total Balance = Total Income - Total Expenses`

Include a quick Add Transaction action.

### 2. Add Transaction

Users must be able to add income and expense transactions.

**Fields:** Amount, Transaction Type (Income/Expense), Category, Account/Wallet, Note, Date, Time, optional attachment, recurring transaction toggle. Date should default to today.

**Expense categories:** Food, Travel, Shopping, Bills, Rent, Entertainment, Health, Education, Subscription, Other.

**Income categories:** Salary, Freelance, Business, Investment, Gift, Other.

### 3. Transaction History

Each item should show: category icon, category, note, date, account, amount, income/expense indicator.

**Filters:** Income/Expense, Category, Account, Date, Date range, Amount range — combinable (e.g. _Expense + Food + This Month_).

**Search:** by note, category, or amount.

### 4. Edit & Delete

Users must be able to edit existing transactions. Implement swipe actions (← Edit | Transaction | Delete →). Before permanently deleting, provide an Undo option or confirmation.

Editing/deleting a transaction must automatically update: balance, analytics, budget, insights, and cloud sync state.

### 5. Analytics

Show monthly income, monthly expenses, net savings, income vs expenses, category-wise expenses, and daily/weekly/monthly spending trends.

Use suitable charts: Pie/Donut, Bar, Line. Users should be able to switch between Week | Month | 3 Months | Year.

### 6. Smart Insights

Generate insights from local transaction data — no external AI API required. Insights must be calculated from actual user data, not hard-coded. Examples:

- "You spent 20% more this week than last week."
- "Food is your highest expense category this month."
- "You have spent 75% of your monthly budget."
- "Your spending decreased by 12% compared with last month."
- "Your average daily spending this month is $18."

### 7. Monthly Budget

Allow users to configure a monthly expense budget with a progress indicator (e.g. Budget $2,000 / Spent $1,450 / Remaining $550 / Used 72.5%).

**Budget warnings** at 50%, 75%, 90%, 100% (e.g. "You have used 90% of your July budget.") and an over-budget message when exceeded (e.g. "Budget exceeded by $125.").

### 8. Category Budgets (Advanced)

Allow users to create individual budgets per category (e.g. Food — $400/month, Travel — $150/month) with independent progress tracking.

### 9. Accounts & Wallets

Users should manage multiple accounts (Cash, Bank Account, Credit Card, Wallet, Savings Account). Every transaction must belong to an account. Display individual account balances and a combined balance.

### 10. Recurring Transactions

Allow recurring transactions (Rent, Salary, Netflix, Internet, EMI, Gym) with Daily/Weekly/Monthly/Yearly recurrence (e.g. Netflix — $15 — Monthly). The app should automatically create or identify transactions when their scheduled date arrives.

### 11. Savings Goals

Users create savings goals with: goal name, target amount, current amount, target date, icon (e.g. New Laptop — Target $1,500 / Saved $850 / Progress 56%).

### 12. Theme System

Support Light Mode, Dark Mode, and System Default. Theme preference must be stored locally and preserved across restarts.

### 13. JSON Backup & Restore

Export complete application data as JSON:

{
  "version": 1,
  "transactions": [],
  "categories": [],
  "accounts": [],
  "budgets": [],
  "goals": [],
  "settings": {}
}

Users must also be able to import a previously exported backup. Validate the backup before modifying the local database. Exported JSON files are saved in a user-visible `Expense Manager` folder before sharing: `Download/Expense Manager` on Android and `Documents/Expense Manager` elsewhere. After saving, show an **Export Ready** summary with the file name, folder, transaction/supporting-record counts and size. **Done** closes the summary without sharing; **Share File** opens the system share sheet for the saved file.

### 14. CSV Export

Allow transaction history to be exported as CSV, with filters optionally applied (e.g. July + Expenses + Food → Export). CSV files are saved in the same user-visible `Expense Manager` folder before sharing, and the **Export Ready** summary states whether the rows are from all history or the current filter:

Date,Type,Category,Account,Amount,Note
2026-07-01,Expense,Food,Cash,25,Lunch
2026-07-02,Income,Salary,Bank,2500,Monthly Salary

### 15. Offline-First Architecture (critical requirement)

The app must work fully without internet. UI must never wait for Firebase/Supabase before displaying locally available data.

Open App → Initialize Local Database → Load Local Transactions → Display Dashboard Immediately
  → Check Internet → (if available) Start Background Sync → Fetch Cloud Changes
  → Merge into Local Database → Refresh Provider/UI

### 16. Local → Cloud Synchronization

Every synchronized entity should contain fields similar to: `id, userId, createdAt, updatedAt, deletedAt, syncStatus`.

Sync states: `synced, pendingCreate, pendingUpdate, pendingDelete, failed`.

User Adds Transaction → Save Locally → Update Provider/UI → Mark pendingCreate
  → (if internet available) Upload to Cloud → Mark synced

Pending statuses describe the local outbox only. Every row written to Supabase
carries `sync_status: synced`; deletions are represented by `deleted_at`.

The transaction should appear immediately even if the device is offline.

### 17. Cloud → Local Synchronization

Cloud → Fetch records changed since last sync → Sync Engine → Resolve changes → SQLite → Provider → UI

Store a `lastSyncAt` timestamp. Instead of downloading the entire database every time, fetch records updated after the last successful sync where possible.

### 18. Sync Conflict Handling

Example: Device A edits Food $20 → $25, while Device B changes the same transaction $20 → $30. The app must have a documented conflict strategy.

**Required (not just bonus):** implement _field-level_ conflict resolution — merge non-conflicting fields independently (e.g. a note change on Device A and an amount change on Device B should both survive) rather than one whole record silently overwriting the other. Fall back to Last-Write-Wins (via `updatedAt`) only for fields that were changed on both sides. Document your strategy in the README.

### 19. Syncing Deleted Records

Use soft deletion — do not immediately permanently remove synchronized records:

deletedAt: null → (on delete) deletedAt: timestamp, syncStatus: pendingDelete

After synchronization, the cloud should also know the transaction was deleted, so it doesn't reappear on the next cloud sync.

### 20. Authentication

Since cloud synchronization is required, add authentication: at minimum Email/password login and Logout. Bonus: Google Sign-In, Guest/local-only mode. Each user's cloud data must be isolated — User A must never access User B's transactions. The first launch shows an explicit chooser for Sign In, Create Account or Guest; every choice is confirmed with an alert explaining whether data stays local or syncs to the cloud. A guest who later signs in is warned that local guest rows are cleared rather than uploaded or merged, and is directed to export a JSON backup first.

### 21. Sync Status

Show synchronization status in the app, e.g. "✓ Synced", "↻ Syncing...", "![☁](https://fonts.gstatic.com/s/e/notoemoji/17.0/2601/72.png) 4 Changes Waiting", "![⚠](https://fonts.gstatic.com/s/e/notoemoji/17.0/26a0/72.png) Sync Failed", or "Offline • 3 changes will sync later". Users must still be able to add/edit/delete transactions while offline.

### 22. Custom Categories

Users can create their own categories (name, icon, type, optional color), and edit or archive custom categories.

### 23. Notifications

Add useful local notifications, e.g. "80% of your monthly budget has been used.", "Your rent is due tomorrow.". Avoid unnecessary notifications.

### 24. App Security

Add optional app locking: PIN, and Biometrics (fingerprint / face authentication) where supported by the device. Sensitive financial info should not be shown before authentication when App Lock is enabled.

### 25. Settings

Theme, Currency, Monthly Budget, Category management, Account management, Notifications, App Lock, Export/Import JSON, Export CSV, Cloud sync + last sync time, Logout, Reset local data.

### 26. UI/UX Requirements

Should look production-ready, not a basic CRUD assignment: Material 3, clean typography, consistent spacing, responsive layouts, category icons, smooth animations, skeleton/loading states, empty states, error states, swipe gestures, bottom sheets, snackbars, confirmation dialogs.

Suggested nav: Dashboard | Analytics | (+) | Transactions | Settings, with the center + used to add a transaction.

### 27. Architecture

lib/
├── core/        (constants, theme, utils, services)
├── data/        (local, remote, models, repositories)
├── providers/
├── features/    (auth, dashboard, transactions, analytics, budgets,
│                 accounts, goals, categories, settings)
├── sync/        (sync_service.dart, sync_queue.dart, conflict_resolver.dart)
└── main.dart

Do not put business logic directly inside widgets. Expected flow: Widget → Provider → Repository → Local DB ↕ Sync Engine ↕ Cloud.

Implemented seams: repository pattern with MVVM. Each feature has one view model in `providers/` (`AccountsViewModel`, `TransactionsViewModel`, ...) that owns its screen state, form-text parsing, validation, currency normalization and date composition, and calls concrete repositories in `data/repositories/` directly. `AppProvider` is only the app session (start-up, cross-feature refresh, guest/signed-in ownership, cross-feature reads). Screens in `features/` render view-model state and read models from `data/models/` (`AnalyticsSnapshot`, `AccountSummary`, `CategoryBudgetProgress`, `GoalProgress`, `ExportResult`) and the `PagingState` from `HistoryPagingController`. Platform file picking is behind `BackupFilePicker`/`AttachmentPicker` in `core/services/`; lifecycle lock/sync side effects are in `AppLifecycleCoordinator`.

### 28. Testing (required)

**Unit tests:** balance calculations, budget calculations, analytics calculations, smart insights, repository logic, sync conflict logic (including the field-level merge from section 18).

**Widget tests:** Dashboard, Add Transaction, Transaction filters, Theme switching, Budget warnings.

**Integration tests:** full Create → View → Edit → Delete flow, and the offline/sync flow: Offline → Create Transaction → Restart App → Transaction Still Exists → Internet Restored → Sync → Cloud Contains Transaction.

Also add a **GitHub Actions** workflow that runs `flutter analyze` and `flutter test` on every push, and builds a release APK as a workflow artifact.

### 29. Required Offline Test (we will run this ourselves)

Turn off internet access completely, then: open the app, view existing transactions, add a transaction, edit it, delete another transaction, close the app, reopen the app, verify all changes remain, restore internet, verify pending changes synchronize with the cloud.

The app fails the offline-first requirement if normal transaction management depends on internet connectivity.

### 30. Advanced / Stretch Requirements (raises the bar)

- **Multi-currency accounts** — an account can hold a non-default currency; the dashboard/analytics must convert to a base currency using a cached exchange rate (fetched when online, last-known rate used offline).
- **List performance at scale** — seed the local DB with 10,000+ transactions and demonstrate the Transaction History list stays smooth (paginated or virtualized queries, not loading everything into memory at once).
- **Encrypted local database** (see Required Technology above) — not optional for this task.

### Documentation (README)

Project overview, features, screenshots, architecture, database design, local database setup, cloud setup, sync strategy, conflict resolution strategy, installation instructions, testing instructions, known limitations.

### Bonus Features (extra credit)

Home screen widget, spending calendar/heatmap, merchant names, receipt images, transaction tags, favorite transactions, duplicate transaction detection, subscription tracker, spending streaks, financial health score, yearly financial report, account transfers, category recommendations, search history, quick-add templates.

### Evaluation Criteria

- Flutter & Code Quality — 20% (architecture, readability, reusable components, null safety, error handling)
- Offline-First Architecture — 20% (local DB reliability, offline CRUD, persistence, sync)
- Features — 15% (transactions, budgets, accounts, analytics, and other required features)
- Cloud Synchronization — 15% (local↔cloud sync, pending ops, deletion handling, conflict management)
- UI/UX — 10% (visual quality, usability, responsiveness, animations, dark mode)
- Testing — 10% (unit, widget, integration test quality)
- Performance — 5% (efficient queries, lists, calculations, rebuilds — including the 10k-transaction stress test)
- Documentation — 5% (README, architecture explanation, setup instructions)

### Rules

- Do not copy an existing GitHub expense tracker.
- Do not store application data only in memory.
- Core functionality must not depend on internet access.
- Do not call the cloud database every time the UI needs data — UI must read from the local data layer.
- Do not hard-code analytics or insights.
- Handle errors properly; maintain clean architecture.
- App must survive restart without losing local changes.
- Cloud sync failures must not block the user.