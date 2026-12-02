# Canvas Diagram

This file is an editable Mermaid canvas for how the expense tracker runs at
runtime. GitHub, GitLab, and most Markdown editors render the blocks below.
Each diagram uses the real class and method names so it can be checked against
the code.

## Startup And Ownership

```mermaid
flowchart TD
    Start([App Process Starts]) --> Binding["WidgetsFlutterBinding.ensureInitialized()"]
    Binding --> Cloud{"AppConfig.cloudConfigured?"}
    Cloud -- Yes --> Supabase["Supabase.initialize(url, publishableKey)"]
    Cloud -- No --> LocalOnly["SupabaseDataSource = null"]
    Supabase --> Remote["SupabaseDataSource(client)"]
    LocalOnly --> OpenDb["AppDatabase.open()"]
    Remote --> OpenDb

    OpenDb --> Settings["SettingsRepository(db)"]
    Settings --> Device["Read Or Create deviceId"]
    Device --> Preferences["CurrencyPreferenceService(remote, settings)"]
    Preferences --> Build["Construct AppProvider, SyncProvider,<br/>AuthProvider, AppLockProvider"]

    Build --> Wire["AuthProvider.onUserChanged =<br/>assignCloudOwner(userId)<br/>sync.setSignedIn(userId != null)<br/>sync.refreshPending()"]
    Wire --> Lifecycle["AppLifecycleCoordinator.initialize()"]
    Lifecycle --> Init["lock.initialize()<br/>sync.initialize()<br/>auth.restore()<br/>app.initialize()"]

    Init --> Restore{"Restored Supabase Session?"}
    Restore -- Yes --> SignedIn["AuthState.signedIn<br/>settings.userId = cloud user<br/>onUserChanged(userId)"]
    Restore -- No --> Guest["AuthState.guest<br/>settings.userId = null<br/>onUserChanged(null)"]

    Guest --> Choice{"auth_choice_made?"}
    Choice -- No --> Welcome["Initial Route: /welcome"]
    Choice -- Yes --> Home["Initial Route: /"]

    SignedIn --> Home
    Welcome --> RunApp
    Home --> RunApp

    RunApp["runApp(LottieSplash(MultiProvider(providers))"] --> PostFrame["Post-Frame Work:<br/>Notifications, Recurring,<br/>Exchange Rates, Connectivity,<br/>Queue Listener"]
    PostFrame --> SyncSchedule{"Signed In?"}
    SyncSchedule -- Yes --> FirstSync["sync.syncNow() After First Frame"]
    SyncSchedule -- No --> Idle["Local Only"]
```

## Feature Request Path

```mermaid
flowchart LR
    subgraph UI["Widget Layer - Intent And State Only"]
        W["Screen Or Form"]
        PState["PagingState / Read Model"]
    end

    subgraph State["Provider Layer - Owns Decisions"]
        AP["AppProvider"]
        AUTH["AuthProvider"]
        SYNC["SyncProvider"]
        LOCK["AppLockProvider"]
    end

    subgraph Data["Repository Layer - Owns Persistence"]
        TX["TransactionRepository"]
        ACC["AccountRepository"]
        CAT["CategoryRepository"]
        BUD["BudgetRepository"]
        GOAL["GoalRepository"]
        REC["RecurringRepository"]
        SET["SettingsRepository"]
    end

    subgraph Local["Local First Storage"]
        DB[("Encrypted Drift SQLite")]
        QUEUE[("Durable Sync Queue")]
        STREAM["Streams / Watchers"]
    end

    subgraph Engine["Sync Engine"]
        SE["SyncEngine.run()"]
        RESOLVE["ConflictResolver"]
        RATES["ExchangeRateService"]
    end

    Cloud[("Supabase<br/>PostgREST + Auth")]

    W -->|"Forward Intent"| AP
    W -->|"Forward Intent"| AUTH
    W -->|"Forward Intent"| LOCK
    W -->|"Render"| PState

    AP --> TX & ACC & CAT & BUD & GOAL & REC & SET
    AUTH --> SET
    LOCK --> SET

    TX & ACC & CAT & BUD & GOAL & REC & SET --> DB
    DB --> STREAM --> AP --> PState --> W

    DB -->|"Every Local Write"| QUEUE
    QUEUE -->|"watchCount()"| SYNC
    SYNC -->|"Debounced"| SE
    SE --> RESOLVE
    SE -->|"Push Then Pull"| Cloud
    Cloud -->|"Remote Rows"| SE
    SE -->|"onRemoteDataApplied — Seed Defaults After Pull, Refresh"| AP
    SE -->|"onSyncCompleted"| SYNC

    AP --> RATES --> DB
```

## Sign-In Guest Handoff

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant S as AuthScreen
    participant AP as AppProvider
    participant A as AuthProvider
    participant D as Sync Guest Data Dialog
    participant SY as SyncProvider

    U->>S: Submit Email + Password
    S->>AP: captureGuestBackupForSignIn()
    AP->>AP: hasGuestData()
    AP->>DB: Export JSON Snapshot
    AP->>DB: Persist pending_guest_backup
    AP-->>S: needsPrompt

    S->>A: signIn(email, password)
    A->>Cloud: Authenticate
    Cloud-->>A: User
    A->>AP: onUserChanged(userId)
    AP->>DB: Clear Guest Rows (Seed Flag Removed)
    A->>SY: setSignedIn(true)
    A->>SY: refreshPending()
    A-->>S: success

    alt Guest Rows Exist
        S->>D: showPostSignInSyncDialog()
        D-->>S: Sync Now Or Not Now
        alt Sync Now
            S->>AP: completeGuestHandoff(syncNow: true)
            AP->>DB: importJson() As Cloud User
            AP->>DB: Remove pending_guest_backup
            AP->>SY: Queue Listener Schedules Sync
            SY->>Cloud: Upload Restored Rows
            S-->>U: Guest Data Queued For Sync
        else Not Now
            S->>AP: completeGuestHandoff(syncNow: false)
            AP->>DB: Keep pending_guest_backup
            Note over AP,DB: Rows Stay Off Cloud
            S-->>U: Guest Data Kept On This Device
            U->>A: Sign Out Later
            A->>AP: onUserChanged(null)
            AP->>DB: Clear Cloud Rows (Seed Flag Removed)
            AP->>DB: importJson() As Guest
            AP->>DB: Remove pending_guest_backup
        end
    else No Guest Rows
        S-->>U: No Prompt
    end

    Note over S,AP: Sign-In Failure Calls<br/>discardCapturedGuestBackup()
```

## History And Export

```mermaid
flowchart TD
    subgraph History["Transaction History"]
        LW["TransactionListScreen"] --> HPC["HistoryPagingController"]
        HPC -->|"20 Rows Per Page"| AP1["AppProvider.fetchHistoryPage()"]
        AP1 --> TX1["TransactionRepository"]
        TX1 --> DB1[("Encrypted SQLite<br/>Indexed Bounded Query")]
        DB1 --> HPC
        HPC -->|"PagingState"| LW
        LW -->|"Search, Filter, Reset"| HPC
    end

    subgraph Export["Export Vertical Slice"]
        EW["Backup Or Transactions Screen"] -->|"ExportKind"| AP2["AppProvider.prepareExport()"]
        AP2 --> BS["BackupService"]
        BS --> DB2[("All Matching Rows")]
        BS --> ES["ExportShareService.write()"]
        ES --> FILE[("Expense Manager Folder<br/>CSV Or JSON File")]
        FILE --> ERS["ExportReadySheet"]
        ERS -->|"Done"| CLOSE([Close])
        ERS -->|"Share File"| SHARE["AppProvider.shareExport()"]
    end

    HISTORY_NOTE["Widgets Render State And Forward Intent Only"]
    HISTORY_NOTE -.-> LW
    HISTORY_NOTE -.-> EW
```

## Lock And Lifecycle

```mermaid
flowchart LR
    APP["AppLifecycleCoordinator"] -->|"App Paused Or Detached"| LOCK["AppLockProvider.lock()"]
    LOCK --> SCREEN["Lock Screen"]
    SCREEN --> AUTH["LocalAuthentication<br/>Device PIN / Biometric"]
    AUTH -->|"Success"| RESUME["Resume App"]
    AUTH -->|"Cancel Or Timeout"| SCREEN
    APP -->|"App Resumed"| SYNC["SyncProvider.scheduleSync(delay: Duration.zero)"]
```

For a screen-by-screen explanation of every feature, see
[Feature Explanation Diagrams](Feature%20Explanation%20Diagrams.md). For the
push-pull engine with worked conflict and delete examples, see
[Sync Engine Explanation](Sync%20Engine%20Explanation.md).

## Legend

- **Solid arrows** are direct calls or renders.
- **Dashed arrows** are notes or non-runtime guidance.
- **Cylinders** are durable state.
- **Cloud** is reached only through `SyncEngine` and `SupabaseDataSource`.
- **Widgets** render state and forward intent; decisions stay in providers.
