import 'dart:async';
import 'dart:convert';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_gms/src/nearby_bluetooth_sync_channel.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [NearbyBluetoothSyncChannel] against a scripted phone B, through a fake
/// [Nearby] that carries bytes between them in memory: handshake, encrypted
/// exchange, chunking, reassembly limits, timeouts and updates.

const _endpoint = 'ep-b';

/// The radio: what the channel sends reaches [onMessage] (reassembled
/// when chunked); [send] and [sendChunks] deliver phone B's bytes to it.
class _Air implements Nearby {
  OnPayloadReceived? _toChannel;
  OnConnectionInitiated? _onIncoming;
  OnConnectionResult? _onIncomingResult;

  /// Every bytes payload the channel sent, as sent.
  final payloads = <Uint8List>[];

  /// Payloads the channel sent before the connection was established:
  /// Nearby drops them, so B never sees them.
  final lost = <Uint8List>[];

  /// Whether the connection to B is established (Status.CONNECTED).
  var connected = false;

  /// Makes `requestConnection` fail as Nearby does when B already
  /// connected to the channel.
  var alreadyConnected = false;

  /// Times the channel called `requestConnection`.
  var connectionRequests = 0;

  /// Phone B's reaction to each complete message from the channel.
  void Function(Map<String, dynamic> message)? onMessage;

  final _chunks = <int, String>{};
  var _payloadId = 0;

  /// Phone B's connection to the advertising channel is initiated (and
  /// accepted), before its result.
  void initiateFromB() =>
      _onIncoming!(_endpoint, ConnectionInfo('Phone B', 'token', true));

  /// Phone B connects to the advertising channel.
  void connectFromB() {
    _onIncoming!(_endpoint, ConnectionInfo('Phone B', 'token', true));
    connected = true;
    _onIncomingResult!(_endpoint, Status.CONNECTED);
  }

  void send(String json) => _deliver(utf8.encode(json));

  /// Sends [json] in [pieces] chunks in the channel's format (base64 of
  /// the UTF-8 bytes, split in order); [only] limits it to some of them.
  void sendChunks(String json, {int pieces = 2, Iterable<int>? only}) {
    final data = base64Encode(utf8.encode(json));
    final size = (data.length / pieces).ceil();
    for (final i in only ?? List.generate(pieces, (i) => i)) {
      final end = ((i + 1) * size).clamp(0, data.length);
      _deliver(
        utf8.encode(
          jsonEncode({
            'index': i,
            'total': pieces,
            'data': data.substring(i * size, end),
          }),
        ),
      );
    }
  }

  void _deliver(List<int> bytes) => _toChannel!(
    _endpoint,
    Payload(
      id: ++_payloadId,
      type: PayloadType.BYTES,
      bytes: Uint8List.fromList(bytes),
    ),
  );

  @override
  Future<bool> startAdvertising(
    String userNickName,
    Strategy strategy, {
    required OnConnectionInitiated onConnectionInitiated,
    required OnConnectionResult onConnectionResult,
    required OnDisconnected onDisconnected,
    String serviceId = '',
  }) async {
    _onIncoming = onConnectionInitiated;
    _onIncomingResult = onConnectionResult;
    return true;
  }

  @override
  Future<bool> startDiscovery(
    String userNickName,
    Strategy strategy, {
    required OnEndpointFound onEndpointFound,
    required OnEndpointLost onEndpointLost,
    String serviceId = '',
  }) async => true;

  @override
  Future<bool> requestConnection(
    String userNickName,
    String endpointId, {
    required OnConnectionInitiated onConnectionInitiated,
    required OnConnectionResult onConnectionResult,
    required OnDisconnected onDisconnected,
  }) async {
    connectionRequests++;
    if (alreadyConnected) {
      throw PlatformException(
        code: 'Failure',
        message: '8003: STATUS_ALREADY_CONNECTED_TO_ENDPOINT',
      );
    }
    onConnectionInitiated(
      endpointId,
      ConnectionInfo('Phone B', 'token', false),
    );
    // As on a phone: the request returns first, the connection is
    // established a moment later.
    Timer(Duration.zero, () {
      connected = true;
      onConnectionResult(endpointId, Status.CONNECTED);
    });
    return true;
  }

  @override
  Future<bool> acceptConnection(
    String endpointId, {
    required OnPayloadReceived onPayLoadRecieved,
    OnPayloadTransferUpdate? onPayloadTransferUpdate,
  }) async {
    _toChannel = onPayLoadRecieved;
    return true;
  }

  @override
  Future<void> sendBytesPayload(String endpointId, Uint8List bytes) async {
    if (!connected) {
      lost.add(bytes);
      return;
    }
    payloads.add(bytes);
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (json.containsKey('index') && json.containsKey('total')) {
      _chunks[json['index'] as int] = json['data'] as String;
      if (_chunks.length < (json['total'] as int)) return;
      final data = [
        for (var i = 0; i < _chunks.length; i++) _chunks[i]!,
      ].join();
      _chunks.clear();
      onMessage?.call(
        jsonDecode(utf8.decode(base64Decode(data))) as Map<String, dynamic>,
      );
    } else {
      onMessage?.call(json);
    }
  }

  @override
  Future<void> stopAdvertising() async {}
  @override
  Future<void> stopDiscovery() async {}
  @override
  Future<void> disconnectFromEndpoint(String endpointId) async =>
      connected = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Phone B: its own X25519 keys and the shared key once it saw the
/// channel's public key.
class _PhoneB {
  _PhoneB(this.air, {this.id = 'phone-b'});

  final _Air air;
  final String id;
  final _x25519 = X25519();
  late final SimpleKeyPair keys;
  SecretKey? sharedKey;

  Future<void> init() async => keys = await _x25519.newKeyPair();

  Future<String> publicKey() async =>
      base64Encode((await keys.extractPublicKey()).bytes);

  /// The key the channel derives for B (same as DeviceKeyManager).
  Future<SecretKey> deriveWith(String channelPublicKey) async {
    final secret = await _x25519.sharedSecretKey(
      keyPair: keys,
      remotePublicKey: SimplePublicKey(
        base64Decode(channelPublicKey),
        type: KeyPairType.x25519,
      ),
    );
    return Hkdf(
      hmac: Hmac.sha256(),
      outputLength: 32,
    ).deriveKey(secretKey: secret, info: utf8.encode('caravella-sync-v1'));
  }

  Future<String> hello({String? asId, String? publicKeyOverride}) async =>
      jsonEncode({
        'type': 'hello',
        'device_id': asId ?? id,
        'device_name': 'Phone B',
        'platform': 'android',
        'public_key': publicKeyOverride ?? await publicKey(),
      });

  Future<String> helloAck({String groupId = 'beach'}) async => jsonEncode({
    'type': 'hello_ack',
    'device_id': id,
    'device_name': 'Phone B',
    'platform': 'android',
    'public_key': await publicKey(),
    'group_id': groupId,
    'group_title': 'Beach',
  });

  Future<String> sync(Map<String, dynamic> delta) async => jsonEncode({
    'type': 'sync',
    'device_id': id,
    'envelope': await SyncEnvelope.encrypt(sharedKey!, delta),
  });

  Future<Map<String, dynamic>> open(Map<String, dynamic> message) =>
      SyncEnvelope.decrypt(sharedKey!, message['envelope'] as String);
}

/// A delta big enough to need chunks: [kb] kilobytes of expense names.
Map<String, dynamic> _delta(String from, {int kb = 1}) => {
  'schema': 2,
  'device_id': from,
  'groups': [
    {'id': 'g', 'names': 'x' * (kb * 1024)},
  ],
  'deleted_groups': <Object>[],
};

void main() {
  late _Air air;
  late _PhoneB phoneB;
  late NearbyBluetoothSyncChannel channel;
  late List<Map<String, dynamic>> received;
  late List<String> pairedFor;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone-a'});
    FlutterSecureStorage.setMockInitialValues({});
    DeviceKeyManager.resetForTesting();
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();

    air = _Air();
    phoneB = _PhoneB(air);
    await phoneB.init();
    received = [];
    pairedFor = [];
    channel =
        NearbyBluetoothSyncChannel(
            nearby: air,
            requestPermissions: () async => true,
          )
          ..onDelta = (remote, peerId) async {
            if (remote.isNotEmpty) received.add(remote);
            return _delta('phone-a');
          }
          ..onPairingRequest = (id, name, platform, groupId) async =>
              pairedFor.add('$id:$groupId');
  });

  tearDown(() {
    channel.dispose();
    DeviceIdentity.reset();
  });

  /// B as the advertiser A connects to: acks the hello for 'beach', then
  /// answers the sync with [reply].
  void answerAsAdvertiser(Map<String, dynamic> reply) {
    air.onMessage = (message) async {
      switch (message['type']) {
        case 'hello':
          phoneB.sharedKey = await phoneB.deriveWith(
            message['public_key'] as String,
          );
          air.send(await phoneB.helloAck());
        case 'sync':
          received.add({'B got': await phoneB.open(message)});
          final answer = await phoneB.sync(reply);
          answer.length > maxNearbyBytesPayload
              ? air.sendChunks(answer, pieces: 4)
              : air.send(answer);
      }
    };
  }

  test(
    'A connects: pairs for B\'s group, sends its delta, applies B\'s',
    () async {
      answerAsAdvertiser(_delta('phone-b'));

      final result = await channel.syncWithPeer(_endpoint);

      expect(result.errors, 0);
      expect(pairedFor, ['phone-b:beach']);
      expect(received.first, {'B got': _delta('phone-a')});
      expect(received.last, _delta('phone-b'));
    },
  );

  test('the hello waits for the connection: nothing is sent early', () async {
    answerAsAdvertiser(_delta('phone-b'));

    final result = await channel.syncWithPeer(_endpoint);

    expect(result.errors, 0);
    expect(air.lost, isEmpty, reason: 'sent before Status.CONNECTED');
  });

  test('B already connected to A: A uses that connection', () async {
    answerAsAdvertiser(_delta('phone-b'));
    await channel.startAdvertising(groupId: 'trip');
    // B's connection reached A, but A hasn't seen it as CONNECTED yet.
    air
      ..initiateFromB()
      ..connected = true
      ..alreadyConnected = true;

    final result = await channel.syncWithPeer(_endpoint);

    expect(result.errors, 0);
    expect(received.last, _delta('phone-b'));
  });

  testWidgets('a failed sync drops the connection: the retry reconnects', (
    tester,
  ) async {
    SyncResult? first;
    channel.syncWithPeer(_endpoint).then((r) => first = r);
    await tester.pump(const Duration(seconds: 16)); // no hello_ack
    expect(first?.errors, 1);
    expect(air.connected, isFalse);

    answerAsAdvertiser(_delta('phone-b'));
    SyncResult? retry;
    channel.syncWithPeer(_endpoint).then((r) => retry = r);
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 10));

    expect(air.connectionRequests, 2);
    expect(retry?.errors, 0);
  });

  test('over 32 KB both ways: chunks that each fit a Nearby payload', () async {
    // A sends 100 KB, B answers with 70 KB in chunks.
    channel.onDelta = (remote, peerId) async {
      if (remote.isNotEmpty) received.add(remote);
      return _delta('phone-a', kb: 100);
    };
    answerAsAdvertiser(_delta('phone-b', kb: 70));

    final result = await channel.syncWithPeer(_endpoint);

    expect(result.errors, 0);
    expect(air.payloads.length, greaterThan(2), reason: 'it was chunked');
    for (final p in air.payloads) {
      expect(p.length, lessThanOrEqualTo(maxNearbyBytesPayload));
    }
    expect(received.first, {'B got': _delta('phone-a', kb: 100)});
    expect(received.last, _delta('phone-b', kb: 70));
  });

  testWidgets('no hello_ack: the sync fails after the handshake timeout', (
    tester,
  ) async {
    air.onMessage = (_) {}; // B never answers
    late SyncResult result;
    channel.syncWithPeer(_endpoint).then((r) => result = r);

    await tester.pump(const Duration(seconds: 16));
    expect(result.errors, 1);
    expect(pairedFor, isEmpty);
  });

  testWidgets('no answer to the sync: it fails, it is not an empty success', (
    tester,
  ) async {
    air.onMessage = (message) async {
      if (message['type'] != 'hello') return; // B ignores the sync
      phoneB.sharedKey = await phoneB.deriveWith(
        message['public_key'] as String,
      );
      air.send(await phoneB.helloAck());
    };
    late SyncResult result;
    channel.syncWithPeer(_endpoint).then((r) => result = r);

    await tester.pump(const Duration(seconds: 31));
    expect(result.errors, 1);
  });

  group('A advertising, B connects', () {
    late List<Map<String, dynamic>> acks;

    setUp(() async {
      await channel.startAdvertising(groupId: 'trip', groupTitle: 'Trip');
      air.connectFromB();
      acks = [];
      air.onMessage = acks.add;
    });

    testWidgets('a chunked hello is reassembled and answered', (tester) async {
      air.sendChunks(await phoneB.hello(), pieces: 3);
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks.single['type'], 'hello_ack');
      expect(acks.single['group_id'], 'trip');
      expect(pairedFor, ['phone-b:trip']);
    });

    testWidgets('chunks that never complete are dropped after 30 s', (
      tester,
    ) async {
      final hello = await phoneB.hello();
      air.sendChunks(hello, only: [0]);
      await tester.pump(const Duration(seconds: 31));
      // The rest arrives too late: on its own it doesn't complete anything.
      air.sendChunks(hello, only: [1]);
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks, isEmpty);

      // The late piece started a buffer of its own, dropped in turn.
      await tester.pump(const Duration(seconds: 31));
      air.sendChunks(hello);
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks.single['type'], 'hello_ack');
    });

    testWidgets('a chunk with an implausible total is ignored', (tester) async {
      air.send(jsonEncode({'index': 0, 'total': 1 << 20, 'data': 'AAAA'}));
      air.send(jsonEncode({'index': 0, 'total': 0, 'data': 'AAAA'}));
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks, isEmpty);

      air.send(await phoneB.hello());
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks.single['type'], 'hello_ack');
    });

    testWidgets('B\'s sync, after the handshake, gets A\'s delta back', (
      tester,
    ) async {
      air.send(await phoneB.hello());
      await tester.pump(const Duration(milliseconds: 10));
      phoneB.sharedKey = await phoneB.deriveWith(
        acks.single['public_key'] as String,
      );

      air.send(await phoneB.sync(_delta('phone-b')));
      await tester.pump(const Duration(milliseconds: 10));
      expect(received, [_delta('phone-b')]);
      expect(await phoneB.open(acks.last), _delta('phone-a'));
    });

    testWidgets('a sync from a device that never said hello is ignored', (
      tester,
    ) async {
      phoneB.sharedKey = await AesGcm.with256bits().newSecretKey();
      air.send(await phoneB.sync(_delta('phone-b')));
      await tester.pump(const Duration(milliseconds: 10));
      expect(received, isEmpty);
      expect(acks, isEmpty);
    });
  });

  group('update with an already paired device', () {
    late List<Map<String, dynamic>> acks;

    setUp(() async {
      // Paired before: A holds the key it derived for B.
      final channelKey = await DeviceKeyManager.publicKeyBase64();
      await PeerKeyStore.save('phone-b', await phoneB.deriveWith(channelKey));
      await channel.startUpdate(targetDeviceId: 'phone-b');
      air.connectFromB();
      acks = [];
      air.onMessage = acks.add;
    });

    testWidgets('the paired device gets an update ack, no new grant', (
      tester,
    ) async {
      air.send(await phoneB.hello());
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks.single['mode'], 'update');
      expect(acks.single.containsKey('group_id'), isFalse);
      expect(pairedFor, isEmpty);
    });

    testWidgets('another device, or B\'s id with another key, gets nothing', (
      tester,
    ) async {
      final stranger = _PhoneB(air, id: 'phone-c');
      await stranger.init();
      air.send(await stranger.hello());
      air.send(
        await phoneB.hello(publicKeyOverride: await stranger.publicKey()),
      );
      await tester.pump(const Duration(milliseconds: 10));
      expect(acks, isEmpty);
    });
  });

  group('photos after the exchange (#813)', () {
    final sha = 'a' * 64;
    final wanted = WantedFile(
      sha256: sha,
      name: 'menu.jpg',
      groupId: 'beach',
      groupTitle: 'Beach',
    );
    late List<String> arrived;
    late List<String> askedOfA;

    setUp(() {
      arrived = [];
      askedOfA = [];
      channel
        ..filesToAsk = ((peerId) async => [wanted])
        ..onFileArrived = (file, bytes) async {
          arrived.add('${file.name}:${bytes.join(',')}');
        }
        ..onFileRequest = (peerId, sha256) async {
          askedOfA.add('$peerId:$sha256');
          return sha256 == 'b' * 64 ? Uint8List.fromList([7, 7]) : null;
        };
    });

    /// B's answer to A's `file_get`: the photo, encrypted for A.
    Future<String> photo(List<int> bytes) async => jsonEncode({
      'type': 'file',
      'data': base64Encode(
        await SyncEnvelope.encryptBytes(phoneB.sharedKey!, bytes),
      ),
    });

    test('A gets its photo, then B gets its own, then A disconnects', () async {
      final fromA = <Map<String, dynamic>>[];
      air.onMessage = (message) async {
        switch (message['type']) {
          case 'hello':
            expect(message['files'], 1);
            phoneB.sharedKey = await phoneB.deriveWith(
              message['public_key'] as String,
            );
            final ack = jsonDecode(await phoneB.helloAck());
            air.send(jsonEncode({...ack, 'files': 1}));
          case 'sync':
            air.send(await phoneB.sync(_delta('phone-b')));
          case 'file_get':
            final asked = await phoneB.open(message);
            expect(asked['sha256'], sha);
            air.send(await photo([1, 2, 3]));
          case 'files_turn':
            // B's turn: it asks A for a photo of its own.
            air.send(
              jsonEncode({
                'type': 'file_get',
                'device_id': 'phone-b',
                'envelope': await SyncEnvelope.encrypt(phoneB.sharedKey!, {
                  'sha256': 'b' * 64,
                }),
              }),
            );
          case 'file':
            fromA.add(message);
            air.send(jsonEncode({'type': 'files_done'}));
        }
      };

      final result = await channel.syncWithPeer(_endpoint);

      expect(result.errors, 0);
      expect(arrived, ['menu.jpg:1,2,3']);
      expect(askedOfA, ['phone-b:${'b' * 64}']);
      final data = base64Decode(fromA.single['data'] as String);
      expect(await SyncEnvelope.decryptBytes(phoneB.sharedKey!, data), [7, 7]);
      expect(air.connected, isFalse, reason: 'disconnected once done');
    });

    test('a phone before 2.6 is never asked for photos', () async {
      final types = <String>[];
      answerAsAdvertiser(_delta('phone-b')); // its hello_ack has no "files"
      final answer = air.onMessage!;
      air.onMessage = (message) {
        types.add(message['type'] as String);
        answer(message);
      };

      final result = await channel.syncWithPeer(_endpoint);

      expect(result.errors, 0);
      expect(types, ['hello', 'sync']);
      expect(arrived, isEmpty);
    });

    /// Lets the encryption isolates finish (real time: they don't run on
    /// a test's fake clock).
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 150));

    group('A advertising', () {
      late List<Map<String, dynamic>> toB;
      late List<BluetoothPeerEvent> events;

      setUp(() async {
        await channel.startAdvertising(groupId: 'trip', groupTitle: 'Trip');
        air.connectFromB();
        toB = [];
        air.onMessage = toB.add;
        events = [];
        channel.events.listen(events.add);
      });

      test('done only after B\'s photos and A\'s own', () async {
        final hello = jsonDecode(await phoneB.hello());
        air.send(jsonEncode({...hello, 'files': 1}));
        await settle();
        phoneB.sharedKey = await phoneB.deriveWith(
          toB.single['public_key'] as String,
        );
        expect(toB.single['files'], 1);

        air.send(await phoneB.sync(_delta('phone-b')));
        await settle();
        expect(events.whereType<BtSyncCompleted>(), isEmpty);

        // B asks for a photo A gives, and one A doesn't.
        for (final asked in ['b' * 64, 'c' * 64]) {
          air.send(
            jsonEncode({
              'type': 'file_get',
              'device_id': 'phone-b',
              'envelope': await SyncEnvelope.encrypt(phoneB.sharedKey!, {
                'sha256': asked,
              }),
            }),
          );
          await settle();
        }
        expect(toB[toB.length - 2]['data'], isA<String>());
        expect(toB.last.containsKey('data'), isFalse);

        // B's turn is over: A asks for its own photo.
        air.send(jsonEncode({'type': 'files_turn'}));
        await settle();
        expect(toB.last['type'], 'file_get');
        air.send(await photo([4, 5]));
        await settle();

        expect(arrived, ['menu.jpg:4,5']);
        expect(toB.last['type'], 'files_done');
        expect(events.whereType<BtSyncCompleted>(), hasLength(1));
      });

      test('a stranger\'s request gets no photo', () async {
        final stranger = _PhoneB(air, id: 'phone-c');
        await stranger.init();
        stranger.sharedKey = await AesGcm.with256bits().newSecretKey();
        air.send(
          jsonEncode({
            'type': 'file_get',
            'device_id': 'phone-c',
            'envelope': await SyncEnvelope.encrypt(stranger.sharedKey!, {
              'sha256': 'b' * 64,
            }),
          }),
        );
        await settle();
        expect(toB.single, {'type': 'file'});
        expect(askedOfA, isEmpty);
      });
    });
  });

  group('nearbyPermissionsFor', () {
    test('Android 11: location only', () {
      expect(nearbyPermissionsFor(30), [Permission.location]);
    });

    test('Android 12: location and Bluetooth, no nearby Wi-Fi devices', () {
      expect(nearbyPermissionsFor(31), [
        Permission.location,
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.bluetoothAdvertise,
      ]);
      expect(
        nearbyPermissionsFor(32),
        isNot(contains(Permission.nearbyWifiDevices)),
      );
    });

    test('Android 13+: also nearby Wi-Fi devices, and still location', () {
      for (final sdk in [33, 37]) {
        expect(
          nearbyPermissionsFor(sdk),
          containsAll([Permission.location, Permission.nearbyWifiDevices]),
        );
      }
    });
  });
}
