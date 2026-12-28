# Storage Backend

Caravella stores its data in a SQLite database behind one interface. Until 2.4 a JSON file backend (`FileBasedExpenseGroupRepository`, the `USE_JSON_BACKEND` define) was kept as an escape hatch; 2.5 removed it (#678). What remains of it is `LegacyJsonGroupReader`, which reads the old file once for the migration. This page replaces the old `SQLITE_BACKEND.md`.

For where this fits in the wider codebase, see [caravella_core reference § Storage architecture](PACKAGE_CARAVELLA_CORE.md#storage-architecture).

## The interface

`IExpenseGroupRepository` (`packages/caravella_core/lib/data/expense_group_repository.dart`) — 18 methods, all returning `StorageResult<T>` (`unwrap()`/`unwrapOr(fallback)`/`map()`). **Never depend on a concrete repository directly** — always go through `ExpenseGroupStorageV2` or this interface, so tests can hand the app a database of their own.

`ExpenseGroupValidator` (same file): `validate(group)` (empty title/currency, `startDate ≤ endDate`, duplicate participant/category IDs, zero or missing expense amounts, dangling `paidBy`/category references; a negative amount is money in, #877, `ExpenseDetails.isIncome`, stored as is in `expenses.amount`) and `validateDataIntegrity(groups)` (duplicate group IDs, more than one pinned-and-non-archived group).

## Backend 1: SQLite (default) — `SqliteExpenseGroupRepository`

`packages/caravella_core/lib/data/sqlite_expense_group_repository.dart`. Uses `sqflite`, database file `expense_groups.db`, `_databaseVersion = 22`. Schema creation lives in `sqlite_schema.dart` (`createSqliteSchema`), table name constants in `sqlite_tables.dart`. No in-memory caching — every call reconstructs full `ExpenseGroup` objects via `SqliteGroupMapper` (`loadAllGroups`/`loadGroupById`/`mapToGroup`): four queries per group (people, categories, expenses, and all the group's attachments in one join; before 2.5 the attachments were one query per expense, 446 ms for 10 groups of 500 expenses against 15 ms now). `getActiveGroups`, `getArchivedGroups` and `getPinnedGroup` filter in SQL (`loadAllGroups(where:)`), so the other groups aren't read; `getGroupCount` (`ExpenseGroupStorageV2.hasGroups`) counts without reading, which is how Home knows archived groups exist without loading them.

**Schema** (from `createSqliteSchema`):

```sql
groups(id TEXT PK, title, currency, start_date INTEGER, end_date INTEGER, timestamp INTEGER NOT NULL,
       pinned INTEGER DEFAULT 0, archived INTEGER DEFAULT 0, file TEXT, color INTEGER,
       notification_enabled INTEGER DEFAULT 0, group_type TEXT, auto_location_enabled INTEGER DEFAULT 0,
       device_id TEXT DEFAULT '', updated_at INTEGER DEFAULT 0, deleted INTEGER DEFAULT 0,
       sync_version INTEGER DEFAULT 0, sync_enabled INTEGER DEFAULT 0)

participants(id TEXT PK, group_id TEXT NOT NULL, name TEXT NOT NULL,
             FK group_id -> groups ON DELETE CASCADE)

categories(id TEXT PK, group_id TEXT NOT NULL, name TEXT NOT NULL,
           FK group_id -> groups ON DELETE CASCADE)

expenses(id TEXT PK, group_id TEXT NOT NULL, name TEXT NOT NULL, amount REAL, date INTEGER NOT NULL,
         category_id TEXT NOT NULL, paid_by_id TEXT NOT NULL,
         location_latitude REAL, location_longitude REAL, location_name TEXT, location_details TEXT, note TEXT,
         created_by_device_id TEXT, created_by_device_name TEXT, created_by_user_name TEXT,
         updated_by_device_id TEXT, updated_by_device_name TEXT, updated_by_user_name TEXT,
         FK group_id -> groups CASCADE, FK category_id -> categories, FK paid_by_id -> participants)

attachments(id INTEGER PK AUTOINCREMENT, expense_id TEXT NOT NULL, file_path TEXT NOT NULL,
            FK expense_id -> expenses CASCADE)

-- Sync metadata (schema v3)
device_meta(device_id TEXT PK, device_name TEXT, last_seen INTEGER, vector_clock TEXT)
sync_log(id INTEGER PK AUTOINCREMENT, peer_id TEXT NOT NULL, channel TEXT NOT NULL,
         synced_at INTEGER NOT NULL, delta_sent INTEGER DEFAULT 0, delta_recv INTEGER DEFAULT 0)

-- Paired devices (schema v4) — QR-paired devices trusted for automatic LAN sync
paired_devices(device_id TEXT PK, device_name TEXT NOT NULL, platform TEXT, paired_at INTEGER NOT NULL,
               public_key TEXT)

-- Per-group pairing grants (schema v5) — which paired device may sync which group
paired_device_groups(device_id TEXT NOT NULL, group_id TEXT NOT NULL, granted_at INTEGER NOT NULL,
                      PRIMARY KEY (device_id, group_id))
```

**Schema v6** adds the six `created_by_*`/`updated_by_*` columns on `expenses` above — a snapshot (device id, device name, personal "name" setting) of who created the expense and who last modified it, taken at save time by `ExpenseGroupStorageV2.addExpenseToGroup`/`updateExpenseToGroup` (see `ExpenseAuthor`, `packages/caravella_core/lib/model/expense_author.dart`). Nullable and never backfilled — pre-v6 rows simply have no attribution history. `createdBy` is immutable once set (editing an expense preserves it and only re-stamps `updatedBy`).

**Schema v7** adds `expenses.location_details`: the whole `ExpenseLocation` as JSON (`toJson`: address, street, locality, postal code, country, …). The three `location_*` columns held only coordinates and name, so a place from the automatic location — a locality but no name — read back as bare coordinates. `SqliteGroupMapper` reads the JSON when present and falls back to the three columns (still written, for older readers and for rows saved before v7, which keep what they had). Those older rows get their place named when the expense is opened (see [Location & Maps](LOCATION_AND_MAPS.md)): `fillExpenseLocation` (`IExpenseGroupRepository`) rewrites that expense's `location_*` columns only — no `updatedBy`, and `groups.updated_at` stays, so last-writer-wins sync doesn't take the fix for a newer version of the group.

**Schema v8** adds `groups.payments`: the payments ticked as paid in Settle up (`ExpenseGroup.payments`) as a JSON list of `SettlePayment.toJson`, null when there are none (`SqliteGroupMapper.paymentsToColumn`/`paymentsFromColumn`; an unreadable value reads as none). A group has a handful at most and always loads and saves them with itself, so they don't get a table. `ConflictResolver._saveGroupInTransaction` writes the column too.

**Schema v9** adds `groups.budget_amount` (REAL) and `groups.budget_period` (TEXT: `total`, `monthly`, `weekly`, `daily`), the group budget (`ExpenseGroup.budget`, `GroupBudget`); both null for no budget (`SqliteGroupMapper.budgetToColumns`/`budgetFromColumns`; an unknown period or an amount that isn't positive reads as none). `ConflictResolver._saveGroupInTransaction` writes them too.

**Schema v10** adds `groups.second_currency` (TEXT, JSON `{code, symbol, rate}`: `SecondCurrency`, the currency a group also takes expenses in) and `expenses.original` (TEXT, JSON `{amount, code, symbol, rate}`: `OriginalAmount`, what the receipt said for an expense typed in it); both null for none (`SqliteGroupMapper.toJsonColumn`/`jsonColumn`, an unreadable value reads as none). `expenses.amount` stays the group-currency amount, so totals, balances, statistics and budgets don't look at `original`.

**Schema v11** adds `expenses.updated_at` (INTEGER, UTC ms: when *that expense* last changed, backfilled from its group's `updated_at`) and the table `expense_tombstones (expense_id PK, group_id, deleted_at)`, one row per deleted expense (index `idx_expense_tombstones_group`). Both are written by `SqliteGroupWriter` and are what sync needs to merge two phones' changes expense by expense instead of replacing the whole group (#728). The migration also cleans `attachments`: saves used to delete a group's expenses and insert them again counting on a cascade that never ran (foreign keys are not enforced: no `PRAGMA foreign_keys`), so every save added another copy of each attachment row; it keeps the first of each and drops the rows of expenses that are gone.

**Schema v12** adds `groups.meta_updated_at` (INTEGER, UTC ms, backfilled from `updated_at`): when the group's own fields (name, dates, currency, people, categories, budget, payments…) last changed, as opposed to its expenses. `SqliteGroupWriter` moves it only when one of them changes (`timestamp` and the sync columns don't count); `updateGroupMetadata` always moves it. Sync takes the group's fields from the side with the later one, so a new name on one phone and a new expense on the other are both kept (see [Sync architecture](SYNC_ARCHITECTURE.md#conflict-resolution)).

**Schema v13, foreign keys on.** The schema always declared `REFERENCES … ON DELETE CASCADE`, but SQLite ignores foreign keys unless each connection runs `PRAGMA foreign_keys = ON`, and the app never did: nothing was enforced, nothing cascaded (which is how attachments were duplicated, see v11). The repository now sets the pragma in `openDatabase`'s `onConfigure`. So a row needs its parent (an expense its group, category and payer; an attachment its expense), deleting an expense deletes its attachments, and deleting a group row deletes its people, categories and expenses. `SqliteGroupWriter` writes people and categories before expenses and removes the unused ones after, and keeps a person or category an expense names even when the group's lists lack it, rather than failing the save. The v13 upgrade removes rows that belong to no group: until 2.4.2 deleting a group removed its row and left its expenses, people and categories behind. The native reader (`AppFunctionStorageReader`, its own connection) doesn't enable them.

**Schema v14, `revoked_group_grants`.** The groups this device took off a paired device (`device_id`, `group_id`, `revoked_at`), so the device is told in each delta and what it still sends of the group is skipped quietly; see [Sync Architecture](SYNC_ARCHITECTURE.md#taking-a-group-off-forgetting-a-device). The upgrade only creates the table.

**Schema v15, `sync_history`.** The sync history shown in Settings, one row per exchange (failed ones too), so it survives a restart; see [Sync Architecture](SYNC_ARCHITECTURE.md#storage-sqlite-schema). The upgrade only creates the table.

**Schema v16, `group_offers`.** Groups a paired device offered to share (device, group, title, who, people and expenses, when), waiting on the Groups page for an answer; see [Sync Architecture](SYNC_ARCHITECTURE.md#sharing-another-group-with-a-paired-device). The upgrade only creates the table.

**Schema v20, `peer_sync_state`.** What each paired device acknowledged reading (2.6 rc): the cursor deltas to it start from, how far this phone read its, and the newest format it reads. Created empty, so after the upgrade the first delta to each device is a full one (see [Sync Architecture](SYNC_ARCHITECTURE.md), "Acknowledgements").
**Schema v24, `groups.recurring`.** The expenses that repeat (2.8, #602): a JSON list of `RecurringExpense.toJson` (`id`, `firstId`, `every`: `week`/`month`/`year`, `start`, `until`, `through`, `template`, `changedAt`), those that ended included; NULL for none. The expenses they add are ordinary rows of `expenses`, with no column of their own: their id is a v5 UUID of the rule's id and the day, so the rule knows them (`RecurringExpense.expenseIds`) and two phones add the same row. `addDueExpenses` adds what is due in one transaction (archived groups get none; archiving stops the rules, and so does taking a group out of the archive when an older app put it there, so nothing missed arrives at once), skips the ids in `expense_tombstones`, moves `through`, and stamps each expense with its own day (or the rule's last change, if later) instead of now, so a phone that adds it late never wins over an edit or a deletion made elsewhere. The column doesn't count for `meta_updated_at`, and `updateGroupMetadata` leaves it alone: rules are merged one by one.

**Schema v23, `groups.default_split`.** How the group's new expenses start split (2.8, #878): JSON as `expenses.split`, shares or percent only, but a part of 0 is kept (someone left out on purpose) and someone without a part joined later (one share, no percent); NULL for equally. See `GroupSplit`. One of the group's own fields, so changing it moves `meta_updated_at`.

**Schema v22, `expenses.split` and `expenses.payers`.** Unequal parts (2.8, #878) as JSON, `{"mode": "shares"|"percent"|"amounts", "parts": {participant id: hundredths}}`, NULL for equal shares (then `shared_with` says among whom); several payers (#879) as `{participant id: hundredths}`, NULL when `paid_by_id` paid it all. With payers, `paid_by_id` is who paid the most. Amounts are in the currency the expense was typed in.

**Schema v21, `groups.payouts`.** How each person gets paid (2.7, #876): JSON, participant id → list of `{kind, value}` (`paypal`, `revolut`, `satispay`, `iban`; see `Payout`), only for the group's current people; NULL when nobody has any (`SqliteGroupMapper.payoutsToColumn`/`payoutsFromColumn`, an unreadable value counts as none). One of the group's own fields, so changing it moves `meta_updated_at`. The upgrade adds the column unless an earlier step rebuilt the table with the current schema.

**Schema v19, `groups.currency_code`.** The group currency's ISO code ("AUD") next to its symbol (`currency`, "$", which several currencies share), since 2.6; NULL for groups made before, whose code `GroupFormController` still guesses from the symbol. A new group, an import (#818) and a currency chosen in the group's settings store it; editing an older group without choosing a currency doesn't store a guess. The upgrade adds the column unless an earlier step rebuilt the table with the current schema.

**Schema v18, `expenses.shared_with`.** Who an expense is split among (#733): a JSON list of participant ids, NULL for everyone (every expense before 2.6). The upgrade adds the column, unless an earlier step of the same upgrade already rebuilt the table with the current schema. `ExpenseDetails.splitAmong` reads it against the group's people (ids no longer in the group are left out; none left means everyone).

**Schema v17, `file_refs`.** The files of the groups as sync knows them (#813): the SHA-256, size and name of each file on this phone (one row per `local_path`, with its modification time, so a file is hashed once), and of the files another phone has and this one doesn't yet (no `local_path`, one row per hash, with the owner's id and name). A group refers to the latter with a placeholder path `caravella-file:<sha256>/<name>`; see [Sync Architecture](SYNC_ARCHITECTURE.md) and `FileRefs`. The upgrade only creates the table.

**Upgrade tests.** `test/sqlite_v2…v6_upgrade_test.dart` build the old tables by hand; `test/sqlite_v13_upgrade_test.dart` opens a real 2.5.2 database (`test/fixtures/sqlite_v13_2_5_2.db`, made on the 2.5.2 app from the demo backup: an archived and a deleted group, a ticked payment, a budget, a second currency, an attachment) and checks that the upgrade keeps every group, expense, total, payment and balance as 2.5.2 showed them. When a release raises the schema, add a fixture from the previous release the same way.

Indexes: `idx_groups_timestamp(timestamp DESC)`, `idx_groups_pinned(pinned, archived)`, `idx_participants_group`, `idx_categories_group`, `idx_expenses_group`, `idx_expenses_date(date DESC)`, `idx_groups_updated_at`, `idx_groups_deleted`.

The v2 upgrade previously created three aggregation views (`v_group_totals`, `v_category_totals`, `v_participant_totals`), but no Dart code ever queried them — the stat methods (`getTotalExpenses`, `getTodaySpending`, `getTotalExpenseCount`, `getRecentExpenses`) use raw SQL directly instead. They were removed from `_createDatabase`/`_upgradeDatabase` as dead schema; installs that already ran the v2 migration keep the (harmless, unused) views until they reinstall — `_databaseVersion` was not bumped since removing an unused view isn't a schema change existing installs need to react to.

`SyncDao` (`packages/caravella_core/lib/sync/sync_dao.dart`) owns all reads/writes against the sync tables and columns above, including the `paired_devices` CRUD (`addPairedDevice`/`isPaired`/`getPairedDevices`/`removePairedDevice`) used to gate automatic LAN sync to devices that completed the QR pairing handshake (`LanSyncChannel`'s `isPeerAuthorized`/`onPairingRequest` callbacks, wired from `SyncOrchestrator`).

`saveGroup` runs inside a `db.transaction` and writes **only the rows that changed**, through `SqliteGroupWriter.write` (`sqlite_group_writer.dart`): it updates the group row in place (insert when new), then compares the group's participants, categories, expenses and attachments with what the database holds — new rows are inserted, changed ones updated, missing ones deleted, the rest left alone. An inserted or changed expense gets `updated_at = ` the save's time; an untouched one keeps its own. A deleted expense leaves a row in `expense_tombstones` (removed again if the expense comes back) and its attachment rows are deleted by hand. Adding one expense to a group of 1,000 went from about 64 ms to about 4 ms (desktop SQLite, FFI). `ConflictResolver._saveGroupInTransaction` uses the same writer for a group received by sync, with `recordDeletions: false`: an expense the remote copy doesn't have is removed without a tombstone, since it isn't this device's deletion. `updateGroupMetadata` diffs participant/category IDs and leaves expenses untouched.

Other writers of `expenses`: `fillExpenseLocation` (place columns only, no time moved, see v7) and, natively, `AppFunctionStorageReader.saveExpenseSqlite` (an agent's expense: sets the expense's and the group's `updated_at`).

`deleteGroup` leaves a **tombstone** instead of removing the row: `deleted = 1`, a new `updated_at` (`SyncClock`), `pinned = 0`, and the group's expenses, their attachment rows and expense tombstones, participants and categories deleted, in one transaction. Every read skips deleted groups (`SqliteGroupMapper`, `WHERE deleted = 0`). The tombstone is what tells the other devices the group is gone: it goes out in `deleted_groups` (Wi-Fi/Bluetooth deltas, Google Drive snapshots) and beats their older copy by Last Writer Wins, which is what stops the group coming back from them. Before 2.4.2 the row was removed, so a deletion never reached the other devices.

`archiveGroup`/`unarchiveGroup` set `archived` (archiving also unpins) and, when the state changes, move `updated_at` and `meta_updated_at`, so the archive syncs like an edit of the group (since 2.6, #814); pinning touches neither: the pin is each device's own (see [Sync Architecture](SYNC_ARCHITECTURE.md#conflict-resolution)).

## The factory

`ExpenseGroupRepositoryFactory` (`expense_group_repository_factory.dart`) is a **singleton**: `getRepository()` creates the `SqliteExpenseGroupRepository` on first use and returns it from then on. `lib/main/app_initialization.dart`'s `initStorage()` calls it first, then runs the migration below. Tests point it at a database in a temporary file with `useForTesting(repository)` (`test/helpers/test_database.dart`'s `useTestDatabase()` does this), and `reset()` clears it.

## `ExpenseGroupStorageV2` — the facade to actually use

`data/expense_group_storage_v2.dart` is a static-method facade over whatever repository the factory returns, unwrapping `StorageResult`s to plain values/nulls. Adds higher-level ops not on the raw interface:

- `addExpenseToGroup` / `updateExpenseToGroup` / `removeExpenseFromGroup`
- `isParticipantAssigned` / `isCategoryAssigned` — checks if an id is referenced by any expense
- `removeParticipantIfUnused` / `removeCategoryIfUnused`
- `updateParticipantReferencesFromDiff` / `updateCategoryReferencesFromDiff` — rewrite the participant/category copies inside the group's expenses after a **rename**. In SQLite an expense row keeps only `paid_by_id`/`category_id` and is read back with the group's current participant/category, so the rename itself (`updateGroupMetadata`) is what the reader sees; these still keep the in-memory `ExpenseDetails` copies consistent

## Migration: JSON → SQLite

`StorageMigrationService` (`storage_migration_service.dart`), triggered from `initStorage()` at every launch until it has run once:

1. Skip if `isMigrationCompleted()` (SharedPreferences key `storage_migration_completed`, version-gated by `storage_migration_version` against `_currentMigrationVersion = 1`).
2. Read the old file with `LegacyJsonGroupReader.readGroups()` (`legacy_json_group_reader.dart`: `${ApplicationDocumentsDirectory}/expense_group_storage.json`, a JSON list of `ExpenseGroup.toJson`, checked with `validateDataIntegrity`). No file or no groups: mark the migration complete and stop. `hasJsonData()` still answers whether the file has data.
3. A read failure returns a `MigrationError` without marking complete, so the next launch tries again.
4. `sqliteRepository.saveGroup(group)` per group, tracking success/error counts.
5. If any failures occurred, return a `MigrationError` **without** marking complete.
6. `_validateMigration()` — reloads from SQLite, compares group counts and ID sets against the originals.
7. `_markMigrationCompleted()` — sets both SharedPreferences keys.
8. `_backupJsonFile()` — best-effort copy to `expense_group_storage.json.backup.<ISO8601-no-colons>`; failure here does not fail the migration.

`resetMigrationStatus()` exists for tests, to force re-migration.

## Supporting infrastructure

- **`storage_transaction.dart`** — removed 2026-07-14. It provided a `StorageTransaction`/`TransactionExecutor`/`executeTransaction` extension for queued, in-memory-validated batch operations, committed via one `saveAllGroups` call for the file backend — but for any other repository (i.e. SQLite) it fell back to a non-atomic per-group `saveGroup` loop with no rollback on partial failure, and that path had zero test coverage and zero production callers. Removed rather than fixed since nothing in `lib/` used it. If batched atomic writes are needed again, implement them against `SqliteExpenseGroupRepository`'s own `db.transaction` (see `saveGroup`/`updateGroupMetadata`) instead of resurrecting the generic extension.
- **`storage_performance.dart`** — `StoragePerformanceMonitor` (opt-in via `.enable()`, 1000-entry ring buffer) and the `PerformanceMonitoring` mixin (`measureOperation`/`measureSyncOperation`) the SQLite repository uses.
- **`test/storage_benchmark.dart`** — `BenchmarkConfig`/`BenchmarkResult` (p50/p95/p99/stddev) for load-testing repositories; lives under `packages/caravella_core/test/` (not `lib/`) since it's dev/test-only tooling, not part of the package's public API or production build.
- **`storage_errors.dart`** — the `StorageError` hierarchy: `FileOperationError`, `SerializationError`, `ValidationError` (with a `fieldErrors` map), `EntityNotFoundError`, `DataIntegrityError`, `ConcurrentModificationError`, `MigrationError`, `NotFoundError`.

## Testing

```bash
flutter test test/sqlite_repository_test.dart
flutter test test/storage_migration_test.dart
```

Tests that go through `ExpenseGroupStorageV2` call `useTestDatabase()` (`test/helpers/test_database.dart`): a new SQLite database in a temporary file (`sqflite_common_ffi`). Call it in `setUp` for a clean database per test. Participant, category and expense ids are primary keys across the whole database, so two groups in one test need their own ids, as in the app.

## See also

- [caravella_core reference](PACKAGE_CARAVELLA_CORE.md)
- [App: Settings § Backup & restore](APP_SETTINGS.md#backup--restore) — how the JSON export/import in Settings relates to (but is distinct from) this migration
