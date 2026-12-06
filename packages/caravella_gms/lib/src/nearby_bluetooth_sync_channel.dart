import 'dart:async';
import 'dart:convert';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/sync/crypto/device_key_manager.dart';
import 'package:caravella_core/sync/crypto/peer_key_store.dart';
import 'package:caravella_core/sync/crypto/sync_envelope.dart';
import 'package:caravella_core/sync/device_identity.dart';
import 'package:caravella_core/sync/file_transfer.dart';
import 'package:caravella_core/sync/models/sync_result.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';
import 'package:caravella_core/sync/channels/bluetooth_sync_channel.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

/// Largest bytes payload Nearby Connections sends
/// (`ConnectionsClient.MAX_BYTES_DATA_SIZE`, 32 KB): a bigger message goes
/// out in chunks, each of which must fit in it too.
@visibleForTesting
const int maxNearbyBytesPayload = 32 * 1024;

/// Characters of base64 data per chunk: the payload limit minus room for
/// the chunk's JSON wrapper (`{"index":…,"total":…,"data":"…"}`).
const int _maxChunkSize = maxNearbyBytesPayload - 256;

/// Defensive cap on the number of chunks a single reassembly may buffer
/// (~128 MB at [_maxChunkSize] each) — guards against a malformed or
/// malicious `total` value causing unbounded buffering while waiting for
/// [_chunkReassemblyTimeout] to kick in.
const int _maxChunkCount = 4096;

/// How long a partial chunk reassembly may sit in [BluetoothSyncChannel]
/// before being dropped, e.g. because the sending peer disconnected
/// mid-transfer without the transport surfacing `onDisconnected`.
const Duration _chunkReassemblyTimeout = Duration(seconds: 30);

/// How long [BluetoothSyncChannel.syncWithPeer] waits for the peer's
/// `hello_ack` before giving up.
const Duration _handshakeTimeout = Duration(seconds: 15);

/// How long [BluetoothSyncChannel.syncWithPeer] waits for the connection
/// to the peer to be established before giving up.
const Duration _connectTimeout = Duration(seconds: 20);

/// How long [BluetoothSyncChannel.syncWithPeer] waits for the peer's sync
/// response before giving up.
const Duration _syncResponseTimeout = Duration(seconds: 30);

/// How long each phone asks the other for photos after an exchange (#813,
/// phase 3), the connection held open meanwhile: the screen waits for it,
/// and what doesn't arrive in time comes the next time, or over Wi-Fi.
@visibleForTesting
const Duration filesBudget = Duration(seconds: 60);

/// How long a photo asked for may take to arrive.
const Duration _fileAnswerTimeout = Duration(seconds: 30);

/// What `hello` and `hello_ack` say since 2.6: this phone asks for and gives
/// photos after the exchange. A phone without it (2.5) is never sent the
/// messages it wouldn't know (it would read them as a sync).
const int _filesVersion = 1;

/// The runtime permissions Nearby Connections needs on Android [sdkInt].
///
/// Location is required to discover nearby devices on every version (a
/// Galaxy S25 on Android 17 fails with `MISSING_PERMISSION_ACCESS_COARSE_
/// LOCATION` without it). The Bluetooth scan/connect/advertise permissions
/// exist from Android 12 (API 31), nearby Wi-Fi devices from Android 13
/// (API 33): asking for one on an older version always reports it denied,
/// which used to block Bluetooth sync entirely on Android 12 (a Pixel 3).
@visibleForTesting
List<Permission> nearbyPermissionsFor(int sdkInt) => [
  Permission.location,
  if (sdkInt >= 31) ...[
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.bluetoothAdvertise,
  ],
  if (sdkInt >= 33) Permission.nearbyWifiDevices,
];

// ---------------------------------------------------------------------------
// Chunk envelope
// ---------------------------------------------------------------------------

/// Header for chunked payloads sent over Nearby Connections.
class _ChunkHeader {
  final int index;
  final int total;
  final String data;

  const _ChunkHeader({
    required this.index,
    required this.total,
    required this.data,
  });

  Map<String, dynamic> toJson() => {
    'index': index,
    'total': total,
    'data': data,
  };

  factory _ChunkHeader.fromJson(Map<String, dynamic> json) => _ChunkHeader(
    index: json['index'] as int,
    total: json['total'] as int,
    data: json['data'] as String,
  );
}

// ---------------------------------------------------------------------------
// BluetoothSyncChannel
// ---------------------------------------------------------------------------

/// [BluetoothSyncChannel] backed by Google Nearby Connections.
///
/// This channel is **manual** — only activated explicitly by the user.
/// It uses the Google Nearby Connections API for peer-to-peer communication.
///
/// **Trust & encryption:** the first message on any new connection is always
/// an unencrypted `hello`/`hello_ack` handshake exchanging X25519 public
/// keys (see [DeviceKeyManager]) and the group being shared — only after
/// that does either side accept `sync` messages, which are encrypted with
/// the resulting shared key (see [SyncEnvelope]). A connection that never
/// completes the handshake has no key on file and its `sync` messages are
/// rejected — this replaces the previous behavior of auto-accepting and
/// syncing with any nearby device advertising the same service ID.
///
/// **Chunking:** If the payload exceeds 32 KB, it is split into chunks with
/// a header `{index, total, data: base64}`. Chunks are reassembled on receive.
class NearbyBluetoothSyncChannel implements BluetoothSyncChannel {
  static const String _tag = 'sync.channel.bluetooth';
  static const String _channel = 'nearby';

  /// Service ID used for Nearby Connections.
  static const String serviceId = 'com.caravella.expensesync';

  final StreamController<BluetoothPeerEvent> _eventController =
      StreamController<BluetoothPeerEvent>.broadcast();

  /// Creates the channel. [nearby] and [requestPermissions] replace the
  /// Nearby Connections plugin and the Android permission request in tests.
  NearbyBluetoothSyncChannel({
    @visibleForTesting Nearby? nearby,
    @visibleForTesting Future<bool> Function()? requestPermissions,
  }) : _nearby = nearby ?? Nearby(),
       _requestPermissions = requestPermissions;

  final Nearby _nearby;
  final Future<bool> Function()? _requestPermissions;

  /// Buffers for reassembling chunked payloads, keyed by endpoint ID.
  final Map<String, List<_ChunkHeader>> _chunkBuffers = {};

  /// Per-endpoint timer that drops an incomplete [_chunkBuffers] entry after
  /// [_chunkReassemblyTimeout] — guards against a peer that disconnects
  /// mid-transfer without the transport ever calling [_onDisconnected].
  final Map<String, Timer> _chunkBufferTimers = {};

  /// Completers for pending sync responses, keyed by endpoint ID.
  final Map<String, Completer<Map<String, dynamic>>> _pendingResponses = {};

  /// Completers for a photo asked for (`file`), keyed by endpoint ID.
  final Map<String, Completer<Map<String, dynamic>>> _fileAnswers = {};

  /// Completers for the other phone's turn to ask for photos
  /// (`files_turn`), and for its end (`files_done`), keyed by endpoint ID.
  final Map<String, Completer<void>> _filesTurn = {};
  final Map<String, Completer<void>> _filesDone = {};

  /// Endpoints whose `hello` said they exchange photos (see [_filesVersion]).
  final Set<String> _filesPeers = {};

  /// Completers for a pending `hello_ack`, keyed by endpoint ID.
  final Map<String, Completer<Map<String, dynamic>>> _handshakeCompleters = {};

  /// Completers for a connection this device requested, completed by
  /// [_onConnectionResult], keyed by endpoint ID.
  final Map<String, Completer<void>> _connectCompleters = {};

  /// Endpoints with an established connection (CONNECTED, not yet
  /// disconnected).
  final Set<String> _connected = {};

  bool _advertising = false;
  bool _discovering = false;

  /// The group this device is currently advertising to share, and its
  /// title — set by [startAdvertising], used when responding to an
  /// incoming `hello` to know which group to grant.
  String? _advertisingGroupId;
  String _advertisingGroupTitle = '';

  /// Set by [startUpdate]: the only device this channel talks to, and only
  /// over the key already on file for it (no pairing, no group grants).
  String? _updateTargetId;

  /// Callback for processing received deltas. Set before initiating sync.
  @override
  Future<Map<String, dynamic>> Function(
    Map<String, dynamic> remoteDelta,
    String peerId,
  )?
  onDelta;

  /// Callback invoked when a pairing handshake completes. Should persist
  /// the peer and grant it access to the group involved.
  @override
  BluetoothPairingCallback? onPairingRequest;

  @override
  Future<List<WantedFile>> Function(String peerId)? filesToAsk;

  @override
  Future<Uint8List?> Function(String peerId, String sha256)? onFileRequest;

  @override
  Future<void> Function(WantedFile file, List<int> bytes)? onFileArrived;

  /// Stream of Bluetooth peer events.
  @override
  Stream<BluetoothPeerEvent> get events => _eventController.stream;

  /// Whether currently advertising.
  @override
  bool get isAdvertising => _advertising;

  /// Whether currently discovering.
  @override
  bool get isDiscovering => _discovering;

  /// Requests the Android runtime permissions required for Nearby
  /// Connections — see [nearbyPermissionsFor] for which ones, by Android
  /// version.
  ///
  /// These are declared in the manifest via the `nearby_connections` and
  /// `permission_handler` plugins, but — being dangerous permissions on
  /// modern Android — still need to be requested at runtime; the
  /// `nearby_connections` plugin does not do this itself.
  @override
  Future<bool> requestPermissions() async {
    if (_requestPermissions != null) return _requestPermissions();
    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    final statuses = await nearbyPermissionsFor(sdkInt).request();

    final allGranted = statuses.values.every((status) => status.isGranted);
    if (!allGranted) {
      LoggerService.warning(
        'Bluetooth sync permissions not fully granted (API $sdkInt): '
        '$statuses',
        name: _tag,
      );
    } else if (!await Permission.location.serviceStatus.isEnabled) {
      // Nearby needs location services on to find the other phone; without
      // them discovery may find nothing, or devices may disconnect.
      LoggerService.warning(
        'Location services are off: Bluetooth discovery may not work',
        name: _tag,
      );
    }
    return allGranted;
  }

  /// Start advertising this device for nearby connections, offering to
  /// share [groupId] (titled [groupTitle]) with whoever connects.
  ///
  /// Throws [BluetoothPermissionDeniedException] if the required runtime
  /// permissions are not granted.
  @override
  Future<void> startAdvertising({
    required String groupId,
    String groupTitle = '',
  }) async {
    if (_advertising) {
      LoggerService.debug('Already advertising — skipping', name: _tag);
      return;
    }

    if (!await requestPermissions()) {
      throw const BluetoothPermissionDeniedException();
    }

    _advertisingGroupId = groupId;
    _advertisingGroupTitle = groupTitle;

    await _advertise(
      BluetoothEndpointName.encode(
        DeviceIdentity.instance.deviceName,
        groupTitle,
      ),
      'group=$groupId',
    );
  }

  /// Starts Nearby advertising under [endpointName] and records the result
  /// in [_advertising]; failures are logged, not thrown.
  Future<void> _advertise(String endpointName, String what) async {
    try {
      final started = await _nearby.startAdvertising(
        endpointName,
        Strategy.P2P_CLUSTER,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: serviceId,
      );

      if (started) {
        _advertising = true;
        LoggerService.info('Started advertising for $what', name: _tag);
      } else {
        LoggerService.warning('Advertising failed to start', name: _tag);
      }
    } catch (e, st) {
      LoggerService.error(
        'Failed to start advertising',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Advertises and discovers at once for an update with the paired device
  /// [targetDeviceId]; see [BluetoothSyncChannel.startUpdate].
  ///
  /// The advertisement carries our device ID ([BluetoothEndpointName
  /// .encodeUpdate]) so the other phone can tell whose it is. Throws a
  /// [StateError] when neither could start.
  @override
  Future<void> startUpdate({required String targetDeviceId}) async {
    if (!await requestPermissions()) {
      throw const BluetoothPermissionDeniedException();
    }

    _updateTargetId = targetDeviceId;
    final identity = DeviceIdentity.instance;
    LoggerService.info('Starting update with $targetDeviceId', name: _tag);

    if (!_advertising) {
      await _advertise(
        BluetoothEndpointName.encodeUpdate(
          identity.deviceName,
          identity.deviceId,
        ),
        'update with $targetDeviceId',
      );
    }
    if (!_discovering) await _discover();
    if (!_advertising && !_discovering) {
      _updateTargetId = null;
      throw StateError('Neither advertising nor discovery could start');
    }
  }

  /// Start discovering nearby devices.
  ///
  /// Throws [BluetoothPermissionDeniedException] if the required runtime
  /// permissions are not granted.
  @override
  Future<void> startDiscovery() async {
    if (_discovering) {
      LoggerService.debug('Already discovering — skipping', name: _tag);
      return;
    }

    if (!await requestPermissions()) {
      throw const BluetoothPermissionDeniedException();
    }

    await _discover();
  }

  /// Starts Nearby discovery and records the result in [_discovering];
  /// failures are logged, not thrown.
  Future<void> _discover() async {
    try {
      final started = await _nearby.startDiscovery(
        DeviceIdentity.instance.deviceName,
        Strategy.P2P_CLUSTER,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: serviceId,
      );

      if (started) {
        _discovering = true;
        LoggerService.info('Started discovery', name: _tag);
      } else {
        LoggerService.warning('Discovery failed to start', name: _tag);
      }
    } catch (e, st) {
      LoggerService.error(
        'Failed to start discovery',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Stop all advertising and discovery.
  @override
  Future<void> stopAll() async {
    _updateTargetId = null;
    try {
      if (_advertising) {
        await _nearby.stopAdvertising();
        _advertising = false;
        _advertisingGroupId = null;
        _advertisingGroupTitle = '';
        LoggerService.info('Stopped advertising', name: _tag);
      }
      if (_discovering) {
        await _nearby.stopDiscovery();
        _discovering = false;
        LoggerService.info('Stopped discovery', name: _tag);
      }
      _chunkBuffers.clear();
      for (final timer in _chunkBufferTimers.values) {
        timer.cancel();
      }
      _chunkBufferTimers.clear();
      for (final completer in _pendingResponses.values) {
        if (!completer.isCompleted) {
          completer.complete(<String, dynamic>{});
        }
      }
      _pendingResponses.clear();
      for (final completer in _handshakeCompleters.values) {
        if (!completer.isCompleted) {
          completer.complete(<String, dynamic>{});
        }
      }
      _handshakeCompleters.clear();
      for (final completer in _fileAnswers.values) {
        _complete(completer, <String, dynamic>{});
      }
      _fileAnswers.clear();
      for (final completer in [..._filesTurn.values, ..._filesDone.values]) {
        _complete(completer, null);
      }
      _filesTurn.clear();
      _filesDone.clear();
    } catch (e, st) {
      LoggerService.error(
        'Error stopping Bluetooth channel',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Sync with a specific peer by endpoint ID.
  ///
  /// Connects, performs the `hello`/`hello_ack` key-exchange handshake,
  /// then exchanges encrypted deltas, and disconnects.
  @override
  Future<SyncResult> syncWithPeer(String endpointId) async {
    _eventController.add(const BtSyncStarted());
    // In an update only the already-paired target is served, with its key.
    final updateTarget = _updateTargetId;

    try {
      final identity = DeviceIdentity.instance;

      await _connect(endpointId, identity.deviceName);

      // 1. Handshake: exchange public keys, learn & grant the shared group.
      final myPublicKey = await DeviceKeyManager.publicKeyBase64();
      final handshakeCompleter = Completer<Map<String, dynamic>>();
      _handshakeCompleters[endpointId] = handshakeCompleter;

      await _sendPayload(
        endpointId,
        jsonEncode({
          'type': 'hello',
          'device_id': identity.deviceId,
          'device_name': identity.deviceName,
          'platform': identity.platform.name,
          'public_key': myPublicKey,
          if (updateTarget != null) 'mode': 'update',
          'files': _filesVersion,
        }),
      );

      final ack = await handshakeCompleter.future.timeout(
        _handshakeTimeout,
        onTimeout: () {
          LoggerService.warning(
            'Timeout waiting for handshake ack from $endpointId',
            name: _tag,
          );
          _handshakeCompleters.remove(endpointId);
          return <String, dynamic>{};
        },
      );

      final remoteDeviceId = ack['device_id'] as String?;
      final remoteDeviceName =
          ack['device_name'] as String? ?? 'Unknown device';
      final remotePlatform = ack['platform'] as String? ?? 'unknown';
      final remotePublicKey = ack['public_key'] as String?;
      final groupId = ack['group_id'] as String?;

      if (remoteDeviceId == null ||
          remotePublicKey == null ||
          (updateTarget == null && groupId == null)) {
        throw StateError('Bluetooth pairing handshake failed or timed out');
      }
      if (updateTarget != null &&
          !await _isPairedUpdatePeer(remoteDeviceId, remotePublicKey)) {
        throw StateError('Update handshake answered by an unexpected device');
      }

      final sharedKey = await DeviceKeyManager.deriveSharedKey(remotePublicKey);
      if (updateTarget == null) {
        await PeerKeyStore.save(remoteDeviceId, sharedKey);
        await onPairingRequest?.call(
          remoteDeviceId,
          remoteDeviceName,
          remotePlatform,
          groupId!,
        );
      }

      // 2. Build our outgoing delta via the callback, then encrypt it.
      final localDelta = onDelta != null
          ? await onDelta!(<String, dynamic>{}, remoteDeviceId)
          : <String, dynamic>{};
      final envelope = await SyncEnvelope.encrypt(sharedKey, localDelta);
      final sentCount = BluetoothUpdate.countChanges(localDelta);

      // Register the completer before sending so a fast peer response can
      // never race ahead of us — otherwise it would be misread as a new
      // incoming sync request instead of our awaited reply.
      final completer = Completer<Map<String, dynamic>>();
      _pendingResponses[endpointId] = completer;

      await _sendPayload(
        endpointId,
        jsonEncode({
          'type': 'sync',
          'device_id': identity.deviceId,
          'envelope': envelope,
        }),
      );

      // No answer is a failed sync, not an empty one: the peer may never
      // have received our delta.
      final responseJson = await completer.future.timeout(
        _syncResponseTimeout,
        onTimeout: () {
          _pendingResponses.remove(endpointId);
          throw TimeoutException(
            'No sync response from $endpointId',
            _syncResponseTimeout,
          );
        },
      );

      final responseEnvelope = responseJson['envelope'] as String?;
      final remoteDelta = responseEnvelope == null
          ? <String, dynamic>{}
          : await SyncEnvelope.decrypt(sharedKey, responseEnvelope);

      // Process received delta
      if (onDelta != null && remoteDelta.isNotEmpty) {
        await onDelta!(remoteDelta, remoteDeviceId);
      }

      // Then the photos each phone misses (#813), this one first.
      if (ack['files'] == _filesVersion) {
        await _photosFirst(endpointId, remoteDeviceId);
      }

      // Disconnect
      _connected.remove(endpointId);
      await _nearby.disconnectFromEndpoint(endpointId);

      final result = SyncResult(
        applied: updateTarget != null
            ? BluetoothUpdate.countChanges(remoteDelta)
            : remoteDelta.length,
        sent: updateTarget != null ? sentCount : 0,
        skipped: 0,
        errors: 0,
        channel: _channel,
        peerId: remoteDeviceId,
        syncedAt: DateTime.fromMillisecondsSinceEpoch(
          SyncClock.nowMs(),
          isUtc: true,
        ),
      );

      _eventController.add(BtSyncCompleted(result: result));
      LoggerService.info(
        'Sync with $remoteDeviceId completed: $result',
        name: _tag,
      );
      return result;
    } catch (e, st) {
      _pendingResponses.remove(endpointId);
      _handshakeCompleters.remove(endpointId);
      _connectCompleters.remove(endpointId);
      // Drop the connection, so a retry starts from a clean one instead of
      // failing with STATUS_ALREADY_CONNECTED_TO_ENDPOINT.
      if (_connected.remove(endpointId)) {
        unawaited(
          _nearby.disconnectFromEndpoint(endpointId).catchError((_) {}),
        );
      }
      LoggerService.error(
        'Sync with $endpointId failed',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      _eventController.add(BtSyncError(error: e.toString()));
      return SyncResult(
        applied: 0,
        skipped: 0,
        errors: 1,
        channel: _channel,
        peerId: endpointId,
        syncedAt: DateTime.fromMillisecondsSinceEpoch(
          SyncClock.nowMs(),
          isUtc: true,
        ),
      );
    }
  }

  /// Connects to [endpointId] and waits until the connection is
  /// established: `requestConnection` returns as soon as the request is
  /// sent, and a payload sent before `Status.CONNECTED` is lost (the hello
  /// never reached the other phone, which timed out the handshake).
  Future<void> _connect(String endpointId, String nickname) async {
    if (_connected.contains(endpointId)) return;
    final connected = Completer<void>();
    _connectCompleters[endpointId] = connected;
    try {
      await _nearby.requestConnection(
        nickname,
        endpointId,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
      );
    } on PlatformException catch (e) {
      // The other phone connected to us first (in an update both phones
      // discover each other): use that connection.
      if (!'${e.message}'.contains('ALREADY_CONNECTED')) rethrow;
      LoggerService.debug('Already connected to $endpointId', name: _tag);
      _connectCompleters.remove(endpointId);
      _connected.add(endpointId);
      return;
    }
    await connected.future.timeout(
      _connectTimeout,
      onTimeout: () => throw TimeoutException(
        'No connection to $endpointId',
        _connectTimeout,
      ),
    );
  }

  /// Dispose the channel: stops any active advertising/discovery (so Nearby
  /// Connections doesn't keep running after the caller is done with this
  /// instance) and closes the event stream.
  @override
  void dispose() {
    unawaited(stopAll());
    _eventController.close();
  }

  // ---------------------------------------------------------------------------
  // Nearby Connections callbacks
  // ---------------------------------------------------------------------------

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) {
    LoggerService.info(
      'Connection initiated with "$endpointId" (${info.endpointName})',
      name: _tag,
    );
    // Accepting the transport-level connection is not the trust boundary —
    // it only lets us receive the `hello` handshake. Nothing is treated as
    // an authorized sync until that handshake derives a shared key (see
    // _handleHello/_handleIncomingSync).
    _nearby.acceptConnection(
      endpointId,
      onPayLoadRecieved: (endId, payload) => _onPayloadReceived(endId, payload),
      onPayloadTransferUpdate: (endId, update) =>
          _onPayloadTransferUpdate(endId, update),
    );
  }

  void _onConnectionResult(String endpointId, Status status) {
    LoggerService.info(
      'Connection result for $endpointId: ${status.toString()}',
      name: _tag,
    );

    if (status == Status.CONNECTED) {
      _connected.add(endpointId);
      final connect = _connectCompleters.remove(endpointId);
      if (connect != null && !connect.isCompleted) connect.complete();
    } else {
      final connect = _connectCompleters.remove(endpointId);
      if (connect != null && !connect.isCompleted) {
        connect.completeError(StateError('Connection failed: $status'));
      }
      // The connection never reached a usable state (rejected by the peer,
      // or a transport error) — fail any handshake/sync this endpoint was
      // waiting on immediately instead of leaving it to hit the full
      // timeout. syncWithPeer's own catch block turns this into a
      // SyncResult/BtSyncError, so no event is emitted here directly.
      LoggerService.warning(
        'Connection to $endpointId did not succeed (status=$status)',
        name: _tag,
      );
      _dropChunkBuffer(endpointId);
      final handshake = _handshakeCompleters.remove(endpointId);
      if (handshake != null && !handshake.isCompleted) {
        handshake.completeError(StateError('Connection failed: $status'));
      }
      final response = _pendingResponses.remove(endpointId);
      if (response != null && !response.isCompleted) {
        response.completeError(StateError('Connection failed: $status'));
      }
    }
  }

  void _onDisconnected(String endpointId) {
    LoggerService.info('Disconnected from $endpointId', name: _tag);
    _connected.remove(endpointId);
    _filesPeers.remove(endpointId);
    _complete(_fileAnswers.remove(endpointId), <String, dynamic>{});
    _complete(_filesTurn.remove(endpointId), null);
    _complete(_filesDone.remove(endpointId), null);
    _dropChunkBuffer(endpointId);
  }

  /// Drops any in-progress chunk reassembly for [endpointId] and cancels its
  /// [_chunkReassemblyTimeout] timer, if any.
  void _dropChunkBuffer(String endpointId) {
    _chunkBuffers.remove(endpointId);
    _chunkBufferTimers.remove(endpointId)?.cancel();
  }

  void _onEndpointFound(String endpointId, String name, String serviceId) {
    LoggerService.info('Found peer: $name ($endpointId)', name: _tag);
    final decoded = BluetoothEndpointName.decode(name);
    _eventController.add(
      PeerFound(
        name: decoded.deviceName,
        endpointId: endpointId,
        groupTitle: decoded.groupTitle,
        updateDeviceId: decoded.updateDeviceId,
      ),
    );
  }

  void _onEndpointLost(String? endpointId) {
    if (endpointId == null) return;
    LoggerService.info('Lost peer: $endpointId', name: _tag);
    _eventController.add(PeerLost(endpointId: endpointId));
  }

  // ---------------------------------------------------------------------------
  // Payload handling
  // ---------------------------------------------------------------------------

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type != PayloadType.BYTES || payload.bytes == null) {
      LoggerService.warning(
        'Received non-bytes payload from $endpointId — ignoring',
        name: _tag,
      );
      return;
    }

    try {
      final raw = utf8.decode(payload.bytes!);
      final json = jsonDecode(raw) as Map<String, dynamic>;

      // Check if this is a chunk
      if (json.containsKey('index') && json.containsKey('total')) {
        _handleChunk(endpointId, _ChunkHeader.fromJson(json));
      } else {
        // Single (non-chunked) payload
        _handleCompletePayload(endpointId, json);
      }
    } catch (e, st) {
      LoggerService.error(
        'Error processing payload from $endpointId',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  void _onPayloadTransferUpdate(
    String endpointId,
    PayloadTransferUpdate update,
  ) {
    LoggerService.debug(
      'Payload transfer update for $endpointId: '
      '${update.bytesTransferred}/${update.totalBytes}',
      name: _tag,
    );
  }

  void _handleChunk(String endpointId, _ChunkHeader chunk) {
    if (chunk.total <= 0 || chunk.total > _maxChunkCount) {
      LoggerService.warning(
        'Rejecting chunk from $endpointId — implausible total=${chunk.total}',
        name: _tag,
      );
      return;
    }

    final isNewBuffer = !_chunkBuffers.containsKey(endpointId);
    _chunkBuffers.putIfAbsent(endpointId, () => []);
    _chunkBuffers[endpointId]!.add(chunk);

    if (isNewBuffer) {
      _chunkBufferTimers[endpointId]?.cancel();
      _chunkBufferTimers[endpointId] = Timer(_chunkReassemblyTimeout, () {
        final dropped = _chunkBuffers.remove(endpointId);
        _chunkBufferTimers.remove(endpointId);
        if (dropped != null) {
          LoggerService.warning(
            'Dropped ${dropped.length} orphaned chunk(s) from $endpointId — '
            'reassembly did not complete within $_chunkReassemblyTimeout',
            name: _tag,
          );
        }
      });
    }

    LoggerService.debug(
      'Received chunk ${chunk.index + 1}/${chunk.total} from $endpointId',
      name: _tag,
    );

    if (_chunkBuffers[endpointId]!.length == chunk.total) {
      // All chunks received — reassemble
      _chunkBufferTimers.remove(endpointId)?.cancel();
      final chunks = _chunkBuffers.remove(endpointId)!;
      chunks.sort((a, b) => a.index.compareTo(b.index));

      final reassembled = chunks.map((c) => c.data).join();
      final bytes = base64Decode(reassembled);
      final raw = utf8.decode(bytes);
      final json = jsonDecode(raw) as Map<String, dynamic>;

      LoggerService.info(
        'Reassembled ${chunks.length} chunks from $endpointId '
        '(${bytes.length} bytes)',
        name: _tag,
      );

      _handleCompletePayload(endpointId, json);
    }
  }

  void _handleCompletePayload(String endpointId, Map<String, dynamic> json) {
    final type = json['type'] as String?;

    if (type == 'hello') {
      _handleHello(endpointId, json);
      return;
    }

    if (type == 'hello_ack') {
      final completer = _handshakeCompleters.remove(endpointId);
      if (completer != null && !completer.isCompleted) {
        completer.complete(json);
      }
      return;
    }

    // Photos (#813), only between phones whose hellos said so.
    switch (type) {
      case 'file_get':
        unawaited(_handleFileGet(endpointId, json));
        return;
      case 'file':
        _complete(_fileAnswers.remove(endpointId), json);
        return;
      case 'files_turn':
        _complete(_filesTurn.remove(endpointId), null);
        return;
      case 'files_done':
        _complete(_filesDone.remove(endpointId), null);
        return;
    }

    // 'sync' request/response — encrypted delta exchange. If there's a
    // pending completer for this endpoint, this is our awaited reply.
    final completer = _pendingResponses.remove(endpointId);
    if (completer != null && !completer.isCompleted) {
      completer.complete(json);
      return;
    }

    // Otherwise this is an incoming sync request — respond with our delta.
    _handleIncomingSync(endpointId, json);
  }

  /// Handles an incoming `hello` from a device connecting to us while we're
  /// advertising: derives and persists the shared encryption key, grants
  /// the peer access to the group we're advertising, and replies with our
  /// own identity/public key so the peer can complete pairing on its side.
  Future<void> _handleHello(
    String endpointId,
    Map<String, dynamic> json,
  ) async {
    final peerDeviceId = json['device_id'] as String?;
    final peerDeviceName = json['device_name'] as String? ?? 'Unknown device';
    final peerPlatform = json['platform'] as String? ?? 'unknown';
    final peerPublicKey = json['public_key'] as String?;
    json['files'] == _filesVersion
        ? _filesPeers.add(endpointId)
        : _filesPeers.remove(endpointId);

    if (_updateTargetId != null) {
      await _handleUpdateHello(endpointId, peerDeviceId, peerPublicKey);
      return;
    }
    final groupId = _advertisingGroupId;

    if (peerDeviceId == null || peerPublicKey == null || groupId == null) {
      LoggerService.warning(
        'Rejecting Bluetooth hello from $endpointId — missing fields or '
        'not currently advertising a group',
        name: _tag,
      );
      return;
    }

    final sharedKey = await DeviceKeyManager.deriveSharedKey(peerPublicKey);
    await PeerKeyStore.save(peerDeviceId, sharedKey);
    await onPairingRequest?.call(
      peerDeviceId,
      peerDeviceName,
      peerPlatform,
      groupId,
    );
    LoggerService.info(
      'Paired with incoming device=$peerDeviceId ($peerDeviceName) '
      'for group=$groupId',
      name: _tag,
    );

    final identity = DeviceIdentity.instance;
    final myPublicKey = await DeviceKeyManager.publicKeyBase64();
    await _sendPayload(
      endpointId,
      jsonEncode({
        'type': 'hello_ack',
        'device_id': identity.deviceId,
        'device_name': identity.deviceName,
        'platform': identity.platform.name,
        'public_key': myPublicKey,
        'group_id': groupId,
        'group_title': _advertisingGroupTitle,
        'files': _filesVersion,
      }),
    );
  }

  /// Whether [deviceId] is the update target and [publicKeyBase64] derives
  /// exactly the key already on file for it. Keys are derived from fixed
  /// per-device key pairs, so a genuine paired device always matches; an
  /// unknown device, or one claiming the target's ID with another key, never
  /// does.
  Future<bool> _isPairedUpdatePeer(
    String deviceId,
    String publicKeyBase64,
  ) async {
    if (deviceId != _updateTargetId) return false;
    final stored = await PeerKeyStore.get(deviceId);
    if (stored == null) return false;
    final derived = await DeviceKeyManager.deriveSharedKey(publicKeyBase64);
    final storedBytes = await stored.extractBytes();
    final derivedBytes = await derived.extractBytes();
    if (storedBytes.length != derivedBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < storedBytes.length; i++) {
      diff |= storedBytes[i] ^ derivedBytes[i];
    }
    return diff == 0;
  }

  /// Handles a `hello` while updating: answers only the paired target, with
  /// no group and without touching the stored key or any grant. Anyone else
  /// gets no answer (their handshake times out).
  Future<void> _handleUpdateHello(
    String endpointId,
    String? peerDeviceId,
    String? peerPublicKey,
  ) async {
    if (peerDeviceId == null ||
        peerPublicKey == null ||
        !await _isPairedUpdatePeer(peerDeviceId, peerPublicKey)) {
      LoggerService.warning(
        'Ignoring Bluetooth hello from $endpointId during an update — '
        'not the paired device being updated',
        name: _tag,
      );
      return;
    }

    final identity = DeviceIdentity.instance;
    final myPublicKey = await DeviceKeyManager.publicKeyBase64();
    await _sendPayload(
      endpointId,
      jsonEncode({
        'type': 'hello_ack',
        'device_id': identity.deviceId,
        'device_name': identity.deviceName,
        'platform': identity.platform.name,
        'public_key': myPublicKey,
        'mode': 'update',
        'files': _filesVersion,
      }),
    );
  }

  Future<void> _handleIncomingSync(
    String endpointId,
    Map<String, dynamic> json,
  ) async {
    try {
      final peerId = json['device_id'] as String? ?? endpointId;
      final envelope = json['envelope'] as String?;

      final updateTarget = _updateTargetId;
      if (updateTarget != null && peerId != updateTarget) {
        LoggerService.warning(
          'Ignoring Bluetooth sync from $peerId during an update — not the '
          'paired device being updated',
          name: _tag,
        );
        return;
      }

      final peerKey = await PeerKeyStore.get(peerId);
      if (peerKey == null || envelope == null) {
        LoggerService.warning(
          'Rejecting Bluetooth sync from $peerId — no encryption key on '
          'file (pairing handshake required)',
          name: _tag,
        );
        return;
      }

      final Map<String, dynamic> remoteDelta;
      try {
        remoteDelta = await SyncEnvelope.decrypt(peerKey, envelope);
      } catch (e) {
        LoggerService.warning(
          'Failed to decrypt Bluetooth delta from $peerId — wrong key or '
          'tampered payload',
          name: _tag,
        );
        return;
      }

      final localDelta = onDelta != null
          ? await onDelta!(remoteDelta, peerId)
          : <String, dynamic>{};
      final responseEnvelope = await SyncEnvelope.encrypt(peerKey, localDelta);

      final identity = DeviceIdentity.instance;
      final response = jsonEncode({
        'type': 'sync',
        'device_id': identity.deviceId,
        'envelope': responseEnvelope,
      });

      // The other phone asks for its photos, then gives this one its turn
      // (#813): waited for before saying it's done, so the screen stays.
      final turn = _filesPeers.contains(endpointId) ? Completer<void>() : null;
      if (turn != null) _filesTurn[endpointId] = turn;
      await _sendPayload(endpointId, response);
      if (turn != null) {
        await _photosSecond(endpointId, peerId, turn);
      }

      // Unlike syncWithPeer (the requesting side), this is the passive
      // advertiser's side of the exchange — surface completion here too so
      // a UI showing "waiting for a device to connect" can react.
      _eventController.add(
        BtSyncCompleted(
          result: SyncResult(
            applied: updateTarget != null
                ? BluetoothUpdate.countChanges(remoteDelta)
                : remoteDelta.length,
            sent: updateTarget != null
                ? BluetoothUpdate.countChanges(localDelta)
                : 0,
            skipped: 0,
            errors: 0,
            channel: _channel,
            peerId: peerId,
            syncedAt: DateTime.fromMillisecondsSinceEpoch(
              SyncClock.nowMs(),
              isUtc: true,
            ),
          ),
        ),
      );
    } catch (e, st) {
      LoggerService.error(
        'Error handling incoming sync from $endpointId',
        name: _tag,
        error: e,
        stackTrace: st,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Photos (#813, phase 3)
  // ---------------------------------------------------------------------------
  //
  // After the exchange, on the same connection: the phone that connected
  // asks for the photos it misses (`file_get` → `file`), then gives the
  // other its turn (`files_turn`); that one asks for its own, then says
  // `files_done`, and the first disconnects. Each side asks for at most
  // [filesBudget]. A request and its photo are encrypted with the pairing's
  // key; a photo is given only to a phone the group was shared with.

  static void _complete<T>(Completer<T>? completer, T value) {
    if (completer != null && !completer.isCompleted) completer.complete(value);
  }

  /// The connecting phone's side: asks for its photos, gives the turn, and
  /// waits for the other phone's to end.
  Future<void> _photosFirst(String endpointId, String peerId) async {
    try {
      await _askForPhotos(endpointId, peerId);
      final done = Completer<void>();
      _filesDone[endpointId] = done;
      await _sendPayload(endpointId, jsonEncode({'type': 'files_turn'}));
      await done.future.timeout(
        filesBudget + _fileAnswerTimeout,
        onTimeout: () {},
      );
    } catch (e) {
      LoggerService.warning('Photos with $peerId stopped: $e', name: _tag);
    } finally {
      _filesDone.remove(endpointId);
    }
  }

  /// The other phone's side: once given the turn ([turn]), asks for its
  /// photos and says it's done.
  Future<void> _photosSecond(
    String endpointId,
    String peerId,
    Completer<void> turn,
  ) async {
    var given = true;
    try {
      await turn.future.timeout(
        filesBudget + _fileAnswerTimeout * 2,
        onTimeout: () => given = false,
      );
      if (!given || !_connected.contains(endpointId)) return;
      await _askForPhotos(endpointId, peerId);
      await _sendPayload(endpointId, jsonEncode({'type': 'files_done'}));
    } catch (e) {
      LoggerService.warning('Photos with $peerId stopped: $e', name: _tag);
    } finally {
      _filesTurn.remove(endpointId);
    }
  }

  /// Asks [peerId] for the photos this phone misses, one at a time, for at
  /// most [filesBudget], with the pairing's key.
  Future<void> _askForPhotos(String endpointId, String peerId) async {
    final ask = filesToAsk;
    final arrived = onFileArrived;
    final key = await PeerKeyStore.get(peerId);
    if (ask == null || arrived == null || key == null) return;
    var inTime = true;
    final budget = Timer(filesBudget, () => inTime = false);
    try {
      for (final file in await ask(peerId)) {
        if (!inTime || !_connected.contains(endpointId)) break;
        final answer = Completer<Map<String, dynamic>>();
        _fileAnswers[endpointId] = answer;
        await _sendPayload(
          endpointId,
          jsonEncode({
            'type': 'file_get',
            'device_id': DeviceIdentity.instance.deviceId,
            'envelope': await SyncEnvelope.encrypt(key, {
              'sha256': file.sha256,
            }),
          }),
        );
        final json = await answer.future.timeout(
          _fileAnswerTimeout,
          onTimeout: () => const <String, dynamic>{},
        );
        _fileAnswers.remove(endpointId);
        final data = json['data'];
        if (data is! String) continue;
        final bytes = await SyncEnvelope.decryptBytes(key, base64Decode(data));
        if (bytes.length > FileTransfer.maxBytes) continue;
        await arrived(file, bytes);
      }
    } finally {
      budget.cancel();
    }
  }

  /// A paired phone asking for a photo: answers `file`, with the photo
  /// encrypted for it (`data`), or without when it doesn't get it.
  Future<void> _handleFileGet(
    String endpointId,
    Map<String, dynamic> json,
  ) async {
    String? data;
    try {
      final peerId = json['device_id'];
      final envelope = json['envelope'];
      final target = _updateTargetId;
      final key = peerId is String && (target == null || peerId == target)
          ? await PeerKeyStore.get(peerId)
          : null;
      final serve = onFileRequest;
      if (key != null && envelope is String && serve != null) {
        final sha = (await SyncEnvelope.decrypt(key, envelope))['sha256'];
        final bytes = sha is String ? await serve(peerId as String, sha) : null;
        if (bytes != null) {
          data = base64Encode(await SyncEnvelope.encryptBytes(key, bytes));
        }
      }
    } catch (e) {
      LoggerService.warning('Photo not given to $endpointId: $e', name: _tag);
    }
    try {
      await _sendPayload(
        endpointId,
        jsonEncode({'type': 'file', 'data': ?data}),
      );
    } catch (e) {
      LoggerService.warning('Photo answer not sent: $e', name: _tag);
    }
  }

  // ---------------------------------------------------------------------------
  // Sending
  // ---------------------------------------------------------------------------

  Future<void> _sendPayload(String endpointId, String data) async {
    final bytes = utf8.encode(data);

    if (bytes.length <= maxNearbyBytesPayload) {
      // Send as single payload
      await _nearby.sendBytesPayload(endpointId, Uint8List.fromList(bytes));
      LoggerService.debug(
        'Sent ${bytes.length} bytes to $endpointId',
        name: _tag,
      );
    } else {
      // Chunk and send
      final encoded = base64Encode(bytes);
      final totalChunks = (encoded.length / _maxChunkSize).ceil();

      LoggerService.info(
        'Splitting ${bytes.length} bytes into $totalChunks chunks '
        'for $endpointId',
        name: _tag,
      );

      for (var i = 0; i < totalChunks; i++) {
        final start = i * _maxChunkSize;
        final end = (start + _maxChunkSize).clamp(0, encoded.length);
        final chunkData = encoded.substring(start, end);

        final chunk = _ChunkHeader(
          index: i,
          total: totalChunks,
          data: chunkData,
        );

        final chunkBytes = utf8.encode(jsonEncode(chunk.toJson()));
        await _nearby.sendBytesPayload(
          endpointId,
          Uint8List.fromList(chunkBytes),
        );

        LoggerService.debug(
          'Sent chunk ${i + 1}/$totalChunks to $endpointId',
          name: _tag,
        );
      }
    }
  }
}
