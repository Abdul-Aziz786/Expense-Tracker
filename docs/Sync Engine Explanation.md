# Sync Engine Explanation

The sync engine is deliberately separate from the UI. A transaction is saved to
the encrypted local database first, appears immediately, and is uploaded later
by `SyncEngine`. Guest mode never touches the cloud.

For the screen-by-screen view of the app, see
[Feature Explanation Diagrams](Feature%20Explanation%20Diagrams.md). For a
runtime overview, see [Canvas Diagram](Canvas%20Diagram.md).

## 1. Components

```mermaid
flowchart TD
    subgraph UI["Widget Layer"]
        SCREEN["Screen Or Form"]
        STATUS["Sync Status Chip"]
    end

    subgraph TRIGGERS["Sync Triggers"]
        QUEUE_STREAM["sync_queue.watchCount()"]
        CONNECTIVITY["Connectivity.onConnectivityChanged"]
        RESUME["AppLifecycleCoordinator On Resume"]
        SIGNIN["AuthProvider On Sign-In"]
        WORK["Workmanager Every 6 Hours"]
        MANUAL["Sync Now Button"]
    end

    subgraph PROVIDER["SyncProvider"]
        SCHEDULE["scheduleSync(delay: 400ms)"]
        NOW["syncNow()"]
        STATE["SyncState + pendingChanges<br/>lastSyncAt + error"]
    end

    subgraph ENGINE["SyncEngine"]
        RUN["run()"]
        PUSH["_push()"]
        PULL["_pull()"]
        RESOLVE["ConflictResolver"]
        REQUEUE["_queueMissingDefaults()"]
    end

    subgraph LOCAL["Local Durable State"]
        DB[("Encrypted SQLite")]
        OUTBOX[("sync_queue<br/>Durable Outbox")]
        WATERMARK[("lastSyncAt<br/>Remote Watermark")]
    end

    CLOUD[("Supabase<br/>Auth + PostgREST")]

    SCREEN -->|"Forward Intent"| MANUAL
    STATE --> STATUS

    QUEUE_STREAM --> SCHEDULE
    CONNECTIVITY --> SCHEDULE
    RESUME --> SCHEDULE
    SIGNIN --> NOW
    WORK --> NOW
    MANUAL --> NOW

    NOW --> RUN --> PUSH --> CLOUD
    CLOUD --> PULL --> RESOLVE
    PULL --> REQUEUE
    PULL --> WATERMARK
    PUSH --> OUTBOX
    RESOLVE --> DB
    OUTBOX --> DB
    DB --> QUEUE_STREAM
    RUN -.->|"SyncReport"| STATE
    RUN -.->|"onLocalDataChanged"| APP["AppProvider.refreshAfterRemoteData()"]
    RUN -.->|"onSyncCompleted"| PREF["AppProvider.syncCurrencyPreference()"]
```

## 2. One Sync Pass

```mermaid
flowchart TD
    START([syncNow() Called]) --> SIGNED{"Signed In And<br/>Engine Exists?"}
    SIGNED -- No --> REFRESH["refreshPending()<br/>Stay Local Only"]
    SIGNED -- Yes --> RUNNING{"Already Syncing?"}
    RUNNING -- Yes --> FLAG["Set _syncRequestedWhileRunning = true"]
    RUNNING -- No --> SET["state = syncing<br/>notifyListeners()"]

    SET --> RUN["SyncEngine.run()<br/>30s Provider Timeout"]
    RUN --> NET{"hasInternet?"}
    NET -- No --> OFFLINE["onLocalDataChanged()<br/>Return SyncState.offline"]

    NET -- Yes --> PUSH["_push() Every Outbox Row"]
    PUSH --> PULL["_pull() Every Entity Spec"]
    PULL --> REFRESHLOCAL["onLocalDataChanged()"]
    REFRESHLOCAL --> WATERMARK["Write Remote Watermark<br/>When Pull Returned Rows"]
    WATERMARK --> REPORT{"Any Upload Failures?"}
    REPORT -- No --> SYNCED["SyncState.synced"]
    REPORT -- Yes --> FAILED["SyncState.failed<br/>Rows Stay Queued"]

    SYNCED --> REQUEUED{"report.requeued > 0?"}
    FAILED --> REQUEUED
    REQUEUED -- Yes --> AGAIN["scheduleSync() Another Pass"]
    REQUEUED -- No --> FINISH["refreshPending()"]
    AGAIN --> FINISH
    FLAG --> FINISH
    OFFLINE --> FINISH
    REFRESH --> FINISH
```

## 3. Push Path

```mermaid
sequenceDiagram
    autonumber
    participant E as SyncEngine._push()
    participant Q as sync_queue
    participant DB as Encrypted SQLite
    participant R as SupabaseDataSource
    participant C as Supabase PostgREST

    E->>Q: all()
    loop Each Queued Item
        E->>DB: _findById(spec, entityId)
        alt Row Missing
            E->>Q: dequeue(item.id)
        else Row Exists
            E->>R: upsert(spec.table, record.toWire())
            R->>C: upsert(row, onConflict: id)
            C-->>R: Success
            E->>DB: Mark synced<br/>Write baseSnapshot + baseUpdatedAt
            E->>Q: dequeue(item.id)
        end
    end
    Note over E,Q: A failed row keeps its outbox entry.<br/>Later rows in the batch still run.
```

`record.toWire()` always sets `sync_status` to `synced`. Pending values describe
the local outbox and are never uploaded; a cloud tombstone is identified by
`deleted_at`.

## 4. Pull Path

```mermaid
flowchart TD
    START([_pull() Starts]) --> SINCE["Read lastSyncAt"]
    SINCE --> LOOP["For Each entitySpec"]
    LOOP --> FETCH["remote.fetchSince(table, since, offset)<br/>500 Rows Per Page"]

    FETCH --> ROWS{"Rows Returned?"}
    ROWS -- No --> NEXT["Next Entity Spec"]
    ROWS -- Yes --> NORMALIZE["normalizeWire(spec, row)"]
    NORMALIZE --> WATERMARK["Track Max Remote updated_at"]
    WATERMARK --> LOOKUP{"Local Row Exists?"}

    LOOKUP -- No --> INSERT["_upsert incoming<br/>syncStatus = synced"]
    LOOKUP -- Yes --> MERGE["ConflictResolver.resolve()<br/>Base + Local + Remote"]

    MERGE --> DELETE{"shouldStayDeleted()?"}
    DELETE -- Yes --> TOMBSTONE["Keep deletedAt<br/>Status = pendingDelete"]
    DELETE -- No --> RESTORE["Clear deletedAt"]

    TOMBSTONE --> PENDING{"Was Pending<br/>Or Needs Repush?"}
    RESTORE --> PENDING
    PENDING -- Yes --> ENQUEUE["syncQueueDao.enqueue()<br/>create, update, or delete"]
    PENDING -- No --> CLEAN["syncStatus = synced"]

    ENQUEUE --> WRITE["_upsert mergedRecord"]
    CLEAN --> WRITE
    INSERT --> WRITE
    WRITE --> MORE{"Page Full?"}
    MORE -- Yes --> FETCH
    MORE -- No --> NEXT

    NEXT --> DONE{"All Entities Done?"}
    DONE -- No --> LOOP
    DONE -- Yes --> DEFAULT{"Full Pull?"}
    DEFAULT -- Yes --> MISSING["_queueMissingDefaults(remoteIds)"]
    DEFAULT -- No --> RETURN([Return pulled, conflicts,<br/>watermark, requeued])
    MISSING --> RETURN
```

## 5. Field-Level Merge Rule

```mermaid
flowchart TD
    START([For Each Business Field]) --> BASE{"Base → Local<br/>Changed?"}
    BASE -- No --> REMOTECHANGED{"Base → Remote<br/>Changed?"}
    BASE -- Yes --> REMOTECHANGED2{"Base → Remote<br/>Changed?"}

    REMOTECHANGED -- No --> KEEPLOCAL["Keep Local Or Base"]
    REMOTECHANGED -- Yes --> SAME1{"Values Equal?"}
    SAME1 -- Yes --> ONCE["Accept Once"]
    SAME1 -- No --> REMOTEWINS["Remote Changed Only<br/>Remote Wins"]

    REMOTECHANGED2 -- No --> LOCALWINS["Local Changed Only<br/>Local Wins"]
    REMOTECHANGED2 -- Yes --> SAME2{"Values Equal?"}
    SAME2 -- Yes --> ONCE
    SAME2 -- No --> LWW["True Conflict<br/>Newer FieldRevision Wins"]

    LWW --> TIE{"Same Timestamp?"}
    TIE -- Yes --> DEVICE["Larger deviceId Wins"]
    TIE -- No --> WINNER["Later changedAt Wins"]
```

`systemFields` such as `id`, `userId`, `createdAt`, `updatedAt`, `syncStatus`,
`baseSnapshot`, and `fieldRevisions` are excluded from the merge. Each business
field carries its own `FieldRevision`, so a note edit and an amount edit do not
compete with each other.

## 6. Worked Example: Offline Edit To Cloud

Example starting row:

```text
id: tx_42
note: "Lunch"
amountCents: 20000
syncStatus: synced
```

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant F as TransactionFormScreen
    participant AP as AppProvider
    participant UC as TransactionsViewModel
    participant DB as Encrypted SQLite
    participant Q as sync_queue
    participant SP as SyncProvider
    participant SE as SyncEngine
    participant SUP as Supabase

    Note over U,DB: Device Is Offline
    U->>F: Edit Lunch To Team Lunch, ₹250.00
    F->>AP: saveTransactionDraft(draft, id: tx_42)
    AP->>UC: saveDraft()
    UC->>DB: update tx_42 As pendingUpdate
    DB->>Q: Enqueue Update
    DB-->>AP: Stream Refresh
    AP-->>F: Success
    F-->>U: Shows Team Lunch Immediately

    Note over U,DB: App Restart
    U->>AP: App Opens
    AP->>DB: initialize() Loads Local Rows
    SP->>Q: initialize() → refreshPending()
    Q-->>SP: 1 Pending Change
    SP-->>U: "Offline • 1 changes will sync later"

    Note over SP,SUP: Connectivity Returns
    SP->>SE: scheduleSync() → syncNow() → run()
    SE->>SE: _push() Reads Outbox
    SE->>SUP: upsert(tx_42, toWire())
    SUP-->>SE: Success
    SE->>DB: Mark synced + Write baseSnapshot
    SE->>Q: dequeue()
    SE->>SUP: _pull() fetchSince(lastSyncAt)
    SUP-->>SE: tx_42 + Any Other Changed Rows
    SE->>DB: Merge And Upsert
    SE->>DB: Write New Remote Watermark
    SE-->>AP: onLocalDataChanged()
    AP-->>U: Dashboard And Analytics Refresh
```

## 7. Worked Example: Two Devices, Two Fields

This example shows why field-level provenance matters.

```text
Base row:    amountCents = 20000, note = "Lunch"
Device A:    note = "Team Lunch" at 13:05
Device B:    amountCents = 30000 at 13:07
```

```mermaid
sequenceDiagram
    autonumber
    participant A as Device A
    participant B as Device B
    participant SUP as Supabase
    participant MERGE as ConflictResolver

    A->>A: Change note Only
    A->>SUP: Push note Revision 13:05
    Note over SUP: amount = 20000<br/>note = Team Lunch

    B->>B: Change amount Only
    B->>SUP: Pull Remote Row
    SUP-->>B: amount = 20000, note = Team Lunch

    B->>MERGE: resolve(base, local, remote)
    MERGE-->>B: note = Team Lunch<br/>amount = 30000
    Note over MERGE: note Changed Remote-Only → Remote Wins<br/>amount Changed Local-Only → Local Wins

    B->>B: Upsert Merged Row<br/>Status = pendingUpdate
    B->>SUP: Repush Merged Row
    Note over SUP: Both Edits Survive:<br/>amount = 30000<br/>note = Team Lunch
```

## 8. Worked Example: True Same-Field Conflict

```mermaid
flowchart TD
    BASE["Base Row<br/>amountCents = 20000"] --> A["Device A<br/>amountCents = 25000<br/>FieldRevision 13:05"]
    BASE --> B["Device B<br/>amountCents = 30000<br/>FieldRevision 13:07"]

    A --> CHECK{"Both Sides Changed<br/>The Same Field?"}
    B --> CHECK
    CHECK -- Yes --> LWW["Compare FieldRevision"]
    LWW --> WIN["13:07 Is Newer<br/>amountCents = 30000"]

    TIE["Equal Timestamp"] --> DEVICE["Larger deviceId Wins<br/>Deterministic Convergence"]
```

Only the genuinely competing field resolves by Last-Write-Wins. Other fields on
the same row still merge independently.

## 9. Worked Example: Delete Versus Undo

```mermaid
sequenceDiagram
    autonumber
    actor U as User
    participant UI as HistoryTile
    participant AP as AppProvider
    participant UC as TransactionsViewModel
    participant DB as Encrypted SQLite
    participant SE as SyncEngine
    participant SUP as Supabase

    U->>UI: Swipe Delete
    UI->>AP: deleteTransaction(id)
    AP->>UC: delete(id)
    UC->>DB: softDelete(id)<br/>deletedAt + pendingDelete
    DB->>SE: Durable Outbox Entry

    U->>UI: Tap Undo Before Cloud Sees Delete
    UI->>AP: undoDelete(id)
    AP->>UC: undoDelete(id)
    UC->>UC: Await In-Flight Delete
    UC->>DB: restore(id)<br/>Newer deletedAt Revision

    SE->>SUP: Pull Remote Tombstone
    SE->>SE: shouldStayDeleted()<br/>Compares deletedAt Revisions
    Note over SE: Newer Restore Wins
    SE->>DB: Merged Row Is Live<br/>Status = pendingUpdate
    SE->>SE: syncQueueDao.enqueue(update)
    SE->>DB: Write Requeued Row
    Note over SE,DB: SyncProvider sees requeued > 0<br/>and schedules another pass
    SE->>SUP: Repush Restored Row
```

If both devices only have an older tombstone with no revision metadata, the
conservative rule keeps the row deleted. A restore can beat a tombstone only
with a newer `deletedAt` revision.

## 10. Guest And Owner Boundary

```mermaid
flowchart TD
    START([Auth State Changes]) --> OWNER{"userId != null?"}
    OWNER -- No --> GUEST["setSignedIn(false)<br/>state = localOnly"]
    GUEST --> NO_CLOUD["Guest Rows Never Uploaded"]

    OWNER -- Yes --> CLEAR["assignCloudOwner(userId)<br/>Clear Previous Owner Rows"]
    CLEAR --> SEED["seedIfNeeded()<br/>Seed Defaults For New Owner"]
    SEED --> SIGNED["setSignedIn(true)<br/>refreshPending()"]

    SNAPSHOT["Captured Guest Snapshot"] --> CHOICE{"Explicit Sync Now?"}
    CHOICE -- No --> KEEP["Keep Snapshot On Device<br/>No Cloud Write"]
    CHOICE -- Yes --> RESTORE["importJson() As Cloud User"]
    RESTORE --> QUEUE["Outbox Uploads Restored Rows"]

    CLOUD[("Supabase RLS<br/>user_id = auth.uid()")] --> ISOLATION["User A Cannot Read User B"]
```

## 11. Status Labels

| State | Label Shown | Meaning |
| --- | --- | --- |
| `localOnly` | `Local Only` | Guest mode; cloud is never contacted. |
| `offline` | `Offline • N changes will sync later` | Signed in, but no connectivity. |
| `syncing` | `↻ Syncing...` | A sync pass is running. |
| `synced` | `✓ Synced` | No pending outbox rows. |
| `synced` | `N Changes Waiting` | Pull succeeded but new local writes are queued. |
| `failed` | `⚠ Sync Failed` | A pass failed; rows remain queued for retry. |

## 12. Failure And Retry Rules

- A failed upload is recorded on the outbox row and the local record, then the
  next queued row is still attempted.
- The outbox is durable. A restart calls `SyncProvider.initialize()` and
  `refreshPending()`, so pending work survives an app kill.
- A write that lands during an in-flight pass sets
  `_syncRequestedWhileRunning`; another pass runs after the current one.
- Connectivity recovery, app resume, sign-in, manual **Sync Now**, the outbox
  listener, and Workmanager all reach the same `syncNow()` path.
- The 30-second provider timeout reports failure without dropping queued rows.
- The pull watermark comes from the maximum remote `updated_at`, not the device
  clock, so a skewed clock cannot skip another device's changes.
- An empty pull still runs `onLocalDataChanged()` because a new cloud account
  needs its defaults seeded locally.
- Guest currency choices stay local. Signed-in choices that fail to upload are
  stored with `pendingCurrencyOwner` and pushed only for the same account.

## 13. Source Anchors

- `lib/providers/sync_view_model.dart` — triggers, debounce, status, retry.
- `lib/sync/sync_service.dart` — `SyncEngine.run()`, `_push()`, `_pull()`, defaults.
- `lib/sync/sync_queue.dart` — field revisions and outbox enqueue for repositories.
- `lib/sync/conflict_resolver.dart` — field merge and delete policy.
- `lib/sync/sync_record.dart` — entity specs, wire mapping, sync metadata.
- `lib/data/remote/supabase_data_source.dart` — `fetchSince()`, `upsert()`,
  currency preference, RLS-scoped reads.
- `lib/providers/transactions_view_model.dart` — soft delete, restore, and
  in-flight undo ordering.
- `lib/data/repositories/currency_preference_service.dart` — owner-scoped offline
  currency retry.
