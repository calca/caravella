import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:cryptography/cryptography.dart' show SecretKey;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/sync/crypto/device_key_manager.dart';
import 'package:caravella_core/sync/crypto/peer_key_store.dart';
import 'package:caravella_core/sync/channels/bluetooth_sync_channel.dart';
import 'package:caravella_core/sync/crypto/sync_envelope.dart';
import 'package:caravella_core/sync/device_identity.dart';
import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/models/sync_result.dart';
import 'package:caravella_core/sync/models/sync_status.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Callback invoked when a delta is received from a peer.
/// Should process the delta and return the local delta to send back.
///
/// [sent] is given when this device started the exchange and is applying
/// the answer: it already sent its own delta (that many changes), so none
/// needs building.
typedef DeltaCallback =
    Future<Map<String, dynamic>> Function(
      Map<String, dynamic> remoteDelta,
      String peerId, {
      int? sent,
    });

/// Whether a pairing request for [groupId] is accepted now: only while its
/// invitation (the QR code) is shown.
typedef PairingGate = bool Function(String groupId);

/// Callback used to check whether [peerId] has completed the QR pairing
/// handshake and is trusted for automatic sync.
typedef PeerAuthCallback = Future<bool> Function(String peerId);

/// Callback invoked when a peer completes a pairing handshake (either by
/// sending us a `/pair` request, or by us receiving a confirmation after
/// pairing with a scanned QR code). Should persist the peer's identity and
/// grant it access to [groupId] — pairing is scoped to the specific group
/// it was initiated for, not every synced group.
typedef PairingCallback =
    Future<void> Function(
      String deviceId,
      String deviceName,
      String platform,
      String groupId,
    );

/// LAN peer-to-peer sync channel using HTTP + mDNS (Bonsoir).
///
/// When started:
/// 1. Spins up a shelf HTTP server on a configurable port (default 8765)
/// 2. Advertises via mDNS "_caravellasync._tcp"
/// 3. Discovers other peers on the same network
/// 4. Initiates sync exchanges with discovered peers
class LanSyncChannel {
  static const String _tag = 'sync.channel.lan';
  static const String _channel = 'lan';
  static const String _prefKey = 'sync_lan_enabled';

  /// mDNS service type used for discovery and advertising.
  static const String serviceType = '_caravellasync._tcp';

  /// Default HTTP server port.
  static const int defaultPort = 8765;

  final int _port;

  HttpServer? _httpServer;
  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  DeltaCallback? _onDelta;
  PeerAuthCallback? _isPeerAuthorized;
  PairingCallback? _onPairingRequest;
  PairingGate? _canPair;

  final StreamController<SyncEvent> _eventController =
      StreamController<SyncEvent>.broadcast();

  /// Discovered peers keyed by device ID → (host, port).
  final Map<String, (String host, int port)> _peers = {};

  bool _active = false;

  /// Whether [start] announces this device and looks for peers over mDNS.
  /// Off only in tests, which run without the Bonsoir plugin and reach the
  /// HTTP server directly.
  final bool _mdns;

  /// How long a phone has to accept a connection (ping, exchange, pairing).
  static const Duration connectTimeout = Duration(seconds: 5);

  /// How long an exchange or a pairing may take once connected: a phone
  /// that stops answering halfway (its app frozen in the background) no
  /// longer holds up the exchanges after it.
  final Duration _exchangeTimeout;

  /// Creates a [LanSyncChannel] with the given [port] (default 8765; 0
  /// picks a free one, see [port]).
  LanSyncChannel({
    int port = defaultPort,
    @visibleForTesting bool mdns = true,
    @visibleForTesting Duration exchangeTimeout = const Duration(seconds: 30),
  }) : _port = port,
       _mdns = mdns,
       _exchangeTimeout = exchangeTimeout;

  /// Whether the channel is currently active.
  bool get isActive => _active;

  /// The port this channel's HTTP server listens on: once started, the one
  /// it actually bound (the free one picked for port 0).
  int get port => _httpServer?.port ?? _port;

  /// Stream of sync events from this channel.
  Stream<SyncEvent> get events => _eventController.stream;

  /// Start the LAN sync channel.
  ///
  /// [onDelta] is called when a remote peer sends us a delta.
  /// The returned map is sent back as the response delta.
  ///
  /// [isPeerAuthorized], if provided, gates both inbound (`/sync/delta`
  /// requests) and outbound (mDNS-triggered auto-sync) exchanges to only
  /// peers that have completed the QR pairing handshake — unpaired peers on
  /// the same network are discovered but never synced with.
  ///
  /// [onPairingRequest], if provided, is invoked when a peer completes a
  /// pairing handshake via the `/pair` endpoint, and should persist it.
  Future<void> start({
    required DeltaCallback onDelta,
    PeerAuthCallback? isPeerAuthorized,
    PairingCallback? onPairingRequest,
    PairingGate? canPair,
  }) async {
    if (_active) {
      LoggerService.debug(
        'LAN channel already active — skipping start',
        name: _tag,
      );
      return;
    }

    _onDelta = onDelta;
    _isPeerAuthorized = isPeerAuthorized;
    _onPairingRequest = onPairingRequest;
    _canPair = canPair;

    try {
      await _startHttpServer();
      if (_mdns) {
        await _startBroadcast();
        await _startDiscovery();
      }
      _active = true;
      LoggerService.info('LAN sync channel started on port $port', name: _tag);
    } catch (e, st) {
      LoggerService.error(
        'Failed to start LAN sync channel',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      await stop();
      rethrow;
    }
  }

  /// Stop the channel (server + discovery + broadcast).
  Future<void> stop() async {
    _active = false;
    _onDelta = null;
    _isPeerAuthorized = null;
    _onPairingRequest = null;
    _canPair = null;
    _peers.clear();

    await _stopDiscovery();
    await _stopBroadcast();
    await _stopHttpServer();

    LoggerService.info('LAN sync channel stopped', name: _tag);
  }

  /// Exchanges with every peer found so far (by mDNS or a QR pairing) —
  /// e.g. after a change here, so it reaches a phone that is already
  /// connected without waiting for it to be discovered again. Returns how
  /// many peers there were.
  /// Whether any paired-or-not phone has been found on the network.
  bool get hasKnownPeers => _peers.isNotEmpty;

  Future<int> syncKnownPeers() async {
    if (!_active) return 0;
    final peers = Map.of(_peers);
    for (final MapEntry(key: id, value: (host, port)) in peers.entries) {
      await _syncWithPeer(id, host, port);
    }
    return peers.length;
  }

  /// Looks for peers again (mDNS discovery restarted, the HTTP server and
  /// broadcast untouched), syncing with each one found — e.g. when the app
  /// comes back: the other phone may have arrived, or changed address,
  /// while this one was in the background.
  Future<void> rediscover() async {
    if (!_active || !_mdns) return;
    await _stopDiscovery();
    _peers.clear();
    await _startDiscovery();
  }

  /// Dispose the event stream. Call when the channel will no longer be used.
  void dispose() {
    _eventController.close();
  }

  /// Whether LAN sync is enabled (user opt-in).
  ///
  /// Reads the persisted preference. Defaults to `false` — automatic local
  /// network sync stays off until the user explicitly enables it.
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  /// Enable or disable LAN sync.
  ///
  /// Persists the preference and logs the change. Does not itself start or
  /// stop the channel — callers (e.g. [SyncOrchestrator]) are responsible
  /// for reflecting the change in the running channel's lifecycle.
  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, enabled);
    LoggerService.info(
      'LAN sync ${enabled ? 'enabled' : 'disabled'}',
      name: _tag,
    );
  }

  // ---------------------------------------------------------------------------
  // HTTP Server
  // ---------------------------------------------------------------------------

  Future<void> _startHttpServer() async {
    final router = Router();

    router.post('/sync/delta', _handleDelta);
    router.get('/sync/ping', _handlePing);
    router.post('/pair', _handlePairRequest);

    final handler = const shelf.Pipeline()
        .addMiddleware(
          shelf.logRequests(
            logger: (msg, isError) {
              if (isError) {
                LoggerService.error(msg, name: _tag);
              } else {
                LoggerService.debug(msg, name: _tag);
              }
            },
          ),
        )
        .addHandler(router.call);

    try {
      _httpServer = await shelf_io.serve(
        handler,
        InternetAddress.anyIPv4,
        _port,
      );
    } on SocketException catch (e) {
      // The port is taken (another Caravella flavor on the same phone, or
      // this app's previous process not gone yet): any free one will do,
      // since the QR code and the mDNS announcement carry the port. Before
      // 2.5.1 Wi-Fi sync stayed off and the QR code named a closed port.
      if (_port == 0) rethrow;
      LoggerService.warning(
        'Port $_port unavailable ($e) — using a free one',
        name: _tag,
      );
      _httpServer = await shelf_io.serve(handler, InternetAddress.anyIPv4, 0);
    }
    LoggerService.info(
      'HTTP server listening on ${_httpServer!.address.address}:${_httpServer!.port}',
      name: _tag,
    );
  }

  Future<shelf.Response> _handleDelta(shelf.Request request) async {
    try {
      final body = await request.readAsString();
      final payload = jsonDecode(body) as Map<String, dynamic>;
      final peerId = payload['device_id'] as String? ?? 'unknown';
      final envelope = payload['envelope'] as String?;

      LoggerService.info(
        'Received delta from peer=$peerId (${body.length} bytes)',
        name: _tag,
      );

      if (_onDelta == null) {
        return shelf.Response.internalServerError(
          body: jsonEncode({'error': 'Channel not ready'}),
          headers: {'content-type': 'application/json'},
        );
      }

      if (_isPeerAuthorized != null && !await _isPeerAuthorized!(peerId)) {
        LoggerService.warning(
          'Rejected delta from unpaired peer=$peerId',
          name: _tag,
        );
        return shelf.Response.forbidden(
          jsonEncode({
            'error': 'not_paired',
            ...?await _forgottenNotice(peerId, envelope),
          }),
          headers: {'content-type': 'application/json'},
        );
      }

      final peerKey = await PeerKeyStore.get(peerId);
      if (peerKey == null || envelope == null) {
        LoggerService.warning(
          'Rejected delta from peer=$peerId — no encryption key on file '
          '(re-pairing required)',
          name: _tag,
        );
        return shelf.Response.forbidden(
          jsonEncode({'error': 'no_encryption_key'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final Map<String, dynamic> remoteDelta;
      try {
        remoteDelta = await SyncEnvelope.decrypt(peerKey, envelope);
      } catch (e) {
        LoggerService.warning(
          'Failed to decrypt delta from peer=$peerId — wrong key or '
          'tampered payload',
          name: _tag,
        );
        return shelf.Response.forbidden(
          jsonEncode({'error': 'decryption_failed'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final responseDelta = await _onDelta!(remoteDelta, peerId);
      final responseEnvelope = await SyncEnvelope.encrypt(
        peerKey,
        responseDelta,
      );

      final identity = DeviceIdentity.instance;
      final responseBody = jsonEncode({
        'device_id': identity.deviceId,
        'envelope': responseEnvelope,
      });

      return shelf.Response.ok(
        responseBody,
        headers: {'content-type': 'application/json'},
      );
    } catch (e, st) {
      LoggerService.error(
        'Error handling delta request',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      return shelf.Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  Future<shelf.Response> _handlePing(shelf.Request request) async {
    final identity = DeviceIdentity.instance;
    return shelf.Response.ok(
      jsonEncode({
        'device_id': identity.deviceId,
        'device_name': identity.deviceName,
        'timestamp': SyncClock.nowMs(),
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  /// Handles an incoming pairing request from a device that scanned our QR
  /// code: derives and persists the shared encryption key from the peer's
  /// public key, grants it access to the group it's pairing for, and
  /// confirms with our own identity/public key so the caller can complete
  /// the mutual pairing on its side too.
  Future<shelf.Response> _handlePairRequest(shelf.Request request) async {
    try {
      final body = await request.readAsString();
      final payload = jsonDecode(body) as Map<String, dynamic>;
      final peerDeviceId = payload['device_id'] as String?;
      final peerDeviceName =
          payload['device_name'] as String? ?? 'Unknown device';
      final peerPlatform = payload['platform'] as String? ?? 'unknown';
      final peerPublicKey = payload['public_key'] as String?;
      final groupId = payload['group_id'] as String?;

      if (peerDeviceId == null || peerPublicKey == null || groupId == null) {
        return shelf.Response.badRequest(
          body: jsonEncode({
            'error': 'missing device_id, public_key, or group_id',
          }),
          headers: {'content-type': 'application/json'},
        );
      }

      // Only while this group's invitation is shown here.
      final canPair = _canPair;
      if (canPair != null && !canPair(groupId)) {
        LoggerService.warning(
          'Rejected pairing from $peerDeviceId for group=$groupId — no open '
          'invitation',
          name: _tag,
        );
        return shelf.Response.forbidden(
          jsonEncode({'error': 'no_invite'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final sharedKey = await DeviceKeyManager.deriveSharedKey(peerPublicKey);
      await PeerKeyStore.save(peerDeviceId, sharedKey);

      await _onPairingRequest?.call(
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
      return shelf.Response.ok(
        jsonEncode({
          'device_id': identity.deviceId,
          'device_name': identity.deviceName,
          'platform': identity.platform.name,
          'public_key': myPublicKey,
        }),
        headers: {'content-type': 'application/json'},
      );
    } catch (e, st) {
      LoggerService.error(
        'Error handling pair request',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      return shelf.Response.internalServerError(
        body: jsonEncode({'error': e.toString()}),
        headers: {'content-type': 'application/json'},
      );
    }
  }

  /// Sends a pairing request to [host]:[port] — typically parsed from a
  /// scanned QR code, for [groupId] — registering this device as paired on
  /// both ends in a single round trip and deriving the shared encryption
  /// key from the exchanged public keys, then starts a first exchange with
  /// it in the background. Returns `true` if the handshake succeeded.
  Future<bool> pairWithHost(
    String host,
    int port, {
    required String groupId,
  }) async {
    final identity = DeviceIdentity.instance;
    final myPublicKey = await DeviceKeyManager.publicKeyBase64();
    final client = HttpClient()..connectionTimeout = connectTimeout;
    try {
      final uri = Uri.parse('http://$host:$port/pair');
      final (response, responseBody) = await _send(
        client.postUrl(uri),
        jsonEncode({
          'device_id': identity.deviceId,
          'device_name': identity.deviceName,
          'platform': identity.platform.name,
          'public_key': myPublicKey,
          'group_id': groupId,
        }),
      );

      if (response.statusCode != 200) {
        LoggerService.warning(
          'Pairing with $host:$port failed: HTTP ${response.statusCode}',
          name: _tag,
        );
        return false;
      }

      final json = jsonDecode(responseBody) as Map<String, dynamic>;
      final remoteDeviceId = json['device_id'] as String?;
      final remoteDeviceName =
          json['device_name'] as String? ?? 'Unknown device';
      final remotePlatform = json['platform'] as String? ?? 'unknown';
      final remotePublicKey = json['public_key'] as String?;

      if (remoteDeviceId == null || remotePublicKey == null) return false;

      final sharedKey = await DeviceKeyManager.deriveSharedKey(remotePublicKey);
      await PeerKeyStore.save(remoteDeviceId, sharedKey);

      await _onPairingRequest?.call(
        remoteDeviceId,
        remoteDeviceName,
        remotePlatform,
        groupId,
      );
      LoggerService.info(
        'Paired with $remoteDeviceId ($remoteDeviceName) at $host:$port '
        'for group=$groupId',
        name: _tag,
      );
      // The peer was most likely already discovered over mDNS before the
      // pairing, and skipped as unpaired; mDNS won't announce it again, so
      // exchange now: that's what brings the shared group to this device.
      _peers[remoteDeviceId] = (host, port);
      unawaited(_syncWithPeer(remoteDeviceId, host, port));
      return true;
    } catch (e, st) {
      LoggerService.error(
        'Error pairing with $host:$port',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Sends [body] (JSON) on [open]'s request and reads the answer, within
  /// [_exchangeTimeout].
  Future<(HttpClientResponse, String)> _send(
    Future<HttpClientRequest> open,
    String body,
  ) async {
    Future<(HttpClientResponse, String)> run() async {
      final request = await open;
      request.headers.contentType = ContentType.json;
      request.write(body);
      final response = await request.close();
      return (response, await response.transform(utf8.decoder).join());
    }

    return run().timeout(_exchangeTimeout);
  }

  Future<void> _stopHttpServer() async {
    if (_httpServer != null) {
      await _httpServer!.close(force: true);
      _httpServer = null;
      LoggerService.debug('HTTP server stopped', name: _tag);
    }
  }

  // ---------------------------------------------------------------------------
  // mDNS Broadcast
  // ---------------------------------------------------------------------------

  Future<void> _startBroadcast() async {
    final identity = DeviceIdentity.instance;
    final service = BonsoirService(
      name: identity.deviceId,
      type: serviceType,
      port: port,
      attributes: {
        'device_name': identity.deviceName,
        'device_id': identity.deviceId,
      },
    );

    _broadcast = BonsoirBroadcast(service: service);
    await _broadcast!.initialize();
    await _broadcast!.start();

    LoggerService.info(
      'mDNS broadcast started for "$serviceType" on port $port',
      name: _tag,
    );
  }

  Future<void> _stopBroadcast() async {
    if (_broadcast != null) {
      await _broadcast!.stop();
      _broadcast = null;
      LoggerService.debug('mDNS broadcast stopped', name: _tag);
    }
  }

  // ---------------------------------------------------------------------------
  // mDNS Discovery
  // ---------------------------------------------------------------------------

  Future<void> _startDiscovery() async {
    _discovery = BonsoirDiscovery(type: serviceType);
    await _discovery!.initialize();
    await _discovery!.start();

    _discovery!.eventStream?.listen(
      _onDiscoveryEvent,
      onError: (Object e) {
        LoggerService.error('mDNS discovery error', name: _tag, error: e);
      },
    );

    LoggerService.info('mDNS discovery started for "$serviceType"', name: _tag);
  }

  Future<void> _onDiscoveryEvent(BonsoirDiscoveryEvent event) async {
    if (!_active) return;

    switch (event) {
      // Bonsoir only reports a service as found: its address comes once we
      // ask for it. Without this, phones never resolved each other and
      // paired devices only synced right after scanning the QR code.
      case BonsoirDiscoveryServiceFoundEvent():
        final service = event.service;
        if (_isSelf(service)) return;
        LoggerService.debug(
          'Found ${service.name} — resolving its address',
          name: _tag,
        );
        final discovery = _discovery;
        if (discovery != null) {
          await service.resolve(discovery.serviceResolver);
        }
      case BonsoirDiscoveryServiceResolvedEvent():
        await _onPeerResolved(event.service);
      // A peer that changed address (Wi-Fi reconnected) comes back as an
      // update, already resolved.
      case BonsoirDiscoveryServiceUpdatedEvent()
          when event.service.hostAddress != null:
        await _onPeerResolved(event.service);
      case BonsoirDiscoveryServiceLostEvent():
        _onPeerLost(event.service);
      default:
        break;
    }
  }

  /// Our own broadcast, seen by our own discovery.
  bool _isSelf(BonsoirService service) =>
      DeviceIdentity.isInitialized &&
      (service.attributes['device_id'] ?? service.name) ==
          DeviceIdentity.instance.deviceId;

  Future<void> _onPeerResolved(BonsoirService service) async {
    final peerId = service.attributes['device_id'] ?? service.name;
    final peerName = service.attributes['device_name'] ?? 'Unknown';
    final host = service.hostAddress;
    final port = service.port;

    if (_isSelf(service)) return;

    if (host == null) {
      LoggerService.warning(
        'Resolved peer $peerId but host is null — skipping',
        name: _tag,
      );
      return;
    }

    LoggerService.info(
      'Discovered peer: $peerName ($peerId) at $host:$port',
      name: _tag,
    );

    _peers[peerId] = (host, port);
    await _syncWithPeer(peerId, host, port);
  }

  void _onPeerLost(BonsoirService service) {
    final peerId = service.attributes['device_id'] ?? service.name;
    _peers.remove(peerId);
    LoggerService.info('Peer lost: $peerId', name: _tag);
  }

  Future<void> _stopDiscovery() async {
    if (_discovery != null) {
      await _discovery!.stop();
      _discovery = null;
      LoggerService.debug('mDNS discovery stopped', name: _tag);
    }
  }

  // ---------------------------------------------------------------------------
  // Peer sync
  // ---------------------------------------------------------------------------

  /// The peers an exchange started from here is running with.
  final Set<String> _exchanging = {};

  /// One exchange at a time with each peer: mDNS often reports the same
  /// phone twice at once (resolved, then updated), and each report used to
  /// start an exchange of its own.
  Future<void> _syncWithPeer(String peerId, String host, int port) async {
    if (!_exchanging.add(peerId)) {
      LoggerService.debug(
        'Already exchanging with $peerId — skipping',
        name: _tag,
      );
      return;
    }
    try {
      await _exchangeWithPeer(peerId, host, port);
    } finally {
      _exchanging.remove(peerId);
    }
  }

  Future<void> _exchangeWithPeer(String peerId, String host, int port) async {
    if (!_active || _onDelta == null) return;

    if (_isPeerAuthorized != null && !await _isPeerAuthorized!(peerId)) {
      LoggerService.debug(
        'Peer $peerId not paired — skipping automatic sync',
        name: _tag,
      );
      return;
    }

    _eventController.add(const SyncStarted(_channel));

    try {
      // 1. Ping to verify it's the same app
      final pingOk = await _pingPeer(host, port);
      if (!pingOk) {
        LoggerService.warning(
          'Ping failed for peer $peerId at $host:$port — skipping sync',
          name: _tag,
        );
        _eventController.add(
          const SyncFailed('Peer unreachable', unreachable: true),
        );
        return;
      }

      // 2. Look up the encryption key established during pairing — a peer
      //    with no key on file was paired before end-to-end encryption
      //    existed and must be re-paired to sync again.
      final peerKey = await PeerKeyStore.get(peerId);
      if (peerKey == null) {
        LoggerService.warning(
          'No encryption key on file for peer $peerId — re-pairing '
          'required, skipping sync',
          name: _tag,
        );
        _eventController.add(
          SyncFailed(
            'Peer not paired (no key)',
            reason: SyncProblemReason.notPaired,
            peerId: peerId,
            channel: _channel,
          ),
        );
        return;
      }

      // 3. Build our outgoing delta via the callback with an empty remote
      //    delta (the callback should return our local delta), then encrypt
      //    it for this peer.
      final identity = DeviceIdentity.instance;
      final localDelta = await _onDelta!(<String, dynamic>{}, peerId);
      final envelope = await SyncEnvelope.encrypt(peerKey, localDelta);

      // 4. POST our encrypted delta to the peer
      final uri = Uri.parse('http://$host:$port/sync/delta');
      final requestBody = jsonEncode({
        'device_id': identity.deviceId,
        'envelope': envelope,
      });

      final client = HttpClient()..connectionTimeout = connectTimeout;
      try {
        final (httpResponse, responseBody) = await _send(
          client.postUrl(uri),
          requestBody,
        );

        if (httpResponse.statusCode == 200) {
          final responseJson = jsonDecode(responseBody) as Map<String, dynamic>;
          final responseEnvelope = responseJson['envelope'] as String?;
          final remoteDelta = responseEnvelope == null
              ? <String, dynamic>{}
              : await SyncEnvelope.decrypt(peerKey, responseEnvelope);

          // 5. Process the response delta: applying it reports the
          //    exchange (one SyncCompleted, with what was received and
          //    sent). An empty answer is reported here.
          final sent = BluetoothUpdate.countChanges(localDelta);
          final onDelta = _onDelta;
          if (remoteDelta.isNotEmpty && onDelta != null) {
            await onDelta(remoteDelta, peerId, sent: sent);
          } else {
            _eventController.add(
              SyncCompleted(
                SyncResult(
                  applied: 0,
                  skipped: 0,
                  errors: 0,
                  channel: _channel,
                  peerId: peerId,
                  sent: sent,
                  syncedAt: DateTime.fromMillisecondsSinceEpoch(
                    SyncClock.nowMs(),
                    isUtc: true,
                  ),
                ),
              ),
            );
          }
          LoggerService.info('Sync with peer $peerId completed', name: _tag);
        } else if (httpResponse.statusCode == 403 &&
            await _isForgottenNotice(
              peerId,
              peerKey,
              responseBody,
              localDelta['timestamp'],
            )) {
          LoggerService.info(
            'Peer $peerId forgot this device — forgetting it too',
            name: _tag,
          );
          _eventController.add(PeerForgotThisDevice(deviceId: peerId));
        } else {
          LoggerService.warning(
            'Sync with peer $peerId failed: HTTP ${httpResponse.statusCode}',
            name: _tag,
          );
          _eventController.add(
            SyncFailed(
              'HTTP ${httpResponse.statusCode}: $responseBody',
              reason: _failureReason(httpResponse.statusCode, responseBody),
              peerId: peerId,
              channel: _channel,
            ),
          );
        }
      } finally {
        client.close(force: true);
      }
    } on TimeoutException {
      // Stopped answering halfway (frozen in the background, or gone):
      // out of reach, like a failed ping.
      LoggerService.warning(
        'Peer $peerId stopped answering — exchange dropped',
        name: _tag,
      );
      _eventController.add(
        SyncFailed(
          'Peer stopped answering',
          unreachable: true,
          peerId: peerId,
          channel: _channel,
        ),
      );
    } catch (e, st) {
      LoggerService.error(
        'Error syncing with peer $peerId',
        name: _tag,
        error: e,
        stackTrace: st,
      );
      _eventController.add(
        SyncFailed(e.toString(), peerId: peerId, channel: _channel),
      );
    }
  }

  /// For a device this one forgot ("Forget this device") that still sends
  /// its deltas: a `notice` telling it so, encrypted with the key the
  /// pairing left behind, so it can tell the notice is really from here.
  /// It answers that very request (`in_reply_to`: the request's
  /// `timestamp`), so it can't be replayed after pairing again. Null when
  /// this device has no key for [peerId] or the request isn't from the
  /// holder of that key: then nothing is said.
  static Future<Map<String, dynamic>?> _forgottenNotice(
    String peerId,
    String? envelope,
  ) async {
    if (envelope == null) return null;
    try {
      final key = await PeerKeyStore.get(peerId);
      if (key == null) return null;
      final request = await SyncEnvelope.decrypt(key, envelope);
      return {
        'notice': await SyncEnvelope.encrypt(key, {
          'forgotten': true,
          'device_id': DeviceIdentity.instance.deviceId,
          'in_reply_to': request['timestamp'],
        }),
      };
    } catch (_) {
      return null;
    }
  }

  /// Whether a 403 [body] from [peerId] carries a genuine "forgotten"
  /// notice (see [_forgottenNotice]) answering the delta sent at [sentAt].
  static Future<bool> _isForgottenNotice(
    String peerId,
    SecretKey key,
    String body,
    Object? sentAt,
  ) async {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final notice = json['notice'];
      if (json['error'] != 'not_paired' || notice is! String) return false;
      final content = await SyncEnvelope.decrypt(key, notice);
      return content['forgotten'] == true &&
          content['device_id'] == peerId &&
          sentAt != null &&
          content['in_reply_to'] == sentAt;
    } catch (_) {
      return false;
    }
  }

  /// Why the peer refused an exchange: it no longer knows this device or
  /// its key (forgotten, or paired again elsewhere) is to be paired again;
  /// anything else is its own error.
  static SyncProblemReason _failureReason(int status, String body) {
    if (status != 403) return SyncProblemReason.peerError;
    try {
      final error = (jsonDecode(body) as Map<String, dynamic>)['error'];
      if (error == 'not_paired' ||
          error == 'no_encryption_key' ||
          error == 'decryption_failed') {
        return SyncProblemReason.notPaired;
      }
    } catch (_) {}
    return SyncProblemReason.peerError;
  }

  Future<bool> _pingPeer(String host, int port) async {
    final client = HttpClient();
    try {
      client.connectionTimeout = connectTimeout;
      final uri = Uri.parse('http://$host:$port/sync/ping');
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(connectTimeout);
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(connectTimeout);

      if (response.statusCode != 200) return false;

      final json = jsonDecode(body) as Map<String, dynamic>;
      return json.containsKey('device_id');
    } catch (e) {
      LoggerService.debug('Ping to $host:$port failed: $e', name: _tag);
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
