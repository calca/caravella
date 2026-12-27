import 'package:sqflite/sqflite.dart';

import 'package:caravella_core/data/newer_format_exception.dart';
import 'package:caravella_core/data/sqlite_expense_group_repository.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/model/expense_group.dart';
import 'package:caravella_core/sync/device_identity.dart';
import 'package:caravella_core/sync/file_refs.dart';
import 'package:caravella_core/sync/sync_dao.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Builds outgoing sync-delta payloads from local SQLite data and validates
/// incoming ones.
///
/// A delta is a JSON-serializable [Map] with the following shape:
/// ```json
/// {
///   "schema": 2,
///   "device_id": "uuid",
///   "device_name": "Device Name",
///   "timestamp": 1234567890,
///   "groups": [ ...full group JSON objects ],
///   "deleted_groups": [ "group-id-1", "group-id-2" ]
/// }
/// ```
class DeltaBuilder {
  static const _tag = 'sync.delta';

  /// Version of the delta format this app writes and can read.
  ///
  /// A newer app may add fields this one doesn't know: storing its groups
  /// would drop them, and sending them back would erase them on the newer
  /// device. So [parseDelta] refuses a delta with a higher version. Deltas
  /// from 2.4.0 have no `schema` field and count as version 1.
  ///
  /// 2: groups carry `payments` (Settle up), `budget` and
  /// `secondCurrency`, and expenses their `original` amount. An older peer
  /// drops them, so `ConflictResolver` keeps this device's when a version 1
  /// delta replaces a group.
  ///
  /// 3 (2.6): an expense may be split among only some people
  /// (`sharedWith`, #733). A delta is version 3 only when it holds such an
  /// expense, so a 2.5 peer, which would split it among everyone, refuses
  /// it ("update Caravella") while every other delta still reaches it; a
  /// version 2 delta keeps this device's `sharedWith`.
  ///
  /// 4 (2.7): money in (#877), an expense with a negative `amount`. Only a
  /// delta holding one is version 4, so a 2.6 peer, which can't show or
  /// edit it, refuses just that one ("update Caravella").
  ///
  /// 5 (2.8): an expense split in unequal parts (`split`, #878) or paid by
  /// several people (`payers`, #879). Only a delta holding one is version
  /// 5, so a 2.7 peer, which would split it equally or credit one person,
  /// refuses it. Every delta from 2.8 says [knowsSplitsKey]: from one that
  /// doesn't, this device's parts and payers are kept.
  static const int schemaVersion = 5;

  /// Set in every delta by an app that knows `split` and `payers`, so an
  /// expense without them has none, rather than having lost them.
  static const String knowsSplitsKey = 'knows_splits';

  /// The version a delta holding [groups] (as JSON) is written with: 5 with
  /// unequal parts or several payers, 4 with money in, 3 when an expense is split among only some people, else 2.
  static int schemaFor(List<Map<String, dynamic>> groups) {
    var schema = 2;
    for (final group in groups) {
      for (final e in (group['expenses'] as List? ?? const [])) {
        if (e is! Map) continue;
        if (e['split'] != null || e['payers'] != null) return 5;
        final amount = e['amount'];
        if (amount is num && amount < 0) schema = 4;
        if (e['sharedWith'] != null && schema < 3) schema = 3;
      }
    }
    return schema;
  }

  final SyncDao _syncDao;
  final SqliteExpenseGroupRepository _repository;

  /// Creates a [DeltaBuilder] backed by the given [syncDao] and [repository].
  const DeltaBuilder({
    required SyncDao syncDao,
    required SqliteExpenseGroupRepository repository,
  }) : _syncDao = syncDao,
       _repository = repository;

  /// Builds an outgoing delta for the given [peerId].
  ///
  /// Only groups modified after what [peerId] acknowledged reading are
  /// included (`peer_sync_state.acked_until`; all of them before it ever
  /// did — after pairing, or after the upgrade to 2.6). The delta's
  /// `timestamp` is taken before reading the groups, so acknowledging it
  /// never skips a change made while it was built. It says the newest
  /// format this app reads (`reads`) and how far it read the peer's deltas
  /// (`acked`), so the peer knows what reached this phone: a delta refused
  /// (a newer format) or that failed is sent again.
  ///
  /// Before 2.6 the start was the last time a delta came *from* the peer,
  /// so a change the peer refused or never got was lost.
  ///
  /// Each group is fully serialized via [ExpenseGroup.toJson()] so the
  /// receiver can reconstruct the complete model.
  Future<Map<String, dynamic>> buildDelta(Database db, String peerId) async {
    final timestamp = SyncClock.nowMs();
    final state = await _syncDao.getPeerSyncState(peerId);
    final lastSync = state.ackedUntil ?? 0;

    LoggerService.debug(
      'Building delta for peer=$peerId since=$lastSync',
      name: _tag,
    );

    // Fetch changed group rows (metadata only — we need the IDs). Both
    // queries are already scoped to groups [peerId] has been granted access
    // to — see SyncDao.grantGroupAccess.
    final changedRows = await _syncDao.getGroupsDeltaSince(lastSync, peerId);
    final deletedRows = await _syncDao.getDeletedGroupsSince(lastSync, peerId);
    final delta = await _assemble(
      db,
      changedRows,
      deletedRows,
      timestamp: timestamp,
    );
    delta['reads'] = schemaVersion;
    if (state.receivedUntil case final acked?) delta['acked'] = acked;
    // The groups taken off the peer here, so it stops sharing them too
    // (2.6; older apps ignore the key).
    final revoked = await _syncDao.getRevokedGroupIds(peerId);
    if (revoked.isNotEmpty) delta['revoked_groups'] = revoked;

    LoggerService.info(
      'Delta built: ${(delta['groups'] as List).length} groups, '
      '${(delta['deleted_groups'] as List).length} deleted for peer=$peerId',
      name: _tag,
    );

    return delta;
  }

  /// Builds this device's full snapshot for Google Drive: every group and
  /// every tombstone, in the same format as [buildDelta]. The user's other
  /// devices merge it with Last Writer Wins, so sending all of it each time
  /// is safe (unchanged groups are skipped there).
  Future<Map<String, dynamic>> buildSnapshot() async {
    final snapshot = await _assemble(
      _syncDao.db,
      await _syncDao.getAllGroupRows(),
      await _syncDao.getAllDeletedGroupRows(),
    );
    LoggerService.info(
      'Snapshot built: ${(snapshot['groups'] as List).length} groups, '
      '${(snapshot['deleted_groups'] as List).length} deleted',
      name: _tag,
    );
    return snapshot;
  }

  /// The delta for these group rows and tombstone rows.
  Future<Map<String, dynamic>> _assemble(
    DatabaseExecutor db,
    List<Map<String, dynamic>> changedRows,
    List<Map<String, dynamic>> deletedRows, {
    int? timestamp,
  }) async {
    // Load full group objects for each changed row
    final groups = <Map<String, dynamic>>[];
    for (final row in changedRows) {
      final groupId = row['id'] as String;
      final result = await _repository.getGroupById(groupId);
      if (result.isSuccess && result.data != null) {
        final json = result.data!.toJson();
        // Attach sync metadata the receiver needs for conflict resolution.
        // `meta_updated_at`, `expenses` and `deleted_expenses` (2.5) let it
        // merge expense by expense (see ConflictResolver); an older app
        // ignores them and replaces the whole group by `updated_at`.
        json['_sync'] = {
          'device_id': row['device_id'],
          'updated_at': row['updated_at'],
          'sync_version': row['sync_version'],
          'meta_updated_at': row['meta_updated_at'] ?? row['updated_at'],
          'expenses': {
            for (final e in await db.query(
              SqliteExpenseGroupRepository.tableExpenses,
              columns: ['id', 'updated_at'],
              where: 'group_id = ?',
              whereArgs: [groupId],
            ))
              e['id'] as String: e['updated_at'] as int,
          },
          'deleted_expenses': {
            for (final t in await db.query(
              kTableExpenseTombstones,
              where: 'group_id = ?',
              whereArgs: [groupId],
            ))
              t['expense_id'] as String: t['deleted_at'] as int,
          },
        };
        // What each file is (#813, 2.6): the receiver finds it among its
        // own files by its content, or shows whose phone has it. Older
        // apps ignore the key.
        final files = await _files(db, result.data!);
        if (files.isNotEmpty) json['_files'] = files;
        groups.add(json);
      }
    }

    // Collect IDs + updated_at for deleted groups
    final deletedGroups = deletedRows.map((row) {
      return {
        'id': row['id'] as String,
        'updated_at': row['updated_at'] as int,
      };
    }).toList();

    final identity = DeviceIdentity.instance;

    return <String, dynamic>{
      'schema': schemaFor(groups),
      knowsSplitsKey: true,
      'device_id': identity.deviceId,
      'device_name': identity.deviceName,
      'timestamp': timestamp ?? SyncClock.nowMs(),
      'groups': groups,
      'deleted_groups': deletedGroups,
    };
  }

  /// The ref of [group]'s photo and of each attachment, by the path the
  /// group carries (see [FileRefs]); a file that can't be read is left out.
  static Future<Map<String, dynamic>> _files(
    DatabaseExecutor db,
    ExpenseGroup group,
  ) async {
    final files = <String, dynamic>{};
    for (final path in [
      ?group.file,
      for (final e in group.expenses) ...e.attachments,
    ]) {
      if (path.isEmpty || files.containsKey(path)) continue;
      final ref = await FileRefs.of(db, path);
      if (ref != null) files[path] = ref.toJson();
    }
    return files;
  }

  /// Validates and returns a parsed delta received from a remote peer.
  ///
  /// Throws [FormatException] if required fields are missing, and
  /// [NewerFormatException] if it comes from a newer app (see
  /// [schemaVersion]).
  static Map<String, dynamic> parseDelta(Map<String, dynamic> raw) {
    final schema = raw['schema'] ?? 1;
    if (schema is! int) {
      throw const FormatException('Delta has an invalid schema field');
    }
    if (schema > schemaVersion) {
      throw NewerFormatException('Sync delta', schema);
    }
    if (!raw.containsKey('device_id') || raw['device_id'] is! String) {
      throw const FormatException('Delta missing required field: device_id');
    }
    if (!raw.containsKey('timestamp') || raw['timestamp'] is! int) {
      throw const FormatException('Delta missing required field: timestamp');
    }
    if (!raw.containsKey('groups') || raw['groups'] is! List) {
      throw const FormatException('Delta missing required field: groups');
    }
    if (!raw.containsKey('deleted_groups') || raw['deleted_groups'] is! List) {
      throw const FormatException(
        'Delta missing required field: deleted_groups',
      );
    }

    return raw;
  }
}
