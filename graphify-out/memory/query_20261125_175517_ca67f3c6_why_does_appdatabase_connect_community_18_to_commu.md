---
type: "query"
date: "2026-11-25T17:55:17.681431+00:00"
question: "Why does AppDatabase connect Community 18 to Community 0, Community 1, Community 6, Community 13, Community 17, Community 19, Community 20, Community 24, Community 27, Community 29, Community 35, Community 37, Community 40, Community 44, Community 49, Community 53, Community 54, Community 55, Community 58, Community 59?"
contributor: "graphify"
outcome: "useful"
source_nodes: ["AppDatabase", "AccountsDao", "SyncQueueDao", "AppProvider", "SyncEngine", "BackupService"]
---

# Q: Why does AppDatabase connect Community 18 to Community 0, Community 1, Community 6, Community 13, Community 17, Community 19, Community 20, Community 24, Community 27, Community 29, Community 35, Community 37, Community 40, Community 44, Community 49, Community 53, Community 54, Community 55, Community 58, Community 59?

## Answer

Query expanded to (from graph vocab, 12 tokens): [app, database, dao, daos, repository, drift, sqlite, schema, sync, transaction, account, category].

AppDatabase is a bridge because it is the single concrete persistence type that feature modules, providers, sync, backup, and tests all reference directly. The graph gives it degree 30 at lib/data/local/database.dart:L39; it sits in Community 18, whose members are the nine Drift DAOs and their mixins (cohesion 0.16017), and @DriftDatabase at lib/data/local/database.dart:L14 configures 10 tables and 9 DAOs. That creates one dense local cluster (C18: AccountsDao daos.dart:L281, CategoriesDao L306, TransactionsDao L47, BudgetsDao L331, GoalsDao L360, RecurringDao L377, SettingsDao L398, SyncQueueDao L428, ExchangeRatesDao L480) plus spokes into 20 other communities.

Spokes by community: C0 generated schema/database.dart; C1 app_provider.dart; C19 recurring_repository.dart; C20 transaction_repository.dart; C24 sync_engine.dart; C29 sync_provider.dart; C35 settings_repository.dart; C44 backup_service.dart; C49 account_repository.dart; C53 budget_repository.dart; C54 category_repository.dart; C55 goal_repository.dart; C58 sync_metadata.dart; C59 exchange_rate_service.dart; and test communities C6/C13/C17/C27/C37/C40. A representative route to UI is AppDatabase <-references-- app_provider.dart --defines--> AppProvider <-references-- dashboard_screen.dart (3 hops).

Bypasses: exact literal 'expense_manager' appears only in lib/data/local/database.dart:L48; 'pragma cipher' also appears in test/integration_helpers.dart:L44 and L78, but that file already references AppDatabase at L109, so it is not an unlinked reimplementation; 'PRAGMA foreign_keys = ON' appears only at lib/data/local/database.dart:L84. Community 18 is a placeholder label, but its membership is the DAO layer, so the label does not misleadingly name a different node.

## Outcome

- Signal: useful

## Source Nodes

- AppDatabase
- AccountsDao
- SyncQueueDao
- AppProvider
- SyncEngine
- BackupService