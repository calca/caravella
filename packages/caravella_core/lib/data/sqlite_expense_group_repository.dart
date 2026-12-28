import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../model/expense_group.dart';
import '../model/expense_details.dart';
import '../model/expense_location.dart';
import '../model/expense_participant.dart';
import '../model/expense_category.dart';
import '../model/recurring_expense.dart';
import '../services/logging/logger_service.dart';
import 'expense_group_repository.dart';
import 'storage_errors.dart';
import 'storage_performance.dart';
import 'sqlite_group_mapper.dart';
import 'sqlite_group_writer.dart';
import 'sqlite_schema.dart';
import 'sqlite_tables.dart';
import '../sync/utils/sync_clock.dart';

/// SQLite-based implementation of ExpenseGroupRepository
/// Provides better performance and scalability compared to JSON file storage
///
/// Schema creation lives in [createSqliteSchema] (`sqlite_schema.dart`) and
/// row<->model conversion in [SqliteGroupMapper] (`sqlite_group_mapper.dart`);
/// this class only owns the database lifecycle and the `IExpenseGroupRepository`
/// method implementations, each wrapped by [_guarded] to avoid repeating the
/// same try/catch/measureOperation boilerplate.
class SqliteExpenseGroupRepository
    with PerformanceMonitoring
    implements IExpenseGroupRepository {
  static const String _databaseName = 'expense_groups.db';
  static const int _databaseVersion = 24;

  // Table names — accessible for SyncDao and other sync infrastructure
  static const String tableGroups = kTableGroups;
  static const String tableParticipants = kTableParticipants;
  static const String tableCategories = kTableCategories;
  static const String tableExpenses = kTableExpenses;
  static const String tableAttachments = kTableAttachments;
  static const String tableDeviceMeta = kTableDeviceMeta;
  static const String tableSyncLog = kTableSyncLog;
  static const String tablePairedDevices = kTablePairedDevices;
  static const String tablePairedDeviceGroups = kTablePairedDeviceGroups;

  final SqliteGroupMapper _mapper = const SqliteGroupMapper();

  Database? _database;

  /// Optional custom database path for testing
  final String? _customDatabasePath;

  /// Creates a SQLite repository.
  ///
  /// If [databasePath] is provided, it will be used instead of the default path.
  /// This is useful for testing with in-memory databases or custom paths.
  SqliteExpenseGroupRepository({String? databasePath})
    : _customDatabasePath = databasePath;

  /// Get or initialize the database
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize the database
  Future<Database> _initDatabase() async {
    try {
      final String path;
      if (_customDatabasePath != null) {
        path = _customDatabasePath;
      } else {
        final databasesPath = await getDatabasesPath();
        path = join(databasesPath, _databaseName);
      }

      return await openDatabase(
        path,
        version: _databaseVersion,
        // SQLite ignores foreign keys unless each connection asks for them:
        // without this the schema's REFERENCES and ON DELETE CASCADE did
        // nothing, and deleted groups and expenses left their rows behind.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => createSqliteSchema(db),
        onUpgrade: _upgradeDatabase,
      );
    } catch (e) {
      throw FileOperationError(
        'Failed to initialize database',
        details: e.toString(),
        cause: e is Exception ? e : Exception(e.toString()),
      );
    }
  }

  /// Handle database upgrades
  ///
  /// Every database that existed before this sync feature landed is at
  /// on-disk version 2 (bumped previously for aggregation views that were
  /// later dropped without a version change) and has none of the sync
  /// columns/tables below — there was never a real "v2 with sync columns"
  /// database in the wild. So all sync additions are gated on `oldVersion < 3`
  /// as a single step; gating part of them on `oldVersion < 2` (as a separate
  /// step) skipped them entirely for real users, since their on-disk version
  /// is already 2, leaving `deleted`/`device_id`/`updated_at`/`sync_version`
  /// missing and breaking every read (`WHERE deleted = ?`) and write
  /// (`INSERT` with those columns) against the groups table.
  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 3) {
      LoggerService.info(
        'Migrating database from v$oldVersion to v3',
        name: 'storage.sqlite',
      );

      // Add sync columns to groups table
      await db.execute(
        "ALTER TABLE $kTableGroups ADD COLUMN device_id TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN deleted INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN sync_version INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN sync_enabled INTEGER NOT NULL DEFAULT 0',
      );

      // Create new sync tables
      await db.execute('''
        CREATE TABLE $kTableDeviceMeta (
          device_id TEXT PRIMARY KEY,
          device_name TEXT,
          last_seen INTEGER,
          vector_clock TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE $kTableSyncLog (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          peer_id TEXT NOT NULL,
          channel TEXT NOT NULL,
          synced_at INTEGER NOT NULL,
          delta_sent INTEGER NOT NULL DEFAULT 0,
          delta_recv INTEGER NOT NULL DEFAULT 0
        )
      ''');

      // Create indexes for sync columns
      await db.execute(
        'CREATE INDEX idx_groups_updated_at ON $kTableGroups(updated_at)',
      );
      await db.execute(
        'CREATE INDEX idx_groups_deleted ON $kTableGroups(deleted)',
      );

      // Backfill: set updated_at = timestamp for all existing groups
      await db.execute(
        'UPDATE $kTableGroups SET updated_at = timestamp WHERE updated_at = 0',
      );

      LoggerService.info(
        'Database migration to v3 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 4) {
      LoggerService.info(
        'Migrating database from v$oldVersion to v4',
        name: 'storage.sqlite',
      );

      await db.execute('''
        CREATE TABLE $kTablePairedDevices (
          device_id TEXT PRIMARY KEY,
          device_name TEXT NOT NULL,
          platform TEXT,
          paired_at INTEGER NOT NULL
        )
      ''');

      LoggerService.info(
        'Database migration to v4 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 5) {
      LoggerService.info(
        'Migrating database from v$oldVersion to v5',
        name: 'storage.sqlite',
      );

      // Peer's X25519 public key (base64), captured during pairing —
      // enables end-to-end encrypted sync. Existing pairings (created before
      // this column existed) have no key and must be re-paired to sync
      // again — encryption cannot be bolted onto a trust relationship
      // established without it.
      await db.execute(
        'ALTER TABLE $kTablePairedDevices ADD COLUMN public_key TEXT',
      );

      await db.execute('''
        CREATE TABLE $kTablePairedDeviceGroups (
          device_id TEXT NOT NULL,
          group_id TEXT NOT NULL,
          granted_at INTEGER NOT NULL,
          PRIMARY KEY (device_id, group_id)
        )
      ''');

      LoggerService.info(
        'Database migration to v5 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 6) {
      LoggerService.info(
        'Migrating database from v$oldVersion to v6',
        name: 'storage.sqlite',
      );

      // Per-expense authorship snapshots: which device/user created the
      // expense, and which last modified it. Nullable — existing rows have
      // no history to backfill.
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN created_by_device_id TEXT',
      );
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN created_by_device_name TEXT',
      );
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN created_by_user_name TEXT',
      );
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN updated_by_device_id TEXT',
      );
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN updated_by_device_name TEXT',
      );
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN updated_by_user_name TEXT',
      );

      LoggerService.info(
        'Database migration to v6 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 7) {
      // The whole place as JSON (locality, address, street, …): only
      // latitude, longitude and name had columns, so a place found by the
      // automatic location — which has a locality but no name — came back
      // as bare coordinates. Existing rows keep what they had.
      await db.execute(
        'ALTER TABLE $kTableExpenses ADD COLUMN location_details TEXT',
      );
      LoggerService.info(
        'Database migration to v7 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 8) {
      // Payments ticked as paid in Settle up, as a JSON list
      // (`SettlePayment.toJson`): few per group, always read and written
      // with it.
      await db.execute('ALTER TABLE $kTableGroups ADD COLUMN payments TEXT');
      LoggerService.info(
        'Database migration to v8 complete',
        name: 'storage.sqlite',
      );
    }

    if (oldVersion < 9) {
      // The group budget (`GroupBudget`): amount and period, both null
      // for no budget.
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN budget_amount REAL',
      );
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN budget_period TEXT',
      );
      LoggerService.info(
        'Database migration to v9 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 10) {
      // A second currency per group (`SecondCurrency`) and, per expense,
      // the receipt's amount in it (`OriginalAmount`): JSON, null for none.
      await db.execute(
        'ALTER TABLE $kTableGroups ADD COLUMN second_currency TEXT',
      );
      await db.execute('ALTER TABLE $kTableExpenses ADD COLUMN original TEXT');
      LoggerService.info(
        'Database migration to v10 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 11) {
      // Each expense's own last-change time and a record of deleted ones
      // (SqliteGroupWriter), so sync can merge expense by expense. Existing
      // expenses start from their group's time.
      await db.execute(
        'ALTER TABLE $kTableExpenses '
        'ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'UPDATE $kTableExpenses SET updated_at = COALESCE('
        '(SELECT g.updated_at FROM $kTableGroups g '
        'WHERE g.id = $kTableExpenses.group_id), 0)',
      );
      await createExpenseTombstonesTable(db);
      // Saves used to delete a group's expenses and insert them again
      // counting on a cascade that never ran (foreign keys are off), so
      // every save added another copy of each attachment row. Keep the
      // first of each, and drop the ones of expenses that are gone.
      await db.execute(
        'DELETE FROM $kTableAttachments WHERE id NOT IN ('
        'SELECT MIN(id) FROM $kTableAttachments '
        'GROUP BY expense_id, file_path) '
        'OR expense_id NOT IN (SELECT id FROM $kTableExpenses)',
      );
      LoggerService.info(
        'Database migration to v11 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 12) {
      // When the group's own fields (name, dates, people, budget…) last
      // changed, apart from its expenses: sync takes them from the newer
      // side without losing the other side's expenses. Starts from the
      // group's time.
      await db.execute(
        'ALTER TABLE $kTableGroups '
        'ADD COLUMN meta_updated_at INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('UPDATE $kTableGroups SET meta_updated_at = updated_at');
      LoggerService.info(
        'Database migration to v12 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 13) {
      // Foreign keys are enforced from now on (onConfigure). Until 2.4.2
      // deleting a group removed its row and counted on a cascade that
      // never ran, so its expenses, people and categories stayed behind,
      // unreachable: remove what belongs to no group.
      const noGroup = 'group_id NOT IN (SELECT id FROM $kTableGroups)';
      await db.execute(
        'DELETE FROM $kTableAttachments WHERE expense_id NOT IN '
        '(SELECT id FROM $kTableExpenses WHERE NOT ($noGroup))',
      );
      for (final table in [
        kTableExpenses,
        kTableExpenseTombstones,
        kTableParticipants,
        kTableCategories,
      ]) {
        await db.execute('DELETE FROM $table WHERE $noGroup');
      }
      LoggerService.info(
        'Database migration to v13 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 14) {
      await createRevokedGroupGrantsTable(db);
      LoggerService.info(
        'Database migration to v14 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 15) {
      await createSyncHistoryTable(db);
      LoggerService.info(
        'Database migration to v15 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 16) {
      await createGroupOffersTable(db);
      LoggerService.info(
        'Database migration to v16 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 17) {
      await createFileRefsTable(db);
      LoggerService.info(
        'Database migration to v17 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 18) {
      // Who an expense is split among (#733), a JSON list of ids; null for
      // everyone. An older database whose expenses table an earlier step
      // rebuilt with the current schema has it already.
      final columns = await db.rawQuery('PRAGMA table_info($kTableExpenses)');
      if (!columns.any((c) => c['name'] == 'shared_with')) {
        await db.execute(
          'ALTER TABLE $kTableExpenses ADD COLUMN shared_with TEXT',
        );
      }
      LoggerService.info(
        'Database migration to v18 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 19) {
      // The group currency's ISO code, next to its symbol (2.6); null for
      // groups made before. As for v18, an earlier step may have rebuilt
      // the table with the current schema already.
      final columns = await db.rawQuery('PRAGMA table_info($kTableGroups)');
      if (!columns.any((c) => c['name'] == 'currency_code')) {
        await db.execute(
          'ALTER TABLE $kTableGroups ADD COLUMN currency_code TEXT',
        );
      }
      LoggerService.info(
        'Database migration to v19 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 20) {
      // What each peer acknowledged (2.6 rc): empty, so the first delta to
      // every paired device after the upgrade is a full one — it brings the
      // file refs an older app never sent and anything it refused.
      await createPeerSyncStateTable(db);
      LoggerService.info(
        'Database migration to v20 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 21) {
      // How each person gets paid (2.7, #876), as JSON; null for none. As
      // for v18, an earlier step may have rebuilt the table already.
      final columns = await db.rawQuery('PRAGMA table_info($kTableGroups)');
      if (!columns.any((c) => c['name'] == 'payouts')) {
        await db.execute('ALTER TABLE $kTableGroups ADD COLUMN payouts TEXT');
      }
      LoggerService.info(
        'Database migration to v21 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 22) {
      // Unequal parts and several payers (2.8, #878, #879), as JSON; null
      // for equal shares and one payer. As for v18, they may be there.
      final columns = await db.rawQuery('PRAGMA table_info($kTableExpenses)');
      for (final name in const ['split', 'payers']) {
        if (columns.any((c) => c['name'] == name)) continue;
        await db.execute('ALTER TABLE $kTableExpenses ADD COLUMN $name TEXT');
      }
      LoggerService.info(
        'Database migration to v22 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 23) {
      // How a group's new expenses start split (2.8, #878), as JSON; null
      // for equally. As for v18, it may be there.
      final columns = await db.rawQuery('PRAGMA table_info($kTableGroups)');
      if (!columns.any((c) => c['name'] == 'default_split')) {
        await db.execute(
          'ALTER TABLE $kTableGroups ADD COLUMN default_split TEXT',
        );
      }
      LoggerService.info(
        'Database migration to v23 complete',
        name: 'storage.sqlite',
      );
    }
    if (oldVersion < 24) {
      // The expenses that repeat (2.8, #602), as a JSON list; null for
      // none. As for v18, it may be there.
      final columns = await db.rawQuery('PRAGMA table_info($kTableGroups)');
      if (!columns.any((c) => c['name'] == 'recurring')) {
        await db.execute('ALTER TABLE $kTableGroups ADD COLUMN recurring TEXT');
      }
      LoggerService.info(
        'Database migration to v24 complete',
        name: 'storage.sqlite',
      );
    }
  }

  /// Runs [op], measuring its performance (via [measureOperation]) and
  /// converting any thrown [StorageError] — or other exception, wrapped as a
  /// [FileOperationError] with [failureMessage] — into a [StorageResult],
  /// instead of repeating the same try/catch in every method below.
  Future<StorageResult<T>> _guarded<T>(
    String operationName,
    String failureMessage,
    Future<T> Function() op,
  ) {
    return measureOperation<StorageResult<T>>(operationName, () async {
      try {
        return StorageResult.success(await op());
      } catch (e) {
        if (e is StorageError) return StorageResult.failure(e);
        return StorageResult.failure(
          FileOperationError(
            failureMessage,
            details: e.toString(),
            cause: e is Exception ? e : Exception(e.toString()),
          ),
        );
      }
    });
  }

  @override
  Future<StorageResult<List<ExpenseGroup>>> getAllGroups() {
    return _guarded('getAllGroups', 'Failed to get all groups', () async {
      final db = await database;
      final groups = await _mapper.loadAllGroups(db);
      groups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return groups;
    });
  }

  @override
  Future<StorageResult<List<ExpenseGroup>>> getActiveGroups() {
    return _guarded('getActiveGroups', 'Failed to get active groups', () async {
      final db = await database;
      final activeGroups = await _mapper.loadAllGroups(
        db,
        where: 'archived = 0',
      );
      activeGroups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return activeGroups;
    });
  }

  @override
  Future<StorageResult<List<ExpenseGroup>>> getArchivedGroups() {
    return _guarded(
      'getArchivedGroups',
      'Failed to get archived groups',
      () async {
        final db = await database;
        final archivedGroups = await _mapper.loadAllGroups(
          db,
          where: 'archived = 1',
        );
        archivedGroups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return archivedGroups;
      },
    );
  }

  @override
  Future<StorageResult<int>> getGroupCount() {
    return _guarded('getGroupCount', 'Failed to count groups', () async {
      final db = await database;
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM $kTableGroups WHERE deleted = 0',
      );
      return rows.first['n'] as int;
    });
  }

  @override
  Future<StorageResult<ExpenseGroup?>> getGroupById(String id) {
    return _guarded('getGroupById', 'Failed to get group by ID', () async {
      final db = await database;
      return await _mapper.loadGroupById(db, id);
    });
  }

  @override
  Future<StorageResult<ExpenseDetails?>> getExpenseById(
    String groupId,
    String expenseId,
  ) {
    return _guarded('getExpenseById', 'Failed to get expense by ID', () async {
      final db = await database;
      final group = await _mapper.loadGroupById(db, groupId);
      if (group == null) return null;

      return group.expenses.firstWhere(
        (e) => e.id == expenseId,
        orElse: () => throw NotFoundError('Expense not found: $expenseId'),
      );
    });
  }

  @override
  Future<StorageResult<ExpenseGroup?>> getPinnedGroup() {
    return _guarded('getPinnedGroup', 'Failed to get pinned group', () async {
      final db = await database;
      final groups = await _mapper.loadAllGroups(
        db,
        where: 'pinned = 1 AND archived = 0',
      );
      return groups.firstOrNull;
    });
  }

  @override
  Future<StorageResult<void>> saveGroup(ExpenseGroup group) {
    return _guarded('saveGroup', 'Failed to save group', () async {
      // Validate group before saving; throws the original StorageError on
      // failure, which _guarded converts back into a StorageResult.failure.
      validateGroup(group).unwrap();

      final db = await database;

      // Only the rows that changed are written (see SqliteGroupWriter).
      final row = _mapper.groupToMap(group);
      await db.transaction(
        (txn) => SqliteGroupWriter.write(
          txn,
          group,
          row,
          changedAt: row['updated_at'] as int,
        ),
      );
    });
  }

  @override
  Future<StorageResult<void>> saveGroups(List<ExpenseGroup> groups) {
    return _guarded('saveGroups', 'Failed to save groups', () async {
      for (final group in groups) {
        validateGroup(group).unwrap();
      }
      final db = await database;
      await db.transaction((txn) async {
        for (final group in groups) {
          final row = _mapper.groupToMap(group);
          await SqliteGroupWriter.write(
            txn,
            group,
            row,
            changedAt: row['updated_at'] as int,
          );
        }
      });
    });
  }

  @override
  Future<StorageResult<void>> addExpenseGroup(ExpenseGroup group) async {
    return await saveGroup(group);
  }

  @override
  Future<StorageResult<void>> updateGroupMetadata(ExpenseGroup group) {
    return _guarded(
      'updateGroupMetadata',
      'Failed to update group metadata',
      () async {
        final db = await database;

        await db.transaction((txn) async {
          // Update group metadata. Their time moves only when the group's
          // own fields change (sync takes them from the newer side), not for
          // this phone's switches.
          // The expenses that repeat are not edited here, and may have moved
          // on since [group] was read.
          final row = _mapper.groupToMap(group)..remove('recurring');
          final old = await txn.query(
            kTableGroups,
            where: 'id = ?',
            whereArgs: [group.id],
          );
          if (old.isNotEmpty &&
              await SqliteGroupWriter.metadataChanged(
                txn,
                group,
                row,
                old.first,
              )) {
            row['meta_updated_at'] = row['updated_at'];
          }
          await txn.update(
            kTableGroups,
            row,
            where: 'id = ?',
            whereArgs: [group.id],
          );

          // Get existing participant IDs to determine which to delete
          final existingParticipants = await txn.query(
            kTableParticipants,
            columns: ['id'],
            where: 'group_id = ?',
            whereArgs: [group.id],
          );
          final existingParticipantIds = existingParticipants
              .map((row) => row['id'] as String)
              .toSet();

          // Get new participant IDs
          final newParticipantIds = group.participants.map((p) => p.id).toSet();

          // Delete participants that are no longer in the group
          final participantsToDelete = existingParticipantIds.difference(
            newParticipantIds,
          );
          for (final id in participantsToDelete) {
            await txn.delete(
              kTableParticipants,
              where: 'id = ? AND group_id = ?',
              whereArgs: [id, group.id],
            );
          }

          // Insert or update participants (using REPLACE for simplicity)
          for (final participant in group.participants) {
            await txn.insert(kTableParticipants, {
              'id': participant.id,
              'group_id': group.id,
              'name': participant.name,
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }

          // Get existing category IDs to determine which to delete
          final existingCategories = await txn.query(
            kTableCategories,
            columns: ['id'],
            where: 'group_id = ?',
            whereArgs: [group.id],
          );
          final existingCategoryIds = existingCategories
              .map((row) => row['id'] as String)
              .toSet();

          // Get new category IDs
          final newCategoryIds = group.categories.map((c) => c.id).toSet();

          // Delete categories that are no longer in the group
          final categoriesToDelete = existingCategoryIds.difference(
            newCategoryIds,
          );
          for (final id in categoriesToDelete) {
            await txn.delete(
              kTableCategories,
              where: 'id = ? AND group_id = ?',
              whereArgs: [id, group.id],
            );
          }

          // Insert or update categories (using REPLACE for simplicity)
          for (final category in group.categories) {
            await txn.insert(kTableCategories, {
              'id': category.id,
              'group_id': group.id,
              'name': category.name,
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          }
        });
      },
    );
  }

  /// Leaves a tombstone (`deleted = 1`, a new `updated_at`) instead of
  /// removing the row, so sync can tell the other devices the group is gone
  /// rather than getting it back from them. Its expenses, people and
  /// categories go; reads skip deleted groups.
  @override
  Future<StorageResult<void>> deleteGroup(String groupId) {
    return _guarded('deleteGroup', 'Failed to delete group', () async {
      final db = await database;
      await db.transaction((txn) async {
        // Attachments first, by hand: foreign keys are not enforced, so
        // nothing cascades. The group's own tombstone covers its expenses.
        await txn.delete(
          kTableAttachments,
          where:
              'expense_id IN '
              '(SELECT id FROM $kTableExpenses WHERE group_id = ?)',
          whereArgs: [groupId],
        );
        for (final table in [
          kTableExpenses,
          kTableExpenseTombstones,
          kTableParticipants,
          kTableCategories,
        ]) {
          await txn.delete(table, where: 'group_id = ?', whereArgs: [groupId]);
        }
        await txn.update(
          kTableGroups,
          {'deleted': 1, 'pinned': 0, 'updated_at': SyncClock.nowMs()},
          where: 'id = ?',
          whereArgs: [groupId],
        );
      });
    });
  }

  @override
  Future<StorageResult<void>> setPinnedGroup(String groupId) {
    return _guarded('setPinnedGroup', 'Failed to set pinned group', () async {
      final db = await database;

      await db.transaction((txn) async {
        // Unpin all groups
        await txn.update(kTableGroups, {'pinned': 0});

        // Pin the specified group
        await txn.update(
          kTableGroups,
          {'pinned': 1},
          where: 'id = ?',
          whereArgs: [groupId],
        );
      });
    });
  }

  @override
  Future<StorageResult<void>> removePinnedGroup(String groupId) {
    return _guarded(
      'removePinnedGroup',
      'Failed to remove pinned group',
      () async {
        final db = await database;
        await db.update(
          kTableGroups,
          {'pinned': 0},
          where: 'id = ?',
          whereArgs: [groupId],
        );
      },
    );
  }

  @override
  Future<StorageResult<void>> archiveGroup(String groupId) {
    return _guarded('archiveGroup', 'Failed to archive group', () async {
      final db = await database;
      await db.update(
        kTableGroups,
        {'pinned': 0},
        where: 'id = ?',
        whereArgs: [groupId],
      );
      await _setArchived(db, groupId, true);
    });
  }

  @override
  Future<StorageResult<void>> unarchiveGroup(String groupId) {
    return _guarded('unarchiveGroup', 'Failed to unarchive group', () async {
      final db = await database;
      await _setArchived(db, groupId, false);
    });
  }

  /// Archives or unarchives the group, as a change of its own fields:
  /// `updated_at` and `meta_updated_at` move, so it syncs and the other
  /// phones archive it too (the trip is over for everyone). Nothing moves
  /// when it already is.
  ///
  /// The expenses that repeat (#602) stop: the group is over. Taking it out
  /// of the archive doesn't start them again (the ones of a group archived by
  /// an app before 2.8 stop then), or all those missed would arrive at once.
  static Future<void> _setArchived(
    Database db,
    String groupId,
    bool archived,
  ) async {
    final now = SyncClock.nowMs();
    await db.transaction((txn) async {
      final rows = await txn.query(
        kTableGroups,
        columns: ['recurring'],
        where: 'id = ? AND archived = ?',
        whereArgs: [groupId, archived ? 0 : 1],
      );
      if (rows.isEmpty) return;
      final rules =
          SqliteGroupMapper.jsonColumn(
            rows.first['recurring'],
            RecurringExpense.listFromJson,
          ) ??
          const <RecurringExpense>[];
      await txn.update(
        kTableGroups,
        {
          'archived': archived ? 1 : 0,
          'updated_at': now,
          'meta_updated_at': now,
          if (rules.any((r) => r.isActive))
            'recurring': SqliteGroupMapper.recurringToColumn([
              for (final r in rules) r.isActive ? r.stopped(now) : r,
            ]),
        },
        where: 'id = ?',
        whereArgs: [groupId],
      );
    });
  }

  @override
  Future<StorageResult<void>> fillExpenseLocation(
    String groupId,
    String expenseId,
    ExpenseLocation location,
  ) {
    return _guarded(
      'fillExpenseLocation',
      'Failed to fill in the expense place',
      () async {
        final db = await database;
        // The expense row only: groups.updated_at is left as it is.
        await db.update(
          kTableExpenses,
          {
            'location_latitude': location.latitude,
            'location_longitude': location.longitude,
            'location_name': location.name,
            'location_details': jsonEncode(location.toJson()),
          },
          where: 'id = ? AND group_id = ?',
          whereArgs: [expenseId, groupId],
        );
      },
    );
  }

  @override
  Future<StorageResult<Map<String, int>>> addDueExpenses(DateTime now) {
    return _guarded(
      'addDueExpenses',
      'Failed to add the expenses that repeat',
      () async {
        final db = await database;
        return db.transaction((txn) async {
          final added = <String, int>{};
          final groups = await _mapper.loadAllGroups(
            txn,
            where: 'archived = 0 AND recurring IS NOT NULL',
          );
          for (final group in groups) {
            final there = {
              for (final e in group.expenses) e.id,
              // One deleted, here or on another phone, stays deleted.
              for (final row in await txn.query(
                kTableExpenseTombstones,
                columns: ['expense_id'],
                where: 'group_id = ?',
                whereArgs: [group.id],
              ))
                row['expense_id'] as String,
            };
            final expenses = <ExpenseDetails>[];
            final stamps = <String, int>{};
            final moved = <String, RecurringExpense>{};
            for (final rule in group.activeRecurring) {
              final due = rule.due(group, now);
              if (due.isEmpty) continue;
              moved[rule.id] = rule.copyWith(through: due.last.date);
              for (final e in due) {
                if (!there.add(e.id)) continue;
                expenses.add(e);
                stamps[e.id] = rule.stampFor(e.date);
              }
            }
            if (moved.isEmpty) continue;
            final updated = group.copyWith(
              expenses: [...group.expenses, ...expenses],
              recurring: [for (final r in group.recurring) moved[r.id] ?? r],
            );
            final row = _mapper.groupToMap(updated);
            await SqliteGroupWriter.write(
              txn,
              updated,
              row,
              changedAt: row['updated_at'] as int,
              expenseStamps: stamps,
            );
            if (expenses.isNotEmpty) added[group.id] = expenses.length;
          }
          return added;
        });
      },
    );
  }

  @override
  StorageResult<void> validateGroup(ExpenseGroup group) {
    return ExpenseGroupValidator.validate(group);
  }

  @override
  Future<StorageResult<List<String>>> checkDataIntegrity() {
    return _guarded(
      'checkDataIntegrity',
      'Failed to check data integrity',
      () async {
        final db = await database;
        final groups = await _mapper.loadAllGroups(db);
        return ExpenseGroupValidator.validateDataIntegrity(groups).unwrap();
      },
    );
  }

  // ---- Aggregation / stats methods ----

  @override
  Future<StorageResult<double>> getTotalExpenses(String groupId) {
    return _guarded(
      'getTotalExpenses',
      'Failed to get total expenses',
      () async {
        final db = await database;
        final rows = await db.rawQuery(
          'SELECT COALESCE(SUM(amount), 0.0) AS total '
          'FROM $kTableExpenses WHERE group_id = ?',
          [groupId],
        );
        return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
      },
    );
  }

  @override
  Future<StorageResult<double>> getTodaySpending(String groupId) {
    return _guarded(
      'getTodaySpending',
      'Failed to get today spending',
      () async {
        final db = await database;
        final now = DateTime.now();
        final startOfDay = DateTime(
          now.year,
          now.month,
          now.day,
        ).millisecondsSinceEpoch;
        final startOfNextDay = DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 1)).millisecondsSinceEpoch;
        final rows = await db.rawQuery(
          'SELECT COALESCE(SUM(amount), 0.0) AS today_total '
          'FROM $kTableExpenses '
          'WHERE group_id = ? AND date >= ? AND date < ?',
          [groupId, startOfDay, startOfNextDay],
        );
        return (rows.first['today_total'] as num?)?.toDouble() ?? 0.0;
      },
    );
  }

  @override
  Future<StorageResult<List<ExpenseDetails>>> getRecentExpenses(
    String groupId, {
    int limit = 2,
  }) {
    return _guarded(
      'getRecentExpenses',
      'Failed to get recent expenses',
      () async {
        final db = await database;

        // Load participants and categories first (needed for mapping)
        final participantMaps = await db.query(
          kTableParticipants,
          where: 'group_id = ?',
          whereArgs: [groupId],
        );
        final participants = participantMaps
            .map(
              (m) => ExpenseParticipant(
                id: m['id'] as String,
                name: m['name'] as String,
              ),
            )
            .toList();

        final categoryMaps = await db.query(
          kTableCategories,
          where: 'group_id = ?',
          whereArgs: [groupId],
        );
        final categories = categoryMaps
            .map(
              (m) => ExpenseCategory(
                id: m['id'] as String,
                name: m['name'] as String,
              ),
            )
            .toList();

        final expenseMaps = await db.query(
          kTableExpenses,
          where: 'group_id = ?',
          whereArgs: [groupId],
          orderBy: 'date DESC',
          limit: limit,
        );

        final expenses = <ExpenseDetails>[];
        for (final expenseMap in expenseMaps) {
          final expense = await _mapper.mapToExpense(
            db,
            expenseMap,
            participants,
            categories,
          );
          expenses.add(expense);
        }

        return expenses;
      },
    );
  }

  @override
  Future<StorageResult<int>> getTotalExpenseCount() {
    return _guarded(
      'getTotalExpenseCount',
      'Failed to get total expense count',
      () async {
        final db = await database;
        final rows = await db.rawQuery(
          'SELECT COUNT(*) AS total_count FROM $kTableExpenses',
        );
        return (rows.first['total_count'] as num?)?.toInt() ?? 0;
      },
    );
  }

  /// Close the database connection
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
