import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/data/sqlite_expense_group_repository.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/sync/conflict_resolver.dart';
import 'package:caravella_core/sync/delta_builder.dart';
import 'package:caravella_core/sync/file_refs.dart';
import 'package:caravella_core/sync/file_transfer.dart';
import 'package:caravella_core/sync/models/group_offer.dart';
import 'package:caravella_core/sync/models/paired_device.dart';
import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/models/sync_result.dart';
import 'package:caravella_core/sync/models/sync_status.dart';
import 'package:caravella_core/sync/sync_dao.dart';

/// Main coordinator for the sync subsystem.
///
/// Owns a [DeltaBuilder] and a [ConflictResolver] and exposes a
/// high-level API for exchanging deltas with remote peers.
///
/// Transport channels (LAN, cloud, NearbyShare, …) are not part of this
/// class — they will push received deltas into [syncWithPeer] and pull
/// outgoing deltas via [getOutgoingDelta].
class SyncManager {
  static const _tag = 'sync.manager';

  final SqliteExpenseGroupRepository _repository;

  /// The files of groups going from phone to phone (#813, phase 2).
  final FileTransfer _files;

  late final SyncDao _syncDao;
  late final DeltaBuilder _deltaBuilder;
  late final ConflictResolver _conflictResolver;

  final StreamController<SyncEvent> _eventController =
      StreamController<SyncEvent>.broadcast();

  bool _started = false;

  /// Creates a [SyncManager] backed by the given [repository].
  SyncManager({
    required SqliteExpenseGroupRepository repository,
    FileTransfer? files,
  }) : _repository = repository,
       _files = files ?? FileTransfer();

  /// Stream of [SyncEvent]s for UI or other listeners.
  Stream<SyncEvent> get events => _eventController.stream;

  /// Whether the manager has been started.
  bool get isStarted => _started;

  /// Initializes internal components and starts listening for sync events.
  ///
  /// Must be called before any other method. Safe to call multiple times —
  /// subsequent calls are no-ops.
  Future<void> start() async {
    if (_started) return;

    final db = await _repository.database;

    _syncDao = SyncDao(db);
    _deltaBuilder = DeltaBuilder(syncDao: _syncDao, repository: _repository);
    _conflictResolver = ConflictResolver(syncDao: _syncDao);

    _started = true;
    LoggerService.info('SyncManager started', name: _tag);
  }

  /// Stops the manager and releases resources.
  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    LoggerService.info('SyncManager stopped', name: _tag);
  }

  /// Disposes the event stream. Call when the manager will no longer be used.
  void dispose() {
    _eventController.close();
  }

  /// Processes an incoming [remoteDelta] from [peerId] received via [channel].
  ///
  /// Returns a [SyncResult] summarizing applied / skipped / errored groups.
  /// Also broadcasts [SyncEvent]s on the [events] stream.
  ///
  /// [checkGrants] false only for Google Drive: see
  /// [ConflictResolver.applyDelta]. [sent] is how many changes this device
  /// sent the peer in the same exchange, for the history; [delivered] the
  /// delta it sent, noted with [deliveredTo] once this one is applied.
  Future<SyncResult> syncWithPeer(
    String peerId,
    Map<String, dynamic> remoteDelta,
    String channel, {
    bool checkGrants = true,
    int sent = 0,
    Map<String, dynamic>? delivered,
  }) async {
    _ensureStarted();
    _eventController.add(SyncStarted(channel));

    try {
      final db = await _repository.database;

      final applied = await _conflictResolver.applyDelta(
        db,
        remoteDelta,
        channel,
        checkGrants: checkGrants,
      );
      final result = sent == 0 ? applied : applied.withSent(sent);
      // Before the event: whoever acts on it builds the next delta.
      if (delivered != null && delivered.isNotEmpty) {
        await deliveredTo(peerId, delivered);
      }

      _eventController.add(SyncCompleted(result));

      LoggerService.info(
        'Sync with peer=$peerId on $channel complete: $result',
        name: _tag,
      );

      return result;
    } catch (e, st) {
      LoggerService.error(
        'Sync with peer=$peerId failed',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      _eventController.add(
        SyncFailed(
          e.toString(),
          reason: SyncProblemReason.unreadable,
          peerId: peerId,
          channel: channel,
        ),
      );
      rethrow;
    }
  }

  /// Builds the outgoing delta payload for the given [peerId].
  ///
  /// Only groups changed since the last recorded sync with this peer are
  /// included.
  Future<Map<String, dynamic>> getOutgoingDelta(String peerId) async {
    _ensureStarted();
    final db = await _repository.database;
    return _deltaBuilder.buildDelta(db, peerId);
  }

  /// [delta], built for [peerId], reached it in an exchange that went
  /// through. An app before 2.6 sends no `acked`: for it this is the
  /// acknowledgement, as long as [delta] is in a format it reads — one it
  /// refused (#733's split, money in) is sent again, so it arrives once the
  /// peer is updated. Newer apps acknowledge in their next delta.
  Future<void> deliveredTo(String peerId, Map<String, dynamic> delta) async {
    _ensureStarted();
    final timestamp = delta['timestamp'];
    if (timestamp is! int) return;
    final state = await _syncDao.getPeerSyncState(peerId);
    if (!state.legacy) return;
    final schema = delta['schema'] as int? ?? 1;
    if (schema > state.readsOrLegacy) {
      LoggerService.info(
        'Peer $peerId reads up to format ${state.readsOrLegacy}, '
        'this delta is $schema: sent again next time',
        name: _tag,
      );
      return;
    }
    await _syncDao.noteAcked(peerId, timestamp);
  }

  /// This device's full snapshot for Google Drive: every group and
  /// tombstone (see [DeltaBuilder.buildSnapshot]).
  Future<Map<String, dynamic>> getCloudSnapshot() {
    _ensureStarted();
    return _deltaBuilder.buildSnapshot();
  }

  /// Returns the last sync time with [peerId], or `null` if never synced.
  Future<DateTime?> lastSyncTime(String peerId) async {
    _ensureStarted();
    final ms = await _syncDao.getLastSyncTime(peerId);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  // -------------------------------------------------------------------------
  // Files (#813)
  // -------------------------------------------------------------------------

  /// The files the groups shared with [peerId] have here only as
  /// placeholders (see [FileTransfer.wanted]).
  Future<List<WantedFile>> wantedFiles(String? peerId) async =>
      _files.wanted(await _repository.database, peerId);

  /// The file [sha256] for [peerId], which asks for it, or null when it
  /// doesn't get it (see [FileTransfer.serve]).
  Future<Uint8List?> serveFile(
    String peerId,
    String sha256, {
    bool photosOnly = false,
  }) async => _files.serve(
    await _repository.database,
    peerId,
    sha256,
    photosOnly: photosOnly,
  );

  /// Saves [bytes], the file [file] stands for, in place of its
  /// placeholders. Returns the groups that changed.
  Future<Set<String>> storeFile(WantedFile file, List<int> bytes) async =>
      _files.store(await _repository.database, file, bytes);

  /// This phone's own files, by content hash (see [FileTransfer.ownFiles]).
  Future<Map<String, String>> ownFiles() async =>
      _files.ownFiles(await _repository.database);

  /// Every content hash the groups here use (see
  /// [FileTransfer.usedHashes]).
  Future<Set<String>> usedFileHashes() async =>
      _files.usedHashes(await _repository.database);

  /// [path]'s bytes as they go to another device (see
  /// [FileTransfer.bytesToSend]).
  Future<Uint8List?> fileBytesToSend(String path) => _files.bytesToSend(path);

  /// Puts this phone's own copy of [file], if it has one (an attachment
  /// with the same content, or one that arrived while the placeholder was
  /// written back), in place of its placeholders: null when it has none.
  Future<Set<String>?> placeOwnCopy(WantedFile file) async {
    final db = await _repository.database;
    final path = await FileRefs.localPath(
      db,
      file.sha256,
      exists: (path) => File(path).existsSync(),
    );
    return path == null ? null : FileTransfer.place(db, file.sha256, path);
  }

  // -------------------------------------------------------------------------
  // Paired devices
  // -------------------------------------------------------------------------

  /// Whether [deviceId] has completed the QR pairing handshake and is
  /// trusted for automatic LAN sync.
  Future<bool> isPeerPaired(String deviceId) {
    _ensureStarted();
    return _syncDao.isPaired(deviceId);
  }

  /// Records a mutual pairing with [deviceId]. This establishes identity and
  /// encryption key material only — it does not grant access to any group;
  /// call [grantGroupAccess] for that.
  Future<void> registerPairedDevice(
    String deviceId,
    String deviceName,
    String platform, {
    String? publicKey,
  }) {
    _ensureStarted();
    return _syncDao.addPairedDevice(
      deviceId: deviceId,
      deviceName: deviceName,
      platform: platform,
      publicKey: publicKey,
    );
  }

  /// Returns all paired devices, most recently paired first.
  Future<List<PairedDevice>> getPairedDevices() {
    _ensureStarted();
    return _syncDao.getPairedDevices();
  }

  /// Revokes a pairing entirely, removing [deviceId] from the trusted
  /// device list along with every group it was granted. Returns the groups
  /// no device shares any more (local again, #895).
  Future<Set<String>> removePairedDevice(String deviceId) {
    _ensureStarted();
    return _syncDao.removePairedDevice(deviceId);
  }

  // -------------------------------------------------------------------------
  // Per-group pairing grants
  // -------------------------------------------------------------------------

  /// Grants [deviceId] access to sync [groupId].
  Future<void> grantGroupAccess(String deviceId, String groupId) {
    _ensureStarted();
    return _syncDao.grantGroupAccess(deviceId, groupId);
  }

  /// See [SyncDao.shareAgain].
  Future<bool> shareAgain(String groupId) {
    _ensureStarted();
    return _syncDao.shareAgain(groupId);
  }

  /// See [SyncDao.removeGrant].
  Future<void> removeGrant(String deviceId, String groupId) {
    _ensureStarted();
    return _syncDao.removeGrant(deviceId, groupId);
  }

  /// Offers received from paired devices (#808), see [SyncDao].
  Future<void> saveGroupOffer(GroupOffer offer) {
    _ensureStarted();
    return _syncDao.saveGroupOffer(offer);
  }

  Future<List<GroupOffer>> getGroupOffers() {
    _ensureStarted();
    return _syncDao.getGroupOffers();
  }

  Future<void> deleteGroupOffer(String deviceId, String groupId) {
    _ensureStarted();
    return _syncDao.deleteGroupOffer(deviceId, groupId);
  }

  /// Whether [deviceId] has been granted access to [groupId].
  /// Every group [deviceId] is granted.
  Future<List<String>> getGrantedGroupIds(String deviceId) {
    _ensureStarted();
    return _syncDao.getGrantedGroupIds(deviceId);
  }

  Future<bool> isGroupGranted(String deviceId, String groupId) {
    _ensureStarted();
    return _syncDao.isGroupGranted(deviceId, groupId);
  }

  /// Revokes [deviceId]'s access to [groupId] specifically, leaving its
  /// other group grants (if any) and its overall pairing intact. Returns
  /// the group when no device shares it any more (local again, #895).
  Future<Set<String>> revokeGroupAccess(String deviceId, String groupId) {
    _ensureStarted();
    return _syncDao.revokeGroupAccess(deviceId, groupId);
  }

  /// Saves one history entry (see [SyncDao.insertHistoryEntry]).
  Future<void> recordHistory(Map<String, dynamic> entry) {
    _ensureStarted();
    return _syncDao.insertHistoryEntry(
      at: DateTime.parse(entry['timestamp'] as String).millisecondsSinceEpoch,
      channel: entry['channel'] as String? ?? '',
      peerId: entry['peerId'] as String? ?? '',
      peerName: entry['peerName'] as String?,
      applied: entry['applied'] as int? ?? 0,
      skipped: entry['skipped'] as int? ?? 0,
      sent: entry['sent'] as int? ?? 0,
      errors: entry['errors'] as int? ?? 0,
      failed: entry['failed'] as bool? ?? false,
      groupIds: (entry['groupIds'] as List?)?.cast<String>() ?? const [],
    );
  }

  /// The saved history, newest first, as the orchestrator's history
  /// entries (without problems: those are this session's).
  Future<List<Map<String, dynamic>>> loadHistory({int limit = 100}) async {
    _ensureStarted();
    final rows = await _syncDao.getHistoryEntries(limit: limit);
    return [
      for (final row in rows)
        {
          'failed': row['failed'] == 1,
          'channel': row['channel'] as String,
          'peerId': row['peer_id'] as String,
          'applied': row['applied'] as int,
          'skipped': row['skipped'] as int,
          'sent': row['sent'] as int,
          'errors': row['errors'] as int,
          'timestamp': DateTime.fromMillisecondsSinceEpoch(
            row['at'] as int,
            isUtc: true,
          ).toIso8601String(),
          'groupIds': _groupIds(row['group_ids']),
          'peerName': row['peer_name'] as String?,
          'problems': const <SyncProblem>[],
        },
    ];
  }

  static List<String> _groupIds(Object? column) {
    try {
      return (jsonDecode(column as String) as List).cast<String>();
    } catch (_) {
      return const [];
    }
  }

  /// When a device granted [groupId] last synced, or null.
  Future<DateTime?> getLastGroupSyncTime(String groupId) async {
    _ensureStarted();
    final ms = await _syncDao.getLastGroupSyncTime(groupId);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Returns the devices granted access to [groupId], most recently paired
  /// first.
  Future<List<PairedDevice>> getPairedDevicesForGroup(String groupId) {
    _ensureStarted();
    return _syncDao.getPairedDevicesForGroup(groupId);
  }

  // -------------------------------------------------------------------------
  // Internal
  // -------------------------------------------------------------------------

  void _ensureStarted() {
    if (!_started) {
      throw StateError('SyncManager has not been started. Call start() first.');
    }
  }
}
