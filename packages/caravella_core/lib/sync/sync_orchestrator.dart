import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show ValueNotifier, setEquals, visibleForTesting;

import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/data/newer_format_exception.dart';
import 'package:caravella_core/integrations/gms_integrations.dart';
import 'package:caravella_core/model/expense_group.dart';
import 'package:caravella_core/sync/channels/bluetooth_sync_channel.dart';
import 'package:caravella_core/sync/channels/cloud_relay_channel.dart';
import 'package:caravella_core/sync/channels/lan_sync_channel.dart';
import 'package:caravella_core/sync/device_identity.dart';
import 'package:caravella_core/sync/file_transfer.dart';
import 'package:caravella_core/sync/models/device_sync_info.dart';
import 'package:caravella_core/sync/models/group_sync_status.dart';
import 'package:caravella_core/sync/models/group_offer.dart';
import 'package:caravella_core/sync/models/paired_device.dart';
import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/models/sync_result.dart';
import 'package:caravella_core/sync/sync_problem_log.dart';
import 'package:caravella_core/sync/models/sync_status.dart';
import 'package:caravella_core/sync/pairing_payload.dart';
import 'package:caravella_core/sync/sync_manager.dart';
import 'package:caravella_core/sync/utils/local_network_info.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Unified entry point for all sync channels.
///
/// The UI and DI container interact only with this class.
/// It manages the lifecycle of [LanSyncChannel] and [CloudRelayChannel],
/// routes incoming deltas to [SyncManager], and exposes a merged event stream.
class SyncOrchestrator {
  static const String _tag = 'sync.orchestrator';

  final LanSyncChannel _lanChannel;
  final SyncManager _syncManager;
  final CloudRelayChannel? _cloudChannel;

  final StreamController<SyncEvent> _eventController =
      StreamController<SyncEvent>.broadcast();

  /// Sync history entries (most recent first).
  final List<Map<String, dynamic>> _history = [];

  /// What's still wrong: see [problems].
  final SyncProblemLog _problems = SyncProblemLog();

  StreamSubscription<SyncEvent>? _lanEventSub;
  StreamSubscription<SyncEvent>? _managerEventSub;

  bool _initialized = false;

  /// The Google Drive cycle in progress: a second request joins it.
  Future<SyncResult>? _cloudRun;

  /// A Drive cycle asked for by [requestCloudSync], not started yet, and
  /// when it's due.
  Timer? _cloudSoon;
  DateTime? _cloudSoonAt;

  /// A Wi-Fi exchange asked for by [requestLanSync], not started yet, and
  /// whether it should look for peers again.
  Timer? _lanSoon;
  bool _lanSoonRediscover = false;

  /// The Wi-Fi exchanges asked for so far, one after the other.
  Future<void> _lanQueue = Future.value();

  /// The paired phones files are being asked from now (#813).
  final Set<String> _fetchingFiles = {};

  /// The paired phones that don't give files (an app before 2.6), not
  /// asked again in this session.
  final Set<String> _noFiles = {};

  /// The groups whose invitation is open here, and until when (ms, UTC):
  /// a pairing request over Wi-Fi is accepted only for one of them.
  final Map<String, int> _openInvites = {};

  /// The delta this phone built to start an exchange with each peer, and
  /// when: noted delivered when the answer is applied (see
  /// [SyncManager.deliveredTo]).
  final Map<String, (Map<String, dynamic>, int)> _built = {};

  /// What the last snapshot uploaded to Google Drive in this session held
  /// (each group's sync times): one holding the same isn't uploaded again.
  String? _lastCloudUpload;

  /// Creates a [SyncOrchestrator] with all channel instances.
  ///
  /// [lanChannel] and [syncManager] are required.
  /// [cloudChannel] is optional — only available when cloud sync is enabled.
  SyncOrchestrator({
    required LanSyncChannel lanChannel,
    required SyncManager syncManager,
    CloudRelayChannel? cloudChannel,
  }) : _lanChannel = lanChannel,
       _syncManager = syncManager,
       _cloudChannel = cloudChannel;

  /// Whether the LAN channel is currently active.
  bool get isLanActive => _lanChannel.isActive;

  /// Whether cloud sync is enabled.
  bool get isCloudEnabled => _cloudChannel != null;

  /// The concrete cloud channel instance, or `null` if cloud sync wasn't
  /// built into this app (`ENABLE_GOOGLE_DRIVE_SYNC` not set). Exposed so
  /// UI can operate on the same, stateful instance (auth session, etc.)
  /// rather than constructing a throwaway one.
  CloudRelayChannel? get cloudChannel => _cloudChannel;

  /// Unified stream of sync events from ALL channels.
  Stream<SyncEvent> get events => _eventController.stream;

  /// Sync problems not solved yet, newest first, for Settings → Sync's "To
  /// fix" list and the ochre dot (see [SyncProblemLog]). Read it again on
  /// each [events].
  List<SyncProblem> get problems => _problems.problems;

  /// Whether Wi-Fi or Google Drive sync is on, kept current by
  /// [initialize], [setLanSyncEnabled] and [setCloudSyncEnabled]: Home
  /// offers pull-to-sync only while it is true (2.6).
  final ValueNotifier<bool> exchangeOn = ValueNotifier(false);

  Future<void> _refreshExchangeOn() async {
    try {
      exchangeOn.value = await isLanSyncEnabled() || await isCloudSyncEnabled();
    } catch (e) {
      LoggerService.warning('Sync switches not read: $e', name: _tag);
    }
  }

  /// Initialize: start LAN automatically, cloud if opt-in.
  ///
  /// Starts the [SyncManager], then starts the LAN channel which
  /// automatically discovers peers and begins syncing.
  /// If a [CloudRelayChannel] is provided and enabled, starts it as well.
  Future<void> initialize() async {
    if (_initialized) {
      LoggerService.debug('Orchestrator already initialized', name: _tag);
      return;
    }

    LoggerService.info('Initializing sync orchestrator', name: _tag);

    // Start the sync manager first
    await _syncManager.start();

    // The history saved before this session (since 2.6: it used to start
    // empty after every restart).
    try {
      _history
        ..clear()
        ..addAll(await _syncManager.loadHistory());
    } catch (e) {
      LoggerService.warning('Sync history not read: $e', name: _tag);
    }

    // Merge event streams
    _managerEventSub = _syncManager.events.listen(_forwardEvent);
    _lanEventSub = _lanChannel.events.listen(_forwardEvent);

    // Start LAN channel — automatically discovers and syncs with peers
    // that have completed the QR pairing handshake — unless the user has
    // opted out via the settings toggle.
    try {
      final lanEnabled = await _lanChannel.isEnabled();
      if (lanEnabled) {
        await _lanChannel.start(
          onDelta: _handleDelta,
          isPeerAuthorized: _syncManager.isPeerPaired,
          onPairingRequest: handlePairingCompleted,
          canPair: isInviteOpen,
          onMessage: _onPeerMessage,
          onFile: serveFile,
        );
        LoggerService.info('LAN channel started', name: _tag);
      } else {
        LoggerService.info('LAN channel disabled — not starting', name: _tag);
      }
    } catch (e, st) {
      LoggerService.error(
        'Failed to start LAN channel',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }

    _initialized = true;

    // Google Drive, if the user turned it on: a cycle now, then periodic.
    await _startCloud();
    await _refreshExchangeOn();
    LoggerService.info('Sync orchestrator initialized', name: _tag);
  }

  /// Dispose: stop everything and release resources.
  Future<void> dispose() async {
    LoggerService.info('Disposing sync orchestrator', name: _tag);

    await _lanEventSub?.cancel();
    await _managerEventSub?.cancel();

    await _lanChannel.stop();
    _lanChannel.dispose();

    _cloudSoon?.cancel();
    if (_cloudChannel != null) {
      await _cloudChannel.stop();
    }

    await _syncManager.stop();
    _syncManager.dispose();

    _history.clear();
    for (final timer in _arrivingUntil.values) {
      timer.cancel();
    }
    _arrivingUntil.clear();
    _initialized = false;

    _eventController.close();
    LoggerService.info('Sync orchestrator disposed', name: _tag);
  }

  /// Trigger manual sync on a specific channel.
  ///
  /// Supported channel names: `"lan"`, `"cloud"`.
  /// Returns a [SyncResult] with the outcome.
  Future<SyncResult> triggerManualSync(String channelName) async {
    LoggerService.info(
      'Manual sync triggered on channel "$channelName"',
      name: _tag,
    );

    switch (channelName) {
      case 'lan':
        // Running: exchange with the phones already found, or look for
        // them again. The server keeps running, so an exchange another
        // phone has started isn't cut off.
        if (_lanChannel.isActive) {
          _lanQueue = _lanQueue.then(
            (_) => _runLanRequest(rediscover: !_lanChannel.hasKnownPeers),
          );
        } else {
          await _lanChannel.start(
            onDelta: _handleDelta,
            isPeerAuthorized: _syncManager.isPeerPaired,
            onPairingRequest: handlePairingCompleted,
            canPair: isInviteOpen,
            onMessage: _onPeerMessage,
            onFile: serveFile,
          );
        }
        // LAN sync is event-driven; return an empty result since the actual
        // sync happens asynchronously when peers are discovered.
        return SyncResult(
          applied: 0,
          skipped: 0,
          errors: 0,
          channel: 'lan',
          peerId: '',
          syncedAt: DateTime.fromMillisecondsSinceEpoch(
            SyncClock.nowMs(),
            isUtc: true,
          ),
        );

      case 'cloud':
        if (_cloudChannel == null) {
          LoggerService.warning(
            'Cloud channel not available for manual sync',
            name: _tag,
          );
          return SyncResult(
            applied: 0,
            skipped: 0,
            errors: 1,
            channel: 'cloud',
            peerId: '',
            syncedAt: DateTime.fromMillisecondsSinceEpoch(
              SyncClock.nowMs(),
              isUtc: true,
            ),
          );
        }
        return syncCloudNow();

      default:
        LoggerService.warning(
          'Unknown channel "$channelName" for manual sync',
          name: _tag,
        );
        return SyncResult(
          applied: 0,
          skipped: 0,
          errors: 1,
          channel: channelName,
          peerId: '',
          syncedAt: DateTime.fromMillisecondsSinceEpoch(
            SyncClock.nowMs(),
            isUtc: true,
          ),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Google Drive
  // ---------------------------------------------------------------------------

  /// Whether the user turned Google Drive sync on (false when it isn't built
  /// into this app).
  Future<bool> isCloudSyncEnabled() async =>
      await _cloudChannel?.isEnabled() ?? false;

  /// Turns Google Drive sync on (a cycle at once, then periodic) or off.
  Future<void> setCloudSyncEnabled(bool enabled) async {
    final cloud = _cloudChannel;
    if (cloud == null) return;
    await cloud.setEnabled(enabled);
    if (enabled) {
      await _startCloud();
    } else {
      _cloudSoon?.cancel();
      await cloud.stop();
      _problems.clearReason(SyncProblemReason.cloudUnreachable);
      // The groups' files after (#813), in the background: a cycle (and
      // "Sync now") doesn't wait for them.
      if (cloud.carriesFiles) unawaited(_cloudFiles(cloud));
    }
    await _refreshExchangeOn();
  }

  /// Exchanges with the paired phones on the same Wi-Fi after [delay]:
  /// shortly after a change here (so it reaches a phone that is already
  /// connected, without "Update now"), and — with [rediscover] — when the
  /// app comes back, looking for them again. Requests meanwhile share one
  /// exchange; does nothing while Wi-Fi sync is off. Without it, an
  /// exchange happened only when mDNS first found the other phone.
  void requestLanSync({
    Duration delay = const Duration(seconds: 3),
    bool rediscover = false,
  }) {
    if (!_initialized) return;
    _lanSoonRediscover |= rediscover;
    _lanSoon?.cancel();
    _lanSoon = Timer(delay, () {
      final again = _lanSoonRediscover;
      _lanSoonRediscover = false;
      _lanQueue = _lanQueue.then((_) => _runLanRequest(rediscover: again));
    });
  }

  Future<void> _runLanRequest({required bool rediscover}) async {
    try {
      if (!_lanChannel.isActive || !await _lanChannel.isEnabled()) return;
      if (rediscover) {
        LoggerService.debug('Looking for peers again', name: _tag);
        await _lanChannel.rediscover();
      } else {
        final peers = await _lanChannel.syncKnownPeers();
        LoggerService.debug('Synced with $peers known peer(s)', name: _tag);
      }
    } catch (e) {
      LoggerService.warning('Requested Wi-Fi sync failed: $e', name: _tag);
    }
  }

  /// Runs a Google Drive cycle after [delay], e.g. once the user has
  /// changed something; requests meanwhile share it, a sooner one brings it
  /// forward. Does nothing while Drive sync is off.
  void requestCloudSync({Duration delay = const Duration(seconds: 30)}) {
    if (_cloudChannel == null || !_initialized) return;
    final due = DateTime.now().add(delay);
    final pending = _cloudSoonAt;
    if ((_cloudSoon?.isActive ?? false) &&
        pending != null &&
        !due.isBefore(pending)) {
      return;
    }
    _cloudSoon?.cancel();
    _cloudSoonAt = due;
    _cloudSoon = Timer(delay, () async {
      _cloudSoonAt = null;
      if (await isCloudSyncEnabled()) unawaited(syncCloudNow());
    });
  }

  /// One Google Drive cycle: downloads the other devices' snapshots and
  /// applies them (Last Writer Wins, see [ConflictResolver]), then uploads
  /// this device's own, so it carries what was just merged. Returns what
  /// was applied from all of them and how many groups were sent.
  Future<SyncResult> syncCloudNow() =>
      _cloudRun ??= _runCloudCycle().whenComplete(() => _cloudRun = null);

  Future<void> _startCloud() async {
    final cloud = _cloudChannel;
    if (cloud == null) return;
    try {
      if (!await cloud.isEnabled()) {
        LoggerService.info('Cloud channel disabled — not starting', name: _tag);
        return;
      }
      await cloud.start(cycle: syncCloudNow);
      unawaited(syncCloudNow());
      LoggerService.info('Cloud channel started', name: _tag);
    } catch (e, st) {
      LoggerService.error(
        'Failed to start cloud channel',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<SyncResult> _runCloudCycle() async {
    final cloud = _cloudChannel;
    final channel = cloud?.channelName ?? 'cloud';
    DateTime now() =>
        DateTime.fromMillisecondsSinceEpoch(SyncClock.nowMs(), isUtc: true);
    if (cloud == null) {
      return SyncResult(
        applied: 0,
        skipped: 0,
        errors: 1,
        channel: channel,
        peerId: '',
        syncedAt: now(),
      );
    }

    final ownId = DeviceIdentity.instance.deviceId;
    var applied = 0, skipped = 0, errors = 0;
    final groupIds = <String>{};
    final problems = <SyncProblem>[];
    try {
      // A restart forgets the Google session: get it back without UI.
      if (cloud is CloudAccountChannel) {
        final account = cloud as CloudAccountChannel;
        if (account.signedInAccountEmail == null) {
          await account.restoreSession();
        }
      }

      final shards = await cloud.downloadAllShards();
      for (final raw in shards) {
        final Map<String, dynamic> delta;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Shard is not a JSON object');
          }
          delta = decoded;
        } on FormatException catch (e) {
          LoggerService.warning('Unreadable Drive shard: $e', name: _tag);
          errors++;
          continue;
        }
        final peerId = delta['device_id'];
        if (peerId is! String || peerId == ownId) continue;
        try {
          final result = await _syncManager.syncWithPeer(
            peerId,
            delta,
            channel,
            checkGrants: false,
          );
          applied += result.applied;
          skipped += result.skipped;
          errors += result.errors;
          groupIds.addAll(result.groupIds);
          problems.addAll(result.problems);
        } on NewerFormatException {
          // Already reported by SyncManager ("update Caravella").
          errors++;
        } on FormatException {
          errors++;
        }
      }

      final snapshot = await _syncManager.getCloudSnapshot();
      // The same groups as last time: nothing to upload. Compared by each
      // group's sync times (any change here moves them), since parts of
      // the JSON (the people's and categories' creation times) are new on
      // every read.
      final content = jsonEncode([
        for (final g in snapshot['groups'] as List)
          [(g as Map)['id'], g['_sync']],
        snapshot['deleted_groups'],
      ]);
      final upload = content != _lastCloudUpload;
      if (upload) {
        await cloud.uploadShard(ownId, jsonEncode(snapshot));
        _lastCloudUpload = content;
      } else {
        LoggerService.debug(
          'Drive snapshot unchanged — not uploaded',
          name: _tag,
        );
      }
      _problems.clearReason(SyncProblemReason.cloudUnreachable);

      final result = SyncResult(
        applied: applied,
        skipped: skipped,
        errors: errors,
        channel: channel,
        peerId: '',
        syncedAt: now(),
        sent: upload ? (snapshot['groups'] as List).length : 0,
        groupIds: groupIds,
        problems: problems,
      );
      LoggerService.info('Cloud cycle done: $result', name: _tag);
      return result;
    } catch (e, st) {
      LoggerService.error(
        'Cloud sync failed',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      _forwardEvent(
        SyncFailed(
          e.toString(),
          reason: SyncProblemReason.cloudUnreachable,
          peerId: channel,
          channel: channel,
        ),
      );
      return SyncResult(
        applied: applied,
        skipped: skipped,
        errors: errors + 1,
        channel: channel,
        peerId: '',
        syncedAt: now(),
        groupIds: groupIds,
      );
    }
  }

  /// The most a Drive cycle uploads of this phone's files (bytes): the
  /// rest goes in the next cycles.
  static const int cloudUploadBudget = 20 * 1024 * 1024;

  /// How long a file no group here uses stays on Drive: another device
  /// may have just uploaded it for a group this one hasn't got yet.
  static const Duration cloudFileGrace = Duration(days: 30);

  /// The files run in progress ([_cloudFiles]): one at a time.
  Future<void>? _cloudFilesRun;

  /// The groups' files on Google Drive (#813, phase 4), after a cycle:
  /// this phone's own files Drive hasn't got yet go up (at most
  /// [cloudUploadBudget] each time), the ones only placeholders here come
  /// down, and those no group here uses any more, uploaded more than
  /// [cloudFileGrace] ago, are dropped. Same rules as over Wi-Fi: no
  /// videos, nothing over 10 MB, photos smaller.
  @visibleForTesting
  Future<void> cloudFilesNow() async {
    final cloud = _cloudChannel;
    if (cloud == null || !cloud.carriesFiles) return;
    await _cloudFiles(cloud);
  }

  Future<void> _cloudFiles(CloudRelayChannel cloud) => _cloudFilesRun ??=
      _runCloudFiles(cloud).whenComplete(() => _cloudFilesRun = null);

  Future<void> _runCloudFiles(CloudRelayChannel cloud) async {
    try {
      final blobs = Map.of(await cloud.listBlobs());
      var budget = cloudUploadBudget;
      for (final MapEntry(key: sha, value: path)
          in (await _syncManager.ownFiles()).entries) {
        if (blobs.containsKey(sha)) continue;
        final bytes = await _syncManager.fileBytesToSend(path);
        if (bytes == null) continue;
        if (bytes.length > budget) break;
        await cloud.uploadBlob(sha, bytes);
        budget -= bytes.length;
        blobs[sha] = DateTime.now().toUtc();
      }
      final down = [
        for (final file in await filesToAsk(null))
          if (blobs.containsKey(file.sha256)) file,
      ];
      _markArriving(down.map((f) => f.sha256));
      try {
        for (final file in down) {
          final bytes = await cloud.downloadBlob(file.sha256);
          if (bytes == null || bytes.length > FileTransfer.maxBytes) {
            _doneArriving([file.sha256]);
            continue;
          }
          await fileArrived(file, bytes);
        }
      } finally {
        _doneArriving(down.map((f) => f.sha256));
      }
      final used = await _syncManager.usedFileHashes();
      final before = DateTime.now().toUtc().subtract(cloudFileGrace);
      for (final MapEntry(key: sha, value: at) in blobs.entries) {
        if (!used.contains(sha) && at.isBefore(before)) {
          await cloud.deleteBlob(sha);
        }
      }
    } catch (e, st) {
      LoggerService.warning('Drive files not synced: $e', name: _tag);
      LoggerService.debug('$st', name: _tag);
    }
  }

  /// Whether the user has LAN sync enabled (persisted preference).
  Future<bool> isLanSyncEnabled() => _lanChannel.isEnabled();

  /// Enable or disable LAN sync, persisting the choice and immediately
  /// starting or stopping the running channel to match.
  Future<void> setLanSyncEnabled(bool enabled) async {
    await _lanChannel.setEnabled(enabled);
    await _refreshExchangeOn();

    if (enabled) {
      if (_lanChannel.isActive) return;
      try {
        await _lanChannel.start(
          onDelta: _handleDelta,
          isPeerAuthorized: _syncManager.isPeerPaired,
          onPairingRequest: handlePairingCompleted,
          canPair: isInviteOpen,
          onMessage: _onPeerMessage,
          onFile: serveFile,
        );
        LoggerService.info('LAN channel started', name: _tag);
      } catch (e, st) {
        LoggerService.error(
          'Failed to start LAN channel',
          name: _tag,
          error: e,
          stackTrace: st,
        );
      }
    } else {
      if (!_lanChannel.isActive) return;
      await _lanChannel.stop();
      LoggerService.info('LAN channel stopped', name: _tag);
    }
  }

  /// Get last N sync history entries.
  ///
  /// Each entry is a map with keys: `channel`, `peerId`, `applied`,
  /// `skipped`, `errors`, `timestamp`, `groupIds`.
  ///
  /// When [groupId] is given, only entries whose `groupIds` contain it are
  /// returned — a single peer exchange can carry several groups at once, so
  /// this narrows the shared history down to the ones that touched that
  /// specific group.
  Future<List<Map<String, dynamic>>> getHistory({
    int limit = 20,
    String? groupId,
  }) async {
    final source = groupId == null
        ? _history
        : _history
              .where(
                (e) => (e['groupIds'] as List<String>? ?? const []).contains(
                  groupId,
                ),
              )
              .toList();

    if (source.length <= limit) return List.unmodifiable(source);
    return List.unmodifiable(source.take(limit));
  }

  // ---------------------------------------------------------------------------
  // QR pairing
  // ---------------------------------------------------------------------------

  /// Builds this device's own pairing payload to render as a QR code for
  /// another device to scan — sharing [groupId] (titled [groupTitle])
  /// specifically, not every synced group.
  ///
  /// Returns `null` if no local network address could be resolved (e.g. no
  /// Wi-Fi connection) — pairing requires both devices on the same LAN.
  Future<PairingPayload?> buildOwnPairingPayload({
    required String groupId,
    required String groupTitle,
  }) async {
    final host = await LocalNetworkInfo.resolveLocalIPv4();
    if (host == null) {
      LoggerService.warning(
        'Cannot build pairing payload — no local network address',
        name: _tag,
      );
      return null;
    }

    final identity = DeviceIdentity.instance;
    final payload = PairingPayload(
      deviceId: identity.deviceId,
      deviceName: identity.deviceName,
      platform: identity.platform.name,
      host: host,
      port: _lanChannel.port,
      createdAtMs: SyncClock.nowMs(),
      groupId: groupId,
      groupTitle: groupTitle,
    );
    openInvite(groupId);
    return payload;
  }

  /// Accepts pairing requests over Wi-Fi for [groupId] for [validFor] (a
  /// QR code's life): done by [buildOwnPairingPayload], so only while an
  /// invitation is shown. Before 2.5.1 any phone on the network that knew
  /// a group's id could pair for it, at any time.
  void openInvite(
    String groupId, {
    Duration validFor = const Duration(milliseconds: PairingPayload.validityMs),
  }) {
    _openInvites[groupId] = SyncClock.nowMs() + validFor.inMilliseconds;
  }

  /// The invitation for [groupId] is closed: pairing requests for it are
  /// refused again.
  void closeInvite(String groupId) => _openInvites.remove(groupId);

  /// Whether a pairing request for [groupId] is accepted now.
  bool isInviteOpen(String groupId) {
    final until = _openInvites[groupId];
    return until != null && SyncClock.nowMs() <= until;
  }

  /// Completes a pairing handshake with a device scanned from its QR code,
  /// granting it access to [PairingPayload.groupId] specifically. Returns
  /// `true` if both devices now trust each other for that group's sync.
  ///
  /// Returns `false` without attempting the handshake if [payload] is past
  /// its [PairingPayload.validityMs] window — a stale/expired code should
  /// not still be usable to pair.
  Future<bool> pairWithScannedPayload(PairingPayload payload) {
    if (payload.isExpired) {
      LoggerService.warning('Rejected pairing — QR code expired', name: _tag);
      return Future.value(false);
    }
    return _lanChannel.pairWithHost(
      payload.host,
      payload.port,
      groupId: payload.groupId,
    );
  }

  /// Returns all devices paired for LAN sync, most recently paired first.
  Future<List<PairedDevice>> getPairedDevices() =>
      _syncManager.getPairedDevices();

  /// Revokes a pairing entirely, removing [deviceId] from the trusted
  /// device list along with every group it was granted. Its key stays
  /// (`PeerKeyStore`): when it next sends a delta over Wi-Fi, the answer
  /// tells it it was forgotten, signed with that key, and it forgets this
  /// device too (see [PeerForgotThisDevice]).
  Future<void> removePairedDevice(String deviceId) async {
    final local = await _syncManager.removePairedDevice(deviceId);
    _problems.clearPeer(deviceId);
    if (local.isNotEmpty) _emit(GroupsNoLongerShared(local));
  }

  Future<void> _forgetPeerThatForgotUs(String deviceId) async {
    try {
      final devices = await _syncManager.getPairedDevices();
      final name = devices
          .where((d) => d.deviceId == deviceId)
          .firstOrNull
          ?.deviceName;
      if (name == null) return; // already forgotten here
      final local = await _syncManager.removePairedDevice(deviceId);
      _problems.clearPeer(deviceId);
      if (local.isNotEmpty) _emit(GroupsNoLongerShared(local));
      if (!_eventController.isClosed) {
        _eventController.add(
          PeerForgotThisDevice(
            deviceId: deviceId,
            deviceName: name.isEmpty ? deviceId : name,
          ),
        );
      }
    } catch (e, st) {
      LoggerService.error(
        'Failed to forget peer $deviceId',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  /// How [groupId]'s sync is doing: from the last exchange that carried it
  /// in this session (time and errors), else from the sync log (time only,
  /// so it survives a restart). A peer that can't be reached isn't an error
  /// here: the group just goes stale.
  Future<GroupSyncStatus> getGroupSyncStatus(
    String groupId, {
    DateTime? now,
  }) async {
    // The latest of the two: an exchange that brought nothing new for the
    // group is in the log, not among this session's entries for it.
    final recent = await getHistory(limit: 1, groupId: groupId);
    final logged = await _syncManager.getLastGroupSyncTime(groupId);
    var at = logged;
    var hadErrors = false;
    if (recent.isNotEmpty) {
      final entryAt = DateTime.parse(recent.first['timestamp'] as String);
      if (logged == null || !logged.isAfter(entryAt)) {
        at = entryAt;
        hadErrors = ((recent.first['errors'] as int?) ?? 0) > 0;
      }
    }
    return GroupSyncStatus.from(
      lastSyncAt: at,
      lastHadErrors: hadErrors,
      now: now ?? DateTime.now(),
    );
  }

  /// How sync with [deviceId] is doing: its last exchange (from this
  /// session's history, else the sync log) and the groups it's granted.
  Future<DeviceSyncInfo> getDeviceSyncInfo(String deviceId) async {
    final recent = _history.where((e) => e['peerId'] == deviceId).firstOrNull;
    final DateTime? at;
    final bool failed;
    if (recent != null) {
      at = DateTime.parse(recent['timestamp'] as String);
      failed =
          (recent['failed'] as bool? ?? false) ||
          ((recent['errors'] as int?) ?? 0) > 0;
    } else {
      at = await _syncManager.lastSyncTime(deviceId);
      failed = false;
    }
    return DeviceSyncInfo(
      lastSyncAt: at,
      lastFailed: failed,
      groupIds: await _syncManager.getGrantedGroupIds(deviceId),
    );
  }

  /// Returns the devices granted access to [groupId], most recently paired
  /// first.
  Future<List<PairedDevice>> getPairedDevicesForGroup(String groupId) =>
      _syncManager.getPairedDevicesForGroup(groupId);

  /// Revokes [deviceId]'s access to [groupId] specifically, leaving its
  /// other group grants (if any) and its overall pairing intact.
  ///
  /// The device is told at the next exchange (`revoked_groups`), asked for
  /// at once in case it's on the same Wi-Fi.
  Future<void> revokeGroupAccess(String deviceId, String groupId) async {
    final local = await _syncManager.revokeGroupAccess(deviceId, groupId);
    _problems.clearPeer(deviceId, groupId: groupId);
    if (local.isNotEmpty) _emit(GroupsNoLongerShared(local));
    requestLanSync(delay: Duration.zero);
  }

  // ---------------------------------------------------------------------------
  // Sharing another group with a paired device (#808)
  // ---------------------------------------------------------------------------

  /// Offers this phone sent and their state, this session: an answer is
  /// taken only for an offer made here (so a paired device can't grant
  /// itself a group nobody offered it).
  final Map<(String, String), GroupOfferState> _sentOffers = {};

  /// Where the offer of [groupId] to [deviceId] stands, null if none.
  GroupOfferState? sentOfferState(String deviceId, String groupId) =>
      _sentOffers[(deviceId, groupId)];

  /// Offers [group] to the paired device [deviceId], over Wi-Fi: it asks
  /// its user, and answers (see [acceptGroupOffer]). The grant here is
  /// made only when it accepts.
  Future<GroupOfferResult> offerGroup(
    String deviceId,
    ExpenseGroup group,
  ) async {
    final result = await _lanChannel.sendMessage(deviceId, {
      'type': 'group_offer',
      'group_id': group.id,
      'group_title': group.title,
      'device_name': DeviceIdentity.instance.deviceName,
      'people': group.participants.length,
      'expenses': group.expenses.length,
    });
    if (result == PeerMessageResult.delivered) {
      _sentOffers[(deviceId, group.id)] = GroupOfferState.pending;
      _emit(const GroupOffersChanged());
    }
    LoggerService.info(
      'Offered group ${group.id} to $deviceId: ${result.name}',
      name: _tag,
    );
    return _offerResult(result);
  }

  /// The offers paired devices made to this one, waiting for an answer.
  Future<List<GroupOffer>> getGroupOffers() => _syncManager.getGroupOffers();

  /// Accepts [offer]: this phone grants the group to its device, tells it,
  /// and it starts an exchange that brings the group. When the answer
  /// doesn't get through the grant is taken back and the offer stays.
  Future<GroupOfferResult> acceptGroupOffer(GroupOffer offer) async {
    await _syncManager.grantGroupAccess(offer.deviceId, offer.groupId);
    final result = await _lanChannel.sendMessage(offer.deviceId, {
      'type': 'group_offer_reply',
      'group_id': offer.groupId,
      'accepted': true,
    });
    if (result == PeerMessageResult.delivered) {
      await _syncManager.deleteGroupOffer(offer.deviceId, offer.groupId);
      // Accepted: a copy here that went local is shared again (#895).
      await _syncManager.shareAgain(offer.groupId);
    } else {
      await _syncManager.removeGrant(offer.deviceId, offer.groupId);
    }
    _emit(const GroupOffersChanged());
    return _offerResult(result);
  }

  /// Declines [offer]: it goes from here, and its device is told when it
  /// can be.
  Future<void> declineGroupOffer(GroupOffer offer) async {
    await _syncManager.deleteGroupOffer(offer.deviceId, offer.groupId);
    _emit(const GroupOffersChanged());
    await _lanChannel.sendMessage(offer.deviceId, {
      'type': 'group_offer_reply',
      'group_id': offer.groupId,
      'accepted': false,
    });
  }

  /// A paired device's message ([LanSyncChannel.sendMessage]).
  Future<bool> _onPeerMessage(
    String peerId,
    Map<String, dynamic> message,
  ) async {
    final groupId = message['group_id'];
    if (groupId is! String) return false;
    switch (message['type']) {
      case 'group_offer':
        final title = message['group_title'];
        if (title is! String) return false;
        final offer = GroupOffer(
          deviceId: peerId,
          deviceName: message['device_name'] as String?,
          groupId: groupId,
          groupTitle: title,
          people: message['people'] as int? ?? 0,
          expenses: message['expenses'] as int? ?? 0,
          receivedAt: DateTime.fromMillisecondsSinceEpoch(
            SyncClock.nowMs(),
            isUtc: true,
          ),
        );
        await _syncManager.saveGroupOffer(offer);
        _emit(GroupOffersChanged(received: offer));
        return true;
      case 'group_offer_reply':
        final key = (peerId, groupId);
        if (_sentOffers[key] != GroupOfferState.pending) return false;
        if (message['accepted'] == true) {
          _sentOffers.remove(key);
          await _syncManager.grantGroupAccess(peerId, groupId);
          unawaited(_lanChannel.syncPeer(peerId));
        } else {
          _sentOffers[key] = GroupOfferState.declined;
        }
        _emit(const GroupOffersChanged());
        return true;
      default:
        return false;
    }
  }

  static GroupOfferResult _offerResult(PeerMessageResult result) =>
      switch (result) {
        PeerMessageResult.delivered => GroupOfferResult.delivered,
        PeerMessageResult.unreachable => GroupOfferResult.unreachable,
        PeerMessageResult.unsupported => GroupOfferResult.unsupported,
        PeerMessageResult.refused => GroupOfferResult.refused,
      };

  void _emit(SyncEvent event) {
    if (!_eventController.isClosed) _eventController.add(event);
  }

  /// Invoked when a pairing handshake completes on any transport (LAN or
  /// Bluetooth, from either side): persists the peer's identity and grants
  /// it access to the specific group the handshake was for. The transport
  /// itself already derived and stored the shared encryption key.
  ///
  /// Public so a [BluetoothSyncChannel] — constructed per pairing session
  /// by the UI, outside this class — can wire its own handshake completion
  /// into the same pipeline LAN pairing uses internally.
  ///
  /// [channel] (`"lan"` or `"bluetooth"`) is passed on in the [PeerPaired]
  /// event this emits.
  Future<void> handlePairingCompleted(
    String deviceId,
    String deviceName,
    String platform,
    String groupId, {
    String channel = 'lan',
  }) async {
    await _syncManager.registerPairedDevice(deviceId, deviceName, platform);
    await _syncManager.grantGroupAccess(deviceId, groupId);
    // Paired for it: shared, though it went local before (#895).
    await _syncManager.shareAgain(groupId);
    _forwardEvent(
      PeerPaired(
        deviceId: deviceId,
        deviceName: deviceName,
        groupId: groupId,
        channel: channel,
      ),
    );
  }

  /// Handle an incoming delta from any transport (LAN, Bluetooth, ...),
  /// routing it through [SyncManager] and returning the outgoing delta for
  /// [peerId].
  ///
  /// Exposed publicly so that transports owned outside this class — e.g. a
  /// [BluetoothSyncChannel] created per pairing session by the UI — can
  /// share the same sync pipeline as the LAN channel.
  ///
  /// [channel] is the one the exchange is recorded under: Bluetooth unless
  /// told otherwise (before 2.5.1 these were recorded as Wi-Fi).
  Future<Map<String, dynamic>> handleIncomingDelta(
    Map<String, dynamic> remoteDelta,
    String peerId, {
    String channel = 'bluetooth',
  }) => _handleDelta(remoteDelta, peerId, channel: channel);

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  /// Handle an incoming delta by routing it through [SyncManager], and
  /// return our outgoing delta for [peerId].
  ///
  /// The outgoing delta is built first: applying [remoteDelta] records the
  /// sync with [peerId], and a delta built after it would only hold changes
  /// made since then, so the ones this device made before the exchange
  /// (deletions included) would never reach the peer.
  ///
  /// [sent] is given by the device that started the exchange, applying the
  /// answer: it already sent its delta (that many changes), so none is
  /// built. The [SyncCompleted] the [SyncManager] emits goes in the history
  /// once (it used to be recorded here too).
  Future<Map<String, dynamic>> _handleDelta(
    Map<String, dynamic> remoteDelta,
    String peerId, {
    String channel = 'lan',
    int? sent,
  }) async {
    final outgoing = sent == null
        ? await _outgoingDelta(peerId)
        : <String, dynamic>{};
    // Built to send first (this phone starts the exchange): kept to note it
    // delivered once the answer comes back.
    if (remoteDelta.isEmpty && sent == null) {
      _built[peerId] = (outgoing, SyncClock.nowMs());
    }
    if (remoteDelta.isNotEmpty) {
      // Once this one is applied, the delta this phone sent (it started
      // the exchange) or is answering with has reached the peer.
      final started = _built.remove(peerId);
      final delivered = switch (started) {
        (final delta, final at)
            when sent != null || SyncClock.nowMs() - at < 120000 =>
          delta,
        _ => outgoing,
      };
      try {
        await _syncManager.syncWithPeer(
          peerId,
          remoteDelta,
          channel,
          sent: sent ?? BluetoothUpdate.countChanges(outgoing),
          delivered: delivered,
        );
      } catch (e, st) {
        LoggerService.error(
          'Error processing LAN delta from $peerId',
          name: _tag,
          error: e,
          stackTrace: st,
        );
      }
    }
    return outgoing;
  }

  Future<Map<String, dynamic>> _outgoingDelta(String peerId) async {
    try {
      return await _syncManager.getOutgoingDelta(peerId);
    } catch (e, st) {
      LoggerService.error(
        'Error building outgoing delta for $peerId',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      return <String, dynamic>{};
    }
  }

  void _forwardEvent(SyncEvent event) {
    // The other phone forgot this one: forget it here too, then tell the
    // listeners, with the name it had.
    if (event is PeerForgotThisDevice && event.deviceName.isEmpty) {
      unawaited(_forgetPeerThatForgotUs(event.deviceId));
      return;
    }
    // Record first, so listeners reading history or [problems] on the
    // event see it.
    if (event is SyncCompleted) {
      _recordHistory(event.result);
      // After each Wi-Fi exchange, the files its groups miss (#813).
      if (event.result.channel == 'lan') {
        unawaited(fetchFilesFrom(event.result.peerId));
      }
    }
    // A failed exchange goes in the history too, with its reason.
    if (event is SyncFailed && !event.unreachable) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        SyncClock.nowMs(),
        isUtc: true,
      );
      final channel = event.channel ?? '';
      final peerId = event.peerId ?? '';
      _recordHistory(
        SyncResult(
          applied: 0,
          skipped: 0,
          errors: 1,
          channel: channel,
          peerId: peerId,
          syncedAt: at,
          problems: [
            SyncProblem(
              reason: event.reason,
              channel: channel,
              peerId: peerId,
              at: at,
            ),
          ],
        ),
        failed: true,
      );
    }

    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Asks [peerId] for the files the groups shared with it have here only
  /// as placeholders (#813, phase 2), one at a time in the background. A
  /// file this phone has a copy of takes its place without asking; one
  /// [peerId] doesn't have (a third phone's) waits for an exchange with
  /// that phone. Each one that arrives is announced ([FilesArrived]).
  @visibleForTesting
  Future<void> fetchFilesFrom(String peerId) async {
    if (_noFiles.contains(peerId) || !_fetchingFiles.add(peerId)) return;
    final queued = <String>[];
    try {
      final files = await filesToAsk(peerId);
      queued.addAll(files.map((f) => f.sha256));
      _markArriving(queued);
      for (final file in files) {
        switch (await _lanChannel.fetchFile(peerId, file.sha256)) {
          case FileFetched(:final bytes):
            await fileArrived(file, bytes);
          case FileNotThere():
            _doneArriving([file.sha256]);
            continue;
          case FileUnsupported():
            _noFiles.add(peerId);
            return;
          case FileUnreachable():
            return;
        }
      }
    } catch (e, st) {
      LoggerService.error(
        'Files from $peerId not fetched',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    } finally {
      _fetchingFiles.remove(peerId);
      _doneArriving(queued);
    }
  }

  /// The content hashes of the files arriving now (#813): asked for over
  /// Wi-Fi or Bluetooth, or coming down from Google Drive. Their rows say
  /// "arriving…" until they arrive or the attempt ends.
  final ValueNotifier<Set<String>> arrivingFiles = ValueNotifier(const {});

  /// When each arriving file stops counting as arriving, whatever happens:
  /// a Bluetooth round says nothing when it ends.
  final Map<String, Timer> _arrivingUntil = {};

  /// How long a file counts as arriving at most.
  static const Duration arrivingFor = Duration(minutes: 2);

  void _markArriving(Iterable<String> hashes) {
    for (final sha in hashes) {
      _arrivingUntil[sha]?.cancel();
      _arrivingUntil[sha] = Timer(arrivingFor, () => _doneArriving([sha]));
    }
    _publishArriving();
  }

  void _doneArriving(Iterable<String> hashes) {
    for (final sha in hashes) {
      _arrivingUntil.remove(sha)?.cancel();
    }
    _publishArriving();
  }

  void _publishArriving() {
    final now = _arrivingUntil.keys.toSet();
    if (!setEquals(now, arrivingFiles.value)) arrivingFiles.value = now;
  }

  /// The files to ask [peerId] for (#813): the placeholders of the groups
  /// shared with it (every group for Google Drive, [peerId] null), less
  /// those this phone has a copy of, which take their place now; with
  /// [photosOnly] (Bluetooth), photos only. With [arriving] (Bluetooth,
  /// which asks for them right away) they count as arriving.
  Future<List<WantedFile>> filesToAsk(
    String? peerId, {
    bool photosOnly = false,
    bool arriving = false,
  }) async {
    final ask = <WantedFile>[];
    for (final file in await _syncManager.wantedFiles(peerId)) {
      if (photosOnly && !FileTransfer.isPhoto(file.name)) continue;
      final placed = await _syncManager.placeOwnCopy(file);
      if (placed == null) {
        ask.add(file);
      } else if (placed.isNotEmpty) {
        _forwardEvent(FilesArrived(placed));
      }
    }
    if (arriving) _markArriving(ask.map((f) => f.sha256));
    return ask;
  }

  /// The file [sha256] for [peerId], which asks for it over Wi-Fi, or null
  /// (see [FileTransfer.serve]).
  Future<Uint8List?> serveFile(String peerId, String sha256) =>
      _syncManager.serveFile(peerId, sha256);

  /// The photo [sha256] for [peerId], which asks for it over Bluetooth, or
  /// null: only photos go that way.
  Future<Uint8List?> servePhoto(String peerId, String sha256) =>
      _syncManager.serveFile(peerId, sha256, photosOnly: true);

  /// Saves [bytes], the file [file] stands for, in place of its
  /// placeholders, and announces it ([FilesArrived]).
  Future<void> fileArrived(WantedFile file, List<int> bytes) async {
    try {
      final changed = await _syncManager.storeFile(file, bytes);
      if (changed.isNotEmpty) _forwardEvent(FilesArrived(changed));
    } finally {
      _doneArriving([file.sha256]);
    }
  }

  void _recordHistory(SyncResult result, {bool failed = false}) {
    _history.insert(0, {
      'failed': failed,
      'channel': result.channel,
      'peerId': result.peerId,
      'applied': result.applied,
      'skipped': result.skipped,
      'sent': result.sent,
      'errors': result.errors,
      'timestamp': result.syncedAt.toIso8601String(),
      'groupIds': result.groupIds.toList(),
      'peerName': result.peerName,
      'problems': result.problems,
    });
    _problems.noteResult(result);
    unawaited(
      _syncManager.recordHistory(_history.first).catchError((Object e) {
        LoggerService.warning('Sync history not saved: $e', name: _tag);
      }),
    );

    // Cap history at 100 entries
    const maxHistory = 100;
    if (_history.length > maxHistory) {
      _history.removeRange(maxHistory, _history.length);
    }
  }
}
