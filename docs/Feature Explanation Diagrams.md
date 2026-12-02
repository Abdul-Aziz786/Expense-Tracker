# Feature Explanation Diagrams

This document explains the whole app feature by feature and screen by screen.
Every diagram uses the real class and method names from the code, so it can be
checked against the implementation. For the runtime canvas, see
[Canvas Diagram](Canvas%20Diagram.md). For a dedicated sync walkthrough with
examples, see [Sync Engine Explanation](Sync%20Engine%20Explanation.md).

## How To Read These Diagrams

- **Solid arrows** are direct calls, renders, or data writes.
- **Dashed arrows** are callbacks, streams, or notes.
- **Cylinders** are durable state.
- **Widget nodes** only render state and forward intent. They do not call
  repositories, parse money, or perform file I/O.
- **View model, repository and service nodes** own decisions.

## 1. Whole App Layer Map

```mermaid
flowchart TD
    subgraph UI["Widget Layer - Render And Intent"]
        SCREEN["Screen Or Form"]
        STATE["Read Model Or PagingState"]
    end

    subgraph APP["Application Layer - Decisions"]
        AP["AppProvider Facades"]
        AUTH["AuthProvider"]
        LOCK["AppLockProvider"]
        SYNC["SyncProvider"]
        CTRL["AnalyticsViewModel<br/>HistoryPagingController"]
    end

    subgraph DOMAIN["Domain Layer - Pure Rules"]
        USE["Use Cases And Commands"]
        SNAP["AppSnapshotService"]
        ANALYTICS["AnalyticsService"]
        BUDGET["BudgetService"]
        INSIGHT["InsightsService"]
        RATES["ExchangeRateService"]
    end

    subgraph DATA["Data Layer - Persistence"]
        REPO["Repositories"]
        DAO["Drift DAOs"]
        DB[("Encrypted SQLite")]
        QUEUE[("Durable sync_queue")]
    end

    subgraph CLOUD["Cloud Boundary"]
        ENGINE["SyncEngine"]
        DS["SupabaseDataSource"]
        SUPABASE[("Supabase Auth + PostgREST")]
    end

    SCREEN -->|"Forward Intent"| AP
    SCREEN -->|"Forward Intent"| AUTH
    SCREEN -->|"Forward Intent"| LOCK
    SCREEN -->|"Render"| STATE

    AP --> USE
    AP --> SNAP
    AP --> RATES
    CTRL --> AP
    SNAP --> ANALYTICS & BUDGET & INSIGHT

    USE --> REPO --> DAO --> DB
    DB -.->|"Streams"| AP
    DB -->|"Every Local Write"| QUEUE

    QUEUE -.->|"watchCount()"| SYNC
    SYNC -->|"Debounced syncNow()"| ENGINE
    ENGINE --> DS --> SUPABASE
    SUPABASE -.->|"fetchSince()"| ENGINE
    ENGINE -.->|"onLocalDataChanged"| AP
    ENGINE -.->|"onSyncCompleted"| AP

    AUTH -->|"assignCloudOwner()"| AP
    AUTH -->|"setSignedIn()"| SYNC
    LOCK -->|"Device Credential"| DEVICE["Android Keystore<br/>And BiometricPrompt"]
```

## 2. Screen Map And Navigation

```mermaid
flowchart TD
    START([App Start]) --> GATE{"App Lock enabled<br/>and locked?"}
    GATE -- Yes --> LOCK["LockScreen<br/>unlockWithDeviceCredential()"]
    LOCK -- Success --> CHOICE
    GATE -- No --> CHOICE{"auth_choice_made?"}

    CHOICE -- No --> WELCOME["/welcome<br/>WelcomeScreen"]
    CHOICE -- Yes --> SHELL["/<br/>AppShell"]

    WELCOME -- "Sign In Or Create Account" --> AUTH["/auth<br/>AuthScreen"]
    WELCOME -- "Continue as Guest" --> SHELL
    AUTH -- Success --> SHELL

    SHELL --> TABS["IndexedStack<br/>Stable Tab Instances"]
    TABS --> DASH["Dashboard"]
    TABS --> ANALYTICS_SCREEN["Analytics"]
    TABS --> TRANSACTIONS["Transactions"]
    TABS --> SETTINGS["Settings"]

    SHELL -->|"Centre + Only"| FORM["TransactionFormScreen<br/>Add Transaction"]

    DASH -->|"Budget Card"| BUDGET["BudgetScreen"]
    DASH -->|"Chart Tap"| TRANSACTIONS
    DASH -->|"See All"| TRANSACTIONS
    TRANSACTIONS -->|"Edit Swipe"| FORM_EDIT["TransactionFormScreen<br/>Edit Transaction"]
    TRANSACTIONS -->|"Filter"| FILTER["FilterSheet"]
    TRANSACTIONS -->|"Export"| EXPORT_SHEET["ExportReadySheet"]

    SETTINGS --> ACCOUNTS["AccountsScreen"]
    SETTINGS --> CATEGORIES["CategoriesScreen"]
    SETTINGS --> GOALS["GoalsScreen"]
    SETTINGS --> RECURRING["RecurringScreen"]
    SETTINGS --> BACKUP["BackupScreen"]
    SETTINGS --> BUDGET
    SETTINGS --> AUTH
```

## 3. Startup And First Launch

```mermaid
flowchart TD
    PROC([App Process Starts]) --> BIND["WidgetsFlutterBinding.ensureInitialized()"]
    BIND --> CONFIG{"AppConfig.cloudConfigured?"}
    CONFIG -- Yes --> SUPA["Supabase.initialize(url, publishableKey)"]
    CONFIG -- No --> LOCAL["SupabaseDataSource = null"]
    SUPA --> REMOTE["SupabaseDataSource(client)"]
    LOCAL --> OPEN["AppDatabase.open()"]
    REMOTE --> OPEN

    OPEN --> KEY["SecureKeyStore<br/>256-bit database key"]
    KEY --> SETTINGS["SettingsRepository<br/>Read Or Create deviceId"]
    SETTINGS --> BUILD["Construct AppProvider, SyncProvider,<br/>AuthProvider, AppLockProvider"]

    BUILD --> WIRE["Wire callbacks:<br/>assignCloudOwner(), setSignedIn(),<br/>refreshPending(), refreshAfterRemoteData()"]
    WIRE --> INIT["lock.initialize()<br/>sync.initialize()<br/>auth.restore()<br/>app.initialize()"]

    INIT --> RESTORED{"Restored Supabase Session?"}
    RESTORED -- Yes --> SIGNED["AuthState.signedIn<br/>Initial Route /"]
    RESTORED -- No --> GUEST{"auth_choice_made?"}
    GUEST -- No --> FIRST["Initial Route /welcome"]
    GUEST -- Yes --> GUESTHOME["AuthState.guest<br/>Initial Route /"]

    SIGNED --> RUN["runApp(LottieSplash)"]
    GUESTHOME --> RUN
    FIRST --> RUN

    RUN --> POST["Post-Frame Work:<br/>Notifications, Recurring, Rates,<br/>Connectivity, Sync"]
```

## 4. Dashboard Screen

```mermaid
flowchart LR
    subgraph WIDGETS["Dashboard Widgets"]
        D["DashboardScreen"]
        CARDS["DashboardSummaryCards"]
        BUD["DashboardBudgetCard"]
        CHART["DashboardIncomeExpenseChart"]
        RECENT["DashboardRecentTransactions"]
        INSIGHTS["DashboardInsightsSection"]
        CHIP["DashboardSyncChip"]
        PROMPT["DashboardCloudPromptCard"]
    end

    subgraph PROVIDERS["Providers"]
        AP["AppProvider"]
        SYNC["SyncProvider"]
        AUTH["AuthProvider"]
    end

    D -->|"Select Fields"| AP
    D -->|"Watch"| SYNC
    D -->|"Watch"| AUTH

    AP -->|"balanceCents<br/>allTotals<br/>monthIncome<br/>monthExpense"| CARDS
    AP -->|"budgetSnapshot<br/>budgetWarning"| BUD
    AP -->|"inBaseTransactions(recent)"| RECENT
    AP -->|"insights"| INSIGHTS
    AP -->|"currencyCode"| D

    SYNC -->|"statusLabel"| CHIP
    CHIP -->|"scheduleSync(Duration.zero)"| SYNC
    AUTH -->|"Signed Out"| PROMPT

    CHART -->|"setFilter(type)"| AP
    BUD -->|"Open Budgets"| BUDGET_SCREEN["BudgetScreen"]
    RECENT -->|"See All"| HISTORY["TransactionListScreen"]
    D -->|"onRefresh"| AP

    AP -.->|"Encrypted SQLite Streams"| DB[("Local Data")]
    RATES["ExchangeRateService<br/>Cached Rates"] -.-> AP
```

## 5. Add Or Edit Transaction Screen

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant F as TransactionFormScreen
    participant AP as AppProvider
    participant UC as TransactionsViewModel
    participant REPO as TransactionRepository
    participant DB as Encrypted SQLite
    participant Q as Durable sync_queue

    U->>F: Open Centre + Or Edit Swipe
    F->>AP: loadTransactionDraft(transactionId)
    AP->>UC: loadDraft(id, categories, accounts)
    UC->>REPO: find(id)
    REPO-->>UC: Existing Transaction Or Null
    UC-->>AP: TransactionDraft With Defaults
    AP-->>F: Draft

    U->>F: Enter Amount, Note, Date, Recurrence
    F->>AP: validateAmountText(text)
    F->>AP: saveTransactionDraft(draft, id)
    AP->>UC: saveDraft(draft, add, update)
    UC->>UC: MoneyInput.parseCents()
    UC->>UC: Compose occurredAt From Date + Time
    alt New Recurring Transaction
        UC->>REPO: recurring.add(RecurringInput)
    end
    alt Add
        UC->>REPO: add(TransactionInput)
    else Edit
        UC->>REPO: update(id, TransactionInput)
    end
    REPO->>DB: Write Row With Sync Metadata
    DB->>Q: Enqueue Create Or Update
    DB-->>AP: Stream Refresh
    AP-->>F: Success
    F-->>U: Pop To Previous Screen
```

## 6. Transaction History Screen

```mermaid
flowchart TD
    subgraph UI["Transaction History UI"]
        SCREEN["TransactionListScreen"]
        BAR["TransactionFiltersBar"]
        SHEET["FilterSheet"]
        LIST["TransactionHistorySection"]
        PAGED["PagedListView"]
        TILE["HistoryTile"]
    end

    subgraph CTRL["Pagination Controller"]
        HPC["HistoryPagingController"]
        STATE["PagingState<br/>Pages + Keys + Error"]
    end

    subgraph APP["Provider And Use Cases"]
        AP["AppProvider"]
        UC["TransactionsViewModel"]
        REPO["TransactionRepository"]
    end

    SCREEN --> BAR
    BAR -->|"Search"| AP
    BAR --> SHEET
    SHEET -->|"Type, Category, Account,<br/>Date Range, Amount"| AP
    AP -->|"setFilter() Increments dataRevision"| HPC
    HPC -->|"updateQuery(filter, revision)"| STATE
    STATE --> LIST --> PAGED --> TILE

    PAGED -->|"fetchNextPage()"| HPC
    HPC -->|"20 Rows Per Page"| AP
    AP --> UC --> REPO --> DB[("Encrypted SQLite<br/>Indexed Bounded Query")]

    TILE -->|"Edit Swipe"| EDIT["TransactionFormScreen"]
    TILE -->|"Delete Swipe"| AP
    TILE -->|"Undo"| AP
    AP -->|"softDelete() Or restore()"| REPO

    SCREEN -->|"Export Filtered CSV"| EXPORT["ExportReadySheet"]
```

## 7. Analytics Screen

```mermaid
flowchart TD
    subgraph UI["Analytics Widgets"]
        SCREEN["AnalyticsScreen"]
        CONTENT["_AnalyticsContent"]
        RANGE["_AnalyticsRangeSelector"]
        CARDS["_AnalyticsSummaryCards"]
        PIE["_AnalyticsCategoryCard<br/>Donut + Legend"]
        TREND["_AnalyticsTrendCard<br/>Line Chart"]
    end

    subgraph STATE["View model"]
        AC["AnalyticsViewModel"]
        FUTURE["Future Of AnalyticsSnapshot"]
    end

    subgraph DOMAIN["Domain"]
        AP["AppProvider.loadAnalytics(range)"]
        RULES["AppPolicies.analytics()"]
        SNAPSHOT["AnalyticsSnapshot"]
        RATES["ExchangeRateService<br/>Cached Rates"]
    end

    SCREEN -->|"Creates"| AC
    SCREEN --> CONTENT
    CONTENT -->|"Render"| RANGE & CARDS & PIE & TREND
    CONTENT -->|"setRange(), selectPie(),<br/>toggleIncome(), toggleExpense()"| AC
    AC --> FUTURE --> CONTENT
    AC -->|"_load()"| AP
    AP --> RULES --> SNAPSHOT --> FUTURE
    RATES -.->|"baseCurrency + accountCurrencies"| AP

    AP -.->|"dataRevision Change"| AC
    AC -.->|"refresh() Calls refreshAll()"| AP
```

## 8. Budgets Screen

```mermaid
flowchart LR
    subgraph UI["Budget Widgets"]
        SCREEN["BudgetScreen"]
        SUMMARY["BudgetSummaryCard"]
        TILES["CategoryBudgetTile"]
        DIALOG["Category Budget Dialog"]
    end

    AP["AppProvider"]
    SNAP["BudgetSnapshot"]
    PROGRESS["CategoryBudgetProgress"]
    SVC["BudgetService"]
    REPO["BudgetRepository"]
    DB[("Encrypted SQLite")]
    NOTE["NotificationService"]

    SCREEN --> SUMMARY
    SCREEN --> TILES
    TILES --> DIALOG
    SUMMARY -->|"setBudgetFromText(text)"| AP
    DIALOG -->|"setCategoryBudgetFromText(id, text)"| AP

    AP --> SNAP --> SUMMARY
    AP --> PROGRESS --> TILES
    AP --> SVC --> REPO --> DB
    AP -.->|"On Refresh"| NOTE
```

## 9. Accounts And Wallets Screen

```mermaid
flowchart LR
    subgraph UI["Account Widgets"]
        SCREEN["AccountsScreen"]
        BALANCE["AccountBalanceCard"]
        TILE["AccountTile"]
        FORM["AccountEditorForm"]
    end

    AP["AppProvider"]
    UC["AccountsViewModel"]
    CMD["AccountCommands"]
    REPO["AccountRepository"]
    DB[("Encrypted SQLite")]
    RATES["ExchangeRateService"]

    SCREEN --> BALANCE
    SCREEN --> TILE --> FORM
    FORM -->|"saveAccount(), deleteAccount()"| AP
    AP --> UC
    UC -->|"AccountSummary List"| TILE
    AP --> CMD --> REPO --> DB
    RATES -.->|"Convert Non-Default Currencies"| UC
```

## 10. Categories Screen

```mermaid
flowchart LR
    subgraph UI["Category Widgets"]
        SCREEN["CategoriesScreen"]
        TILE["CategoryTile"]
        FORM["CategoryEditorForm"]
    end

    AP["AppProvider"]
    CMD["CategoryCommands"]
    REPO["CategoryRepository"]
    DB[("Encrypted SQLite")]

    SCREEN -->|"Group By Income Or Expense"| TILE
    TILE --> FORM
    FORM -->|"saveCategory(name, type, icon,<br/>color, archived)"| AP
    AP --> CMD --> REPO --> DB
    DB -.->|"Watch All"| AP
    AP -.-> TILE
```

## 11. Recurring Transactions Screen

```mermaid
flowchart LR
    subgraph UI["Recurring Widgets"]
        SCREEN["RecurringScreen"]
        INFO["RecurringInfoCard"]
        CARD["RecurringRuleCard"]
        FORM["RecurringRuleEditor"]
    end

    AP["AppProvider"]
    CMD["RecurringCommands"]
    REPO["RecurringRepository"]
    TXREPO["TransactionRepository"]
    DB[("Encrypted SQLite")]
    NOTE["NotificationService"]

    SCREEN --> INFO
    SCREEN --> CARD --> FORM
    CARD -->|"setRecurringActive(), deleteRecurring()"| AP
    FORM -->|"saveRecurringRule()"| AP
    SCREEN -->|"Generate Due Transactions Now"| AP
    AP --> CMD --> REPO --> DB
    CMD -->|"generateRecurring()"| TXREPO --> DB
    AP -.->|"Schedule Reminders"| NOTE
```

## 12. Savings Goals Screen

```mermaid
flowchart LR
    subgraph UI["Goal Widgets"]
        SCREEN["GoalsScreen"]
        CARD["GoalCard"]
        EDITOR["GoalEditorSheet"]
        CONTRIB["GoalContributionDialog"]
    end

    AP["AppProvider"]
    PROGRESS["GoalProgress.percent"]
    CMD["GoalCommands"]
    REPO["GoalRepository"]
    DB[("Encrypted SQLite")]

    SCREEN --> CARD
    CARD --> EDITOR
    CARD --> CONTRIB
    EDITOR -->|"saveGoal()"| AP
    CONTRIB -->|"contributeToGoal()"| AP
    CARD -->|"deleteGoal()"| AP
    AP --> PROGRESS --> CARD
    AP --> CMD --> REPO --> DB
```

## 13. Settings Screen

```mermaid
flowchart TD
    subgraph UI["Settings Cards"]
        SCREEN["SettingsScreen"]
        ACCOUNT["_SettingsAccountCard"]
        APPEARANCE["_SettingsAppearanceCard"]
        PREFS["_SettingsPreferencesCard"]
        NAV["_SettingsNavigationCard"]
        ABOUT["_SettingsAboutCard"]
        RESET["_SettingsClearDataDialog"]
    end

    AP["AppProvider"]
    AUTH["AuthProvider"]
    SYNC["SyncProvider"]
    LOCK["AppLockProvider"]

    SCREEN --> ACCOUNT
    SCREEN --> APPEARANCE
    SCREEN --> PREFS
    SCREEN --> NAV
    SCREEN --> ABOUT

    ACCOUNT -->|"Sign In Or Sign Out"| AUTH
    ACCOUNT -->|"Sync Now"| SYNC
    APPEARANCE -->|"setThemeMode(), setCurrency()"| AP
    PREFS -->|"setNotifications()"| AP
    PREFS -->|"setEnabled()"| LOCK
    NAV -->|"Accounts, Budgets, Categories,<br/>Goals, Recurring, Backup"| SCREENS["Feature Screens"]
    ABOUT --> RESET
    RESET -->|"clearLocalData()"| AP
```

## 14. Backup And Export Flow

```mermaid
flowchart TD
    subgraph ENTRY["Export Entry Points"]
        BACKUP["BackupScreen"]
        HISTORY["TransactionListScreen"]
    end

    AP["AppProvider.prepareExport()"]
    UC["BackupViewModel"]
    SVC["BackupService"]
    REPO["TransactionRepository"]
    DB[("Encrypted SQLite")]
    SHARE_SVC["ExportShareService"]
    WRITER["ExportFileWriter"]
    FILE[("Expense Manager Folder<br/>Download Or Documents")]
    SHEET["ExportReadySheet"]
    RESULT["ExportResult<br/>Name + Folder + Counts + Size"]

    BACKUP -->|"ExportKind.jsonBackup"| AP
    HISTORY -->|"filteredTransactionsCsv"| AP
    AP --> UC
    UC --> SVC
    UC --> REPO
    SVC --> DB
    REPO --> DB
    UC --> SHARE_SVC
    SHARE_SVC --> WRITER --> FILE
    WRITER --> RESULT --> SHEET
    SHEET -->|"Done"| CLOSE([Close])
    SHEET -->|"Share File"| AP2["AppProvider.shareExport()"] --> SYSTEM["System Share Sheet"]

    IMPORT["BackupScreen Import"] --> PICK["BackupFilePicker"]
    PICK --> VALIDATE["BackupValidator"]
    VALIDATE --> IMPORTJSON["BackupService.importJson()"]
    IMPORTJSON --> DB
```

## 15. App Lock And Lifecycle

```mermaid
flowchart TD
    subgraph SETUP["Enable App Lock"]
        SETTINGS["SettingsScreen"]
        LOCKPROV["AppLockProvider.setEnabled(true)"]
        DEVICE1["LocalAuthentication.authenticate<br/>biometricOnly: false"]
    end

    SETTINGS --> LOCKPROV --> DEVICE1
    DEVICE1 -- Success --> ENABLED["appLockEnabled = true"]

    subgraph RUNTIME["Runtime Gate"]
        BUILDER["MaterialApp.builder"]
        LOCKED{"enabled And Not unlocked?"}
        LOCKSCREEN["LockScreen"]
        DEVICE2["unlockWithDeviceCredential()"]
        APP["Financial Screens"]
        LIFECYCLE["AppLifecycleCoordinator"]
    end

    BUILDER --> LOCKED
    LOCKED -- Yes --> LOCKSCREEN --> DEVICE2
    DEVICE2 -- Success --> APP
    LOCKED -- No --> APP

    LIFECYCLE -->|"Paused Or Detached"| LOCKNOW["AppLockProvider.lock()"]
    LIFECYCLE -->|"Resumed"| SYNCNOW["SyncProvider.scheduleSync(Duration.zero)"]
```

## 16. Multi-Currency Reporting

```mermaid
flowchart TD
    SETTINGS["SettingsScreen"] -->|"setCurrency(code)"| AP["AppProvider"]
    AP --> PREF["CurrencyPreferenceService"]
    PREF -->|"Signed In: upsertCurrencyPreference()"| CLOUD["user_preferences<br/>Scoped By auth.uid()"]
    PREF -->|"Offline Failure"| PENDING["pendingCurrencyCode<br/>pendingCurrencyOwner"]
    PENDING -->|"Next pull() Uploads Owner-Scoped Choice"| CLOUD
    CLOUD -->|"pull() Applies Last Choice"| AP

    API["Frankfurter API<br/>USD Base"] --> RATES["ExchangeRateService.refresh()"]
    RATES --> CACHE[("exchange_rates<br/>Cached Rates")]
    CACHE --> CONVERT["convertWith(cents, from, to, rates)"]
    CONVERT --> DASHBOARD["DashboardSummaryCards"]
    CONVERT --> ANALYTICS["AnalyticsSnapshot"]

    ACCOUNTS["AccountsScreen"] -->|"Account Currency"| AP
    AP -->|"accountCurrencies"| CONVERT
```

## Legend

- **Widget Layer** renders provider-produced read models and forwards intent.
- **Application Layer** owns state, ordering, and user-visible decisions.
- **Domain Layer** performs pure calculations and policy checks.
- **Data Layer** owns persistence, queries, and sync metadata writes.
- **Cloud** is reached only through `SyncEngine` and `SupabaseDataSource`.
- Every local write is visible immediately; sync is a background concern.
