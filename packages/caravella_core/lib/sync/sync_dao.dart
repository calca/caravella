import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'package:caravella_core/data/sqlite_expense_group_repository.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/sync/models/group_offer.dart';
import 'package:caravella_core/sync/models/paired_device.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Data-access object for sync-specific queries against the SQLite database.
///
/// All methods operate on the sync metadata tables and columns added in
/// schema v2 (`device_id`, `updated_at`, `deleted`, `sync_version`,
/// `device_meta`, `sync_log`).
class SyncDao {
  static const _tag = 'sync.dao';

  /// The underlying sqflite [Database].
  final Database db;

  /// Creates a [SyncDao] backed by the given [db].
  const SyncDao(this.db);

  // ---------------------------------------------------------------------------
  // Group delta queries
  // ---------------------------------------------------------------------------

  /// Returns non-deleted, sync-enabled groups whose `updated_at` is strictly
  /// greater than [timestampMs] **and** that [peerId] has been explicitly
  /// granted access to (see [grantGroupAccess]).
  ///
  /// Only groups explicitly marked as shared (`sync_enabled = 1`) are
  /// eligible to leave the device at all — this is the privacy boundary
  /// between local-only and shared groups. The per-peer grant is a second,
  /// narrower boundary on top: being paired with a device no longer implies
  /// it can see every synced group, only the ones it was paired for.
  ///
  /// Each entry is a raw row map from the `groups` table.
  Future<List<Map<String, dynamic>>> getGroupsDeltaSince(
    int timestampMs,
    String peerId,
  ) async {
    // Changed since, or granted since: a group shared with a device already
    // paired (#808, or invited again) goes in full at the next exchange,
    // though it hasn't changed since the last one with that device.
    final rows = await db.query(
      SqliteExpenseGroupRepository.tableGroups,
      where:
          'deleted = 0 AND sync_enabled = 1 '
          'AND id IN (SELECT group_id FROM '
          '${SqliteExpenseGroupRepository.tablePairedDeviceGroups} '
          'WHERE device_id = ? AND (granted_at > ? OR '
          '${SqliteExpenseGroupRepository.tableGroups}.updated_at > ?))',
      whereArgs: [peerId, timestampMs, timestampMs],
      orderBy: 'updated_at ASC',
    );
    LoggerService.debug(
      'getGroupsDeltaSince($timestampMs, peer=$peerId) → ${rows.length} groups',
      name: _tag,
    );
    return rows;
  }

  /// Returns soft-deleted, sync-enabled groups whose `updated_at` is
  /// strictly greater than [timestampMs] and granted to [peerId].
  ///
  /// Same boundaries as [getGroupsDeltaSince] — deletions of groups that
  /// were never shared, or never granted to this peer, must not leak either.
  Future<List<Map<String, dynamic>>> getDeletedGroupsSince(
    int timestampMs,
    String peerId,
  ) async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tableGroups,
      where:
          'updated_at > ? AND deleted = 1 AND sync_enabled = 1 '
          'AND id IN (SELECT group_id FROM '
          '${SqliteExpenseGroupRepository.tablePairedDeviceGroups} '
          'WHERE device_id = ?)',
      whereArgs: [timestampMs, peerId],
      orderBy: 'updated_at ASC',
    );
    LoggerService.debug(
      'getDeletedGroupsSince($timestampMs, peer=$peerId) → ${rows.length} groups',
      name: _tag,
    );
    return rows;
  }

  /// Every group of this device, for the Google Drive snapshot: there the
  /// trust comes from the Google account (the user's own devices), so there
  /// is no per-group share or grant to check.
  Future<List<Map<String, dynamic>>> getAllGroupRows() => db.query(
    SqliteExpenseGroupRepository.tableGroups,
    where: 'deleted = 0',
    orderBy: 'updated_at ASC',
  );

  /// Every deleted group (tombstone) of this device, for the Google Drive
  /// snapshot (see [getAllGroupRows]).
  Future<List<Map<String, dynamic>>> getAllDeletedGroupRows() => db.query(
    SqliteExpenseGroupRepository.tableGroups,
    where: 'deleted = 1',
    orderBy: 'updated_at ASC',
  );

  // ---------------------------------------------------------------------------
  // Group sync metadata
  // ---------------------------------------------------------------------------

  /// Updates only the sync-specific columns for an existing group row.
  Future<void> upsertGroupSyncMeta(
    String groupId, {
    required String deviceId,
    required int updatedAt,
    required int syncVersion,
  }) async {
    await db.update(
      SqliteExpenseGroupRepository.tableGroups,
      {
        'device_id': deviceId,
        'updated_at': updatedAt,
        'sync_version': syncVersion,
      },
      where: 'id = ?',
      whereArgs: [groupId],
    );
    LoggerService.debug(
      'upsertGroupSyncMeta($groupId, v=$syncVersion)',
      name: _tag,
    );
  }

  /// Marks a group as soft-deleted by setting `deleted = 1` and updating the
  /// `updated_at` timestamp.
  Future<void> softDeleteGroup(String groupId) async {
    final nowMs = SyncClock.nowMs();
    await db.update(
      SqliteExpenseGroupRepository.tableGroups,
      {'deleted': 1, 'updated_at': nowMs},
      where: 'id = ?',
      whereArgs: [groupId],
    );
    LoggerService.info('Soft-deleted group $groupId', name: _tag);
  }

  // ---------------------------------------------------------------------------
  // Sync log
  // ---------------------------------------------------------------------------

  /// Returns the most recent `synced_at` timestamp for the given [peerId],
  /// or `null` if no sync has been recorded for that peer.
  Future<int?> getLastSyncTime(String peerId) async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tableSyncLog,
      columns: ['synced_at'],
      where: 'peer_id = ?',
      whereArgs: [peerId],
      orderBy: 'synced_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['synced_at'] as int;
  }

  /// The most recent `synced_at` with any device granted access to
  /// [groupId], or `null` if none has synced yet.
  Future<int?> getLastGroupSyncTime(String groupId) async {
    final rows = await db.rawQuery(
      '''
      SELECT MAX(sl.synced_at) AS last
      FROM ${SqliteExpenseGroupRepository.tableSyncLog} sl
      INNER JOIN ${SqliteExpenseGroupRepository.tablePairedDeviceGroups} pdg
        ON pdg.device_id = sl.peer_id
      WHERE pdg.group_id = ?
      ''',
      [groupId],
    );
    return rows.first['last'] as int?;
  }

  /// Records a sync exchange in the `sync_log` table.
  Future<void> insertSyncLog({
    required String peerId,
    required String channel,
    required int deltaSent,
    required int deltaRecv,
  }) async {
    final nowMs = SyncClock.nowMs();
    await db.insert(SqliteExpenseGroupRepository.tableSyncLog, {
      'peer_id': peerId,
      'channel': channel,
      'synced_at': nowMs,
      'delta_sent': deltaSent,
      'delta_recv': deltaRecv,
    });
    LoggerService.debug(
      'insertSyncLog(peer=$peerId, ch=$channel, '
      'sent=$deltaSent, recv=$deltaRecv)',
      name: _tag,
    );
  }

  // ---------------------------------------------------------------------------
  // Groups offered by paired devices (#808)
  // ---------------------------------------------------------------------------

  /// Saves (or refreshes) an offer received from a paired device.
  Future<void> saveGroupOffer(GroupOffer offer) => db.insert(
    kTableGroupOffers,
    offer.toRow(),
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  /// The offers waiting for an answer, newest first.
  Future<List<GroupOffer>> getGroupOffers() async => [
    for (final row in await db.query(
      kTableGroupOffers,
      orderBy: 'received_at DESC',
    ))
      GroupOffer.fromRow(row),
  ];

  /// The offer of [groupId] from [deviceId], or null.
  Future<GroupOffer?> getGroupOffer(String deviceId, String groupId) async {
    final rows = await db.query(
      kTableGroupOffers,
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [deviceId, groupId],
      limit: 1,
    );
    return rows.isEmpty ? null : GroupOffer.fromRow(rows.first);
  }

  Future<void> deleteGroupOffer(String deviceId, String groupId) => db.delete(
    kTableGroupOffers,
    where: 'device_id = ? AND group_id = ?',
    whereArgs: [deviceId, groupId],
  );

  /// Removes [deviceId]'s grant for [groupId] without recording a
  /// revocation (an accepted offer whose answer didn't get through).
  Future<void> removeGrant(String deviceId, String groupId) => db.delete(
    SqliteExpenseGroupRepository.tablePairedDeviceGroups,
    where: 'device_id = ? AND group_id = ?',
    whereArgs: [deviceId, groupId],
  );

  /// The most entries [kTableSyncHistory] keeps.
  static const int maxHistory = 200;

  /// Adds one exchange to the sync history, dropping the oldest past
  /// [maxHistory].
  Future<void> insertHistoryEntry({
    required int at,
    required String channel,
    required String peerId,
    String? peerName,
    required int applied,
    required int skipped,
    required int sent,
    required int errors,
    required bool failed,
    required List<String> groupIds,
  }) async {
    await db.insert(kTableSyncHistory, {
      'at': at,
      'channel': channel,
      'peer_id': peerId,
      'peer_name': peerName,
      'applied': applied,
      'skipped': skipped,
      'sent': sent,
      'errors': errors,
      'failed': failed ? 1 : 0,
      'group_ids': jsonEncode(groupIds),
    });
    await db.delete(
      kTableSyncHistory,
      where:
          'id NOT IN (SELECT id FROM $kTableSyncHistory '
          'ORDER BY id DESC LIMIT $maxHistory)',
    );
  }

  /// The last [limit] entries of the sync history, newest first.
  Future<List<Map<String, Object?>>> getHistoryEntries({int limit = 100}) =>
      db.query(kTableSyncHistory, orderBy: 'id DESC', limit: limit);

  /// Returns the last [limit] sync-log entries, newest first.
  Future<List<Map<String, dynamic>>> getSyncHistory({int limit = 20}) async {
    return db.query(
      SqliteExpenseGroupRepository.tableSyncLog,
      orderBy: 'synced_at DESC',
      limit: limit,
    );
  }

  // ---------------------------------------------------------------------------
  // What each peer acknowledged (schema v20)
  // ---------------------------------------------------------------------------

  /// [peerId]'s row of [kTablePeerSyncState], or the empty state.
  Future<PeerSyncState> getPeerSyncState(String peerId) async {
    final rows = await db.query(
      kTablePeerSyncState,
      where: 'peer_id = ?',
      whereArgs: [peerId],
    );
    if (rows.isEmpty) return const PeerSyncState();
    final row = rows.first;
    return PeerSyncState(
      ackedUntil: row['acked_until'] as int?,
      receivedUntil: row['received_until'] as int?,
      reads: row['reads'] as int?,
    );
  }

  Future<void> _upsertPeerSyncState(
    String peerId,
    PeerSyncState Function(PeerSyncState) update,
  ) async {
    final next = update(await getPeerSyncState(peerId));
    await db.insert(kTablePeerSyncState, {
      'peer_id': peerId,
      'acked_until': next.ackedUntil,
      'received_until': next.receivedUntil,
      'reads': next.reads,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// [peerId] has read this phone's deltas up to [at]: the next one starts
  /// there. Never moves back.
  Future<void> noteAcked(String peerId, int at) => _upsertPeerSyncState(
    peerId,
    (s) => s.copyWith(
      ackedUntil: s.ackedUntil == null || at > s.ackedUntil! ? at : null,
    ),
  );

  /// This phone applied [peerId]'s delta of [at] (sent back as `acked`);
  /// [reads] is the newest format the peer said it reads.
  Future<void> noteReceived(String peerId, int at, {int? reads}) =>
      _upsertPeerSyncState(
        peerId,
        (s) => s.copyWith(
          receivedUntil: s.receivedUntil == null || at > s.receivedUntil!
              ? at
              : null,
          reads: reads,
        ),
      );

  // ---------------------------------------------------------------------------
  // Device metadata
  // ---------------------------------------------------------------------------

  /// Inserts or replaces a row in the `device_meta` table.
  Future<void> upsertDeviceMeta({
    required String deviceId,
    required String deviceName,
    required int lastSeen,
    String? vectorClock,
  }) async {
    await db.insert(SqliteExpenseGroupRepository.tableDeviceMeta, {
      'device_id': deviceId,
      'device_name': deviceName,
      'last_seen': lastSeen,
      'vector_clock': vectorClock,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    LoggerService.debug(
      'upsertDeviceMeta(id=$deviceId, name=$deviceName)',
      name: _tag,
    );
  }

  // ---------------------------------------------------------------------------
  // Group sync status
  // ---------------------------------------------------------------------------

  /// Returns the sync status for a specific group.
  ///
  /// Compares the group's `updated_at` against the most recent `synced_at`
  /// from the sync_log. Returns `true` if the group is fully synced (i.e. the
  /// last sync happened after the last update), `false` otherwise.
  ///
  /// Uses the global last-sync time because each sync exchange transfers the
  /// full delta for all groups — so a single successful sync brings every
  /// shared group up to date.
  Future<bool> isGroupSynced(String groupId) async {
    final groupRows = await db.query(
      SqliteExpenseGroupRepository.tableGroups,
      columns: ['updated_at', 'sync_enabled'],
      where: 'id = ?',
      whereArgs: [groupId],
    );
    if (groupRows.isEmpty) return false;

    final syncEnabled = (groupRows.first['sync_enabled'] as int?) == 1;
    if (!syncEnabled) return true; // Not a shared group — always "synced"

    final updatedAt = groupRows.first['updated_at'] as int? ?? 0;

    final syncRows = await db.query(
      SqliteExpenseGroupRepository.tableSyncLog,
      columns: ['MAX(synced_at) as last_sync'],
    );
    if (syncRows.isEmpty || syncRows.first['last_sync'] == null) return false;

    final lastSync = syncRows.first['last_sync'] as int;
    return lastSync >= updatedAt;
  }

  /// Returns the sync status for all sync-enabled groups as a map of
  /// `groupId → isSynced`.
  Future<Map<String, bool>> getAllGroupSyncStatuses() async {
    final groups = await db.query(
      SqliteExpenseGroupRepository.tableGroups,
      columns: ['id', 'updated_at', 'sync_enabled'],
      where: 'deleted = 0 AND sync_enabled = 1',
    );
    if (groups.isEmpty) return {};

    final syncRows = await db.query(
      SqliteExpenseGroupRepository.tableSyncLog,
      columns: ['MAX(synced_at) as last_sync'],
    );
    final lastSync = (syncRows.isNotEmpty)
        ? (syncRows.first['last_sync'] as int?) ?? 0
        : 0;

    final result = <String, bool>{};
    for (final row in groups) {
      final groupId = row['id'] as String;
      final updatedAt = row['updated_at'] as int? ?? 0;
      result[groupId] = lastSync >= updatedAt;
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Paired devices
  // ---------------------------------------------------------------------------

  /// Records (or refreshes) a mutual pairing with [deviceId], establishing
  /// its identity and encryption key. This alone does **not** grant it
  /// access to any group — see [grantGroupAccess].
  Future<void> addPairedDevice({
    required String deviceId,
    required String deviceName,
    required String platform,
    String? publicKey,
  }) async {
    await db.insert(SqliteExpenseGroupRepository.tablePairedDevices, {
      'device_id': deviceId,
      'device_name': deviceName,
      'platform': platform,
      'paired_at': SyncClock.nowMs(),
      'public_key': publicKey,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    LoggerService.info(
      'Paired with device $deviceId ($deviceName)',
      name: _tag,
    );
  }

  /// Whether [deviceId] has completed the pairing handshake and is trusted
  /// for automatic LAN sync.
  Future<bool> isPaired(String deviceId) async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tablePairedDevices,
      columns: ['device_id'],
      where: 'device_id = ?',
      whereArgs: [deviceId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Returns all paired devices, most recently paired first.
  Future<List<PairedDevice>> getPairedDevices() async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tablePairedDevices,
      // rowid breaks ties between pairings made in the same millisecond;
      // a re-pair replaces the row, so it gets a newer rowid too.
      orderBy: 'paired_at DESC, rowid DESC',
    );
    return rows.map(PairedDevice.fromRow).toList();
  }

  /// Removes a pairing entirely, revoking [deviceId]'s trust (identity +
  /// encryption key) and every group grant it had — cascades manually since
  /// this schema doesn't enforce `ON DELETE CASCADE` between these two
  /// tables.
  Future<Set<String>> removePairedDevice(String deviceId) async {
    final groupIds = await getGrantedGroupIds(deviceId);
    for (final table in [
      SqliteExpenseGroupRepository.tablePairedDeviceGroups,
      kTableRevokedGroupGrants,
      kTableGroupOffers,
    ]) {
      await db.delete(table, where: 'device_id = ?', whereArgs: [deviceId]);
    }
    // Paired again later, it starts from scratch: a full delta both ways.
    await db.delete(
      kTablePeerSyncState,
      where: 'peer_id = ?',
      whereArgs: [deviceId],
    );
    await db.delete(
      SqliteExpenseGroupRepository.tablePairedDevices,
      where: 'device_id = ?',
      whereArgs: [deviceId],
    );
    LoggerService.info('Removed pairing with device $deviceId', name: _tag);
    return unshareIfNoDevice(db, groupIds);
  }

  /// [groupId] shared again (#895): the user paired a device for it or
  /// accepted it from one, so a copy that went local when its last device
  /// left is shared once more. A grant alone never does this (the
  /// `sync_enabled` boundary). Whether it changed.
  Future<bool> shareAgain(String groupId) async =>
      await db.update(
        SqliteExpenseGroupRepository.tableGroups,
        {'sync_enabled': 1},
        where: 'id = ? AND sync_enabled = 0 AND deleted = 0',
        whereArgs: [groupId],
      ) >
      0;

  /// The groups of [groupIds] that no paired device shares any more go
  /// back to local (`sync_enabled = 0`, #895): no shared dot in Home, the
  /// switch off in the group's sync page. Sharing one again turns it back
  /// on. The timestamps stay: it's this phone's own state, nothing to send.
  /// Returns the groups that changed.
  static Future<Set<String>> unshareIfNoDevice(
    DatabaseExecutor db,
    Iterable<String> groupIds,
  ) async {
    final local = <String>{};
    for (final id in groupIds.toSet()) {
      final changed = await db.rawUpdate(
        'UPDATE ${SqliteExpenseGroupRepository.tableGroups} '
        'SET sync_enabled = 0 WHERE id = ? AND sync_enabled = 1 '
        'AND NOT EXISTS (SELECT 1 FROM '
        '${SqliteExpenseGroupRepository.tablePairedDeviceGroups} '
        'WHERE group_id = ?)',
        [id, id],
      );
      if (changed > 0) local.add(id);
    }
    if (local.isNotEmpty) {
      LoggerService.info('No device shares $local: local again', name: _tag);
    }
    return local;
  }

  // ---------------------------------------------------------------------------
  // Per-group pairing grants
  // ---------------------------------------------------------------------------

  /// Grants [deviceId] access to sync [groupId] — called symmetrically on
  /// both devices when a pairing handshake (QR or Bluetooth) completes for
  /// that group.
  Future<void> grantGroupAccess(String deviceId, String groupId) async {
    await db.delete(
      kTableRevokedGroupGrants,
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [deviceId, groupId],
    );
    await db.insert(SqliteExpenseGroupRepository.tablePairedDeviceGroups, {
      'device_id': deviceId,
      'group_id': groupId,
      'granted_at': SyncClock.nowMs(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    LoggerService.info(
      'Granted device $deviceId access to group $groupId',
      name: _tag,
    );
  }

  /// Whether [deviceId] has been granted access to [groupId].
  Future<bool> isGroupGranted(String deviceId, String groupId) async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tablePairedDeviceGroups,
      columns: ['device_id'],
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [deviceId, groupId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Returns every group ID [deviceId] has been granted access to.
  Future<List<String>> getGrantedGroupIds(String deviceId) async {
    final rows = await db.query(
      SqliteExpenseGroupRepository.tablePairedDeviceGroups,
      columns: ['group_id'],
      where: 'device_id = ?',
      whereArgs: [deviceId],
    );
    return rows.map((row) => row['group_id'] as String).toList();
  }

  /// Revokes [deviceId]'s access to [groupId] specifically, leaving its
  /// other group grants (if any) and its overall pairing intact. The
  /// revocation is kept ([kTableRevokedGroupGrants]) until the device is
  /// granted the group again or forgotten: each delta tells the device
  /// (`revoked_groups`), and what it still sends of the group is skipped.
  Future<Set<String>> revokeGroupAccess(String deviceId, String groupId) async {
    await db.delete(
      SqliteExpenseGroupRepository.tablePairedDeviceGroups,
      where: 'device_id = ? AND group_id = ?',
      whereArgs: [deviceId, groupId],
    );
    await db.insert(kTableRevokedGroupGrants, {
      'device_id': deviceId,
      'group_id': groupId,
      'revoked_at': SyncClock.nowMs(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    LoggerService.info(
      'Revoked device $deviceId access to group $groupId',
      name: _tag,
    );
    return unshareIfNoDevice(db, [groupId]);
  }

  /// The groups this device took off [deviceId] (see [revokeGroupAccess]).
  Future<List<String>> getRevokedGroupIds(String deviceId) async {
    final rows = await db.query(
      kTableRevokedGroupGrants,
      columns: ['group_id'],
      where: 'device_id = ?',
      whereArgs: [deviceId],
    );
    return [for (final row in rows) row['group_id'] as String];
  }

  /// Returns the devices granted access to [groupId], most recently paired
  /// first.
  Future<List<PairedDevice>> getPairedDevicesForGroup(String groupId) async {
    final rows = await db.rawQuery(
      '''
      SELECT pd.* FROM ${SqliteExpenseGroupRepository.tablePairedDevices} pd
      INNER JOIN ${SqliteExpenseGroupRepository.tablePairedDeviceGroups} pdg
        ON pdg.device_id = pd.device_id
      WHERE pdg.group_id = ?
      ORDER BY pd.paired_at DESC, pd.rowid DESC
      ''',
      [groupId],
    );
    return rows.map(PairedDevice.fromRow).toList();
  }
}

/// What a paired device acknowledged (see [kTablePeerSyncState]).
class PeerSyncState {
  final int? ackedUntil;
  final int? receivedUntil;
  final int? reads;

  const PeerSyncState({this.ackedUntil, this.receivedUntil, this.reads});

  /// The newest delta format the peer reads: 2 for an app before 2.6,
  /// which doesn't say.
  int get readsOrLegacy => reads ?? 2;

  /// Whether the peer is an app before 2.6 (or hasn't sent a delta yet):
  /// it sends no `acked`.
  bool get legacy => reads == null;

  PeerSyncState copyWith({int? ackedUntil, int? receivedUntil, int? reads}) =>
      PeerSyncState(
        ackedUntil: ackedUntil ?? this.ackedUntil,
        receivedUntil: receivedUntil ?? this.receivedUntil,
        reads: reads ?? this.reads,
      );
}
