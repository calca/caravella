import 'dart:convert';
import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Two phones over Wi-Fi, end to end: phone A is the app's real
/// [LanSyncChannel] behind a [SyncOrchestrator] and a SQLite database
/// (without mDNS, on a free port); phone B speaks the same HTTP protocol
/// from this test, with its own id, X25519 keys and database.

ExpenseGroup _group(String id, {String title = 'Trip', int expenses = 1}) {
  final anna = ExpenseParticipant(id: '${id}_anna', name: 'Anna');
  final food = ExpenseCategory(id: '${id}_food', name: 'Food');
  return ExpenseGroup(
    id: id,
    title: title,
    currency: 'EUR',
    participants: [anna],
    categories: [food],
    expenses: [
      for (var i = 0; i < expenses; i++)
        ExpenseDetails(
          id: '${id}_e$i',
          name: 'Dinner $i',
          amount: 10.0 + i,
          paidBy: anna,
          category: food,
          date: DateTime(2026, 11, 1),
        ),
    ],
    timestamp: DateTime(2026, 11, 1),
    syncEnabled: true,
  );
}

SqliteExpenseGroupRepository _database(Directory dir, String name) =>
    SqliteExpenseGroupRepository(databasePath: '${dir.path}/$name.db');

Future<(int, Map<String, dynamic>)> _post(
  int port,
  String path,
  Map<String, dynamic> body,
) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(
      Uri.parse('http://127.0.0.1:$port$path'),
    );
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(body));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    return (
      response.statusCode,
      text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>,
    );
  } finally {
    client.close();
  }
}

/// Phone B: pairs with phone A by its QR code (host, port, group), then
/// exchanges deltas the way [LanSyncChannel] does when it starts a sync.
class _PhoneB {
  _PhoneB(this.repo, {this.id = 'phone-b'});

  final String id;
  final SqliteExpenseGroupRepository repo;
  final _x25519 = X25519();
  late final SimpleKeyPair _keys;
  SecretKey? sharedKey;

  Future<void> init() async => _keys = await _x25519.newKeyPair();

  Future<SyncDao> get _dao async => SyncDao(await repo.database);

  /// POST /pair, as after scanning A's QR code for [groupId].
  Future<int> pair(int port, String groupId) async {
    final public = await _keys.extractPublicKey();
    final (status, body) = await _post(port, '/pair', {
      'device_id': id,
      'device_name': 'Phone B',
      'platform': 'android',
      'public_key': base64Encode(public.bytes),
      'group_id': groupId,
    });
    if (status != 200) return status;

    // Same derivation as DeviceKeyManager.deriveSharedKey.
    final secret = await _x25519.sharedSecretKey(
      keyPair: _keys,
      remotePublicKey: SimplePublicKey(
        base64Decode(body['public_key'] as String),
        type: KeyPairType.x25519,
      ),
    );
    sharedKey = await Hkdf(
      hmac: Hmac.sha256(),
      outputLength: 32,
    ).deriveKey(secretKey: secret, info: utf8.encode('caravella-sync-v1'));

    final dao = await _dao;
    await dao.addPairedDevice(
      deviceId: body['device_id'] as String,
      deviceName: body['device_name'] as String,
      platform: body['platform'] as String,
    );
    await dao.grantGroupAccess(body['device_id'] as String, groupId);
    return status;
  }

  /// One exchange started by B: its delta for A, sent encrypted to
  /// /sync/delta; A's reply applied here. Returns A's HTTP status.
  Future<int> exchange(int port, {SecretKey? key}) async {
    final db = await repo.database;
    final dao = SyncDao(db);
    final mine = await DeltaBuilder(
      syncDao: dao,
      repository: repo,
    ).buildDelta(db, 'phone-a');
    final (status, body) = await _post(port, '/sync/delta', {
      'device_id': id,
      'envelope': await SyncEnvelope.encrypt(key ?? sharedKey!, {
        ...mine,
        'device_id': id,
      }),
    });
    if (status != 200) return status;
    final reply = await SyncEnvelope.decrypt(
      sharedKey!,
      body['envelope'] as String,
    );
    final result = await ConflictResolver(
      syncDao: dao,
    ).applyDelta(db, reply, 'lan');
    expect(result.errors, 0);
    return status;
  }

  /// B as the device whose QR code A scans: an HTTP server answering
  /// /pair, /sync/ping and /sync/delta like [LanSyncChannel] does (reply
  /// built before applying A's delta). Returns the port.
  Future<int> serve() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final json = body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(body) as Map<String, dynamic>;
      Map<String, dynamic> answer;
      paths.add(request.uri.path);
      switch (request.uri.path) {
        case '/sync/request' when !knowsSyncRequest:
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        case '/sync/request':
          request.response.statusCode = HttpStatus.accepted;
          await request.response.close();
          return;
        case '/sync/message' when !knowsSyncRequest:
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        case '/sync/message':
          messages.add(
            await SyncEnvelope.decrypt(sharedKey!, json['envelope'] as String),
          );
          request.response.statusCode = HttpStatus.accepted;
          await request.response.close();
          return;
        case '/pair':
          final secret = await _x25519.sharedSecretKey(
            keyPair: _keys,
            remotePublicKey: SimplePublicKey(
              base64Decode(json['public_key'] as String),
              type: KeyPairType.x25519,
            ),
          );
          sharedKey = await Hkdf(hmac: Hmac.sha256(), outputLength: 32)
              .deriveKey(
                secretKey: secret,
                info: utf8.encode('caravella-sync-v1'),
              );
          final dao = await _dao;
          await dao.addPairedDevice(
            deviceId: json['device_id'] as String,
            deviceName: json['device_name'] as String,
            platform: json['platform'] as String,
          );
          await dao.grantGroupAccess(
            json['device_id'] as String,
            json['group_id'] as String,
          );
          answer = {
            'device_id': id,
            'device_name': 'Phone B',
            'platform': 'android',
            'public_key': base64Encode((await _keys.extractPublicKey()).bytes),
          };
        case '/sync/ping':
          answer = {'device_id': id};
        default: // /sync/delta
          if (hang) return;
          if (forgotA case final inReplyTo?) {
            final delta = await SyncEnvelope.decrypt(
              sharedKey!,
              json['envelope'] as String,
            );
            request.response
              ..statusCode = HttpStatus.forbidden
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'error': 'not_paired',
                  'notice': await SyncEnvelope.encrypt(sharedKey!, {
                    'forgotten': true,
                    'device_id': id,
                    'in_reply_to': inReplyTo(delta['timestamp'] as int),
                  }),
                }),
              );
            await request.response.close();
            return;
          }
          if (refuse case (final status, final error)) {
            request.response
              ..statusCode = status
              ..headers.contentType = ContentType.json
              ..write(jsonEncode(error));
            await request.response.close();
            return;
          }
          final db = await repo.database;
          final dao = SyncDao(db);
          final reply = await DeltaBuilder(
            syncDao: dao,
            repository: repo,
          ).buildDelta(db, 'phone-a');
          final delta = await SyncEnvelope.decrypt(
            sharedKey!,
            json['envelope'] as String,
          );
          await ConflictResolver(syncDao: dao).applyDelta(db, delta, 'lan');
          answer = {
            'device_id': id,
            'envelope': await SyncEnvelope.encrypt(sharedKey!, {
              ...reply,
              'device_id': id,
            }),
          };
      }
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer));
      await request.response.close();
    });
    return _server!.port;
  }

  HttpServer? _server;

  /// How B's server answers /sync/delta: normally, never (its app frozen
  /// halfway), or with this HTTP error and body.
  bool hang = false;
  (int, Map<String, dynamic>)? refuse;

  /// The paths A asked B's server for, in order.
  final paths = <String>[];

  /// The messages A sent B (`/sync/message`), decrypted.
  final messages = <Map<String, dynamic>>[];

  /// B sends A a message, as [LanSyncChannel.sendMessage] does; B's
  /// server port, when it serves, goes with it. Returns A's status.
  Future<int> message(int port, Map<String, dynamic> message) async {
    final (status, _) = await _post(port, '/sync/message', {
      'device_id': id,
      if (_server != null) 'port': _server!.port,
      'envelope': await SyncEnvelope.encrypt(sharedKey!, message),
    });
    return status;
  }

  /// Whether B is on 2.6 and answers /sync/request (false: 404, as 2.5).
  bool knowsSyncRequest = true;

  /// B forgot A: /sync/delta answers 403 with a "forgotten" notice whose
  /// `in_reply_to` is this function of the request's `timestamp` (the
  /// identity for a genuine notice).
  int Function(int)? forgotA;

  /// One delta sent by B, for a raw look at A's answer: status, body and
  /// the delta's `timestamp`.
  Future<(int, Map<String, dynamic>, int)> send(
    int port, {
    SecretKey? key,
  }) async {
    final db = await repo.database;
    final mine = await DeltaBuilder(
      syncDao: SyncDao(db),
      repository: repo,
    ).buildDelta(db, 'phone-a');
    final (status, body) = await _post(port, '/sync/delta', {
      'device_id': id,
      'envelope': await SyncEnvelope.encrypt(key ?? sharedKey!, {
        ...mine,
        'device_id': id,
      }),
    });
    return (status, body, mine['timestamp'] as int);
  }

  Future<void> close() async {
    await _server?.close(force: true);
    await repo.close();
  }

  Future<ExpenseGroup?> group(String id) async =>
      (await repo.getGroupById(id)).unwrap();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The test binding answers every HttpClient request with 400; these
  // phones talk over real localhost sockets.
  HttpOverrides.global = null;
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late SqliteExpenseGroupRepository phoneA;
  late LanSyncChannel lan;
  late SyncOrchestrator orchestrator;
  late _PhoneB phoneB;

  int port() => lan.port;
  Future<ExpenseGroup?> onA(String id) async =>
      (await phoneA.getGroupById(id)).unwrap();
  Future<void> later() => Future<void>.delayed(const Duration(milliseconds: 5));

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'sync_device_id': 'phone-a',
      'sync_lan_enabled': true,
    });
    FlutterSecureStorage.setMockInitialValues({});
    DeviceKeyManager.resetForTesting();
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();

    dir = Directory.systemTemp.createTempSync('lan_two_peer');
    phoneA = _database(dir, 'a');
    lan = LanSyncChannel(
      port: 0,
      mdns: false,
      exchangeTimeout: const Duration(seconds: 2),
    );
    orchestrator = SyncOrchestrator(
      lanChannel: lan,
      syncManager: SyncManager(repository: phoneA),
    );
    await orchestrator.initialize();
    expect(lan.isActive, isTrue);
    // A shows the invitations B scans.
    orchestrator.openInvite('trip');
    orchestrator.openInvite('ski');

    phoneB = _PhoneB(_database(dir, 'b'));
    await phoneB.init();
    await phoneA.saveGroup(_group('trip'));
    await phoneA.saveGroup(_group('ski', title: 'Ski'));
  });

  tearDown(() async {
    await orchestrator.dispose();
    await phoneA.close();
    await phoneB.close();
    DeviceIdentity.reset();
    dir.deleteSync(recursive: true);
  });

  test(
    'pairing grants the group and the first exchange brings it to B',
    () async {
      expect(await phoneB.pair(port(), 'trip'), 200);

      final dao = SyncDao(await phoneA.database);
      expect(await dao.isPaired('phone-b'), isTrue);

      expect(await phoneB.exchange(port()), 200);
      final trip = await phoneB.group('trip');
      expect(trip?.title, 'Trip');
      expect(trip?.expenses.single.name, 'Dinner 0');
      // Only the group B paired for.
      expect(await phoneB.group('ski'), isNull);
    },
  );

  test('one exchange carries changes both ways', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.pair(port(), 'ski');
    await phoneB.exchange(port());
    await later();

    // A adds an expense to the trip, B renames the ski group.
    await phoneA.saveGroup(_group('trip', expenses: 2));
    final ski = (await phoneB.group('ski'))!;
    await phoneB.repo.saveGroup(ski.copyWith(title: 'Ski week'));
    await later();

    expect(await phoneB.exchange(port()), 200);
    expect((await phoneB.group('trip'))?.expenses, hasLength(2));
    expect((await onA('ski'))?.title, 'Ski week');
  });

  test(
    'the same group changed on both: the newer change wins on both',
    () async {
      await phoneB.pair(port(), 'trip');
      await phoneB.exchange(port());
      await later();

      await phoneA.saveGroup(_group('trip', title: 'Trip (A)'));
      await later();
      final trip = (await phoneB.group('trip'))!;
      await phoneB.repo.saveGroup(trip.copyWith(title: 'Trip (B)'));
      await later();

      await phoneB.exchange(port());
      expect((await onA('trip'))?.title, 'Trip (B)');
      expect((await phoneB.group('trip'))?.title, 'Trip (B)');
    },
  );

  test('a phone that never paired is refused', () async {
    final stranger = _PhoneB(_database(dir, 'c'), id: 'phone-c');
    await stranger.init();
    await stranger.repo.saveGroup(_group('trip', title: 'Hijacked'));
    stranger.sharedKey = await AesGcm.with256bits().newSecretKey();

    expect(await stranger.exchange(port()), HttpStatus.forbidden);
    expect((await onA('trip'))?.title, 'Trip');
    await stranger.repo.close();
  });

  test('a delta encrypted with the wrong key is refused', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();
    final trip = (await phoneB.group('trip'))!;
    await phoneB.repo.saveGroup(trip.copyWith(title: 'Tampered'));

    final wrong = await AesGcm.with256bits().newSecretKey();
    expect(await phoneB.exchange(port(), key: wrong), HttpStatus.forbidden);
    expect((await onA('trip'))?.title, 'Trip');
  });

  test('after A revokes the group, nothing about it goes either way', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();

    await orchestrator.revokeGroupAccess('phone-b', 'trip');
    // B's change is the newer one: only the revoked grant keeps it out.
    await phoneA.saveGroup(_group('trip', title: 'From A'));
    await later();
    final trip = (await phoneB.group('trip'))!;
    await phoneB.repo.saveGroup(trip.copyWith(title: 'From B'));
    await later();

    expect(await phoneB.exchange(port()), 200);
    expect((await onA('trip'))?.title, 'From A');
    expect((await phoneB.group('trip'))?.title, 'From B');
    // A skipped B's copy without a problem to fix, and told B: B stopped
    // sharing the group with A and kept its copy.
    expect(orchestrator.problems, isEmpty);
    final dao = SyncDao(await phoneB.repo.database);
    expect(await dao.isGroupGranted('phone-a', 'trip'), isFalse);
    final db = await phoneB.repo.database;
    final next = await DeltaBuilder(
      syncDao: dao,
      repository: phoneB.repo,
    ).buildDelta(db, 'phone-a');
    expect(next['groups'], isEmpty);
  });

  test('sharing the group again lifts the revocation', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();
    await orchestrator.revokeGroupAccess('phone-b', 'trip');
    final aDao = SyncDao(await phoneA.database);
    expect(await aDao.getRevokedGroupIds('phone-b'), ['trip']);

    orchestrator.openInvite('trip');
    expect(await phoneB.pair(port(), 'trip'), 200);

    expect(await aDao.getRevokedGroupIds('phone-b'), isEmpty);
    expect(await aDao.isGroupGranted('phone-b', 'trip'), isTrue);
  });

  test('a phone A forgot is told so, signed with the pairing key', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();

    await orchestrator.removePairedDevice('phone-b');
    final (status, body, sentAt) = await phoneB.send(port());

    expect(status, HttpStatus.forbidden);
    expect(body['error'], 'not_paired');
    final notice = await SyncEnvelope.decrypt(
      phoneB.sharedKey!,
      body['notice'] as String,
    );
    expect(notice, {
      'forgotten': true,
      'device_id': 'phone-a',
      'in_reply_to': sentAt,
    });
  });

  test('no notice for a request A can\'t read', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await orchestrator.removePairedDevice('phone-b');

    final wrong = await AesGcm.with256bits().newSecretKey();
    final (status, body, _) = await phoneB.send(port(), key: wrong);

    expect(status, HttpStatus.forbidden);
    expect(body.containsKey('notice'), isFalse);
  });

  test('a group deleted on A is deleted on B', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();

    await phoneA.deleteGroup('trip');
    await phoneB.exchange(port());
    expect(await phoneB.group('trip'), isNull);
  });

  test(
    'A scans B\'s code: pairing and the first sync bring B\'s group',
    () async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();

      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      expect(
        await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach'),
        isTrue,
      );
      await synced.timeout(const Duration(seconds: 10));

      expect(await SyncDao(await phoneA.database).isPaired('phone-b'), isTrue);
      expect((await onA('beach'))?.expenses.single.name, 'Dinner 0');
      // A's other groups stay on A.
      expect(await phoneB.group('trip'), isNull);
    },
  );

  group('requestLanSync', () {
    /// A paired with B by scanning B's code (B in A's peers), first sync
    /// done.
    Future<void> pairedWithServedB() async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach');
      await synced.timeout(const Duration(seconds: 10));
    }

    Future<void> addExpenseOnA() async {
      final beach = (await onA('beach'))!;
      await phoneA.saveGroup(
        beach.copyWith(
          expenses: [
            ...beach.expenses,
            beach.expenses.first.copyWith(id: 'beach_new', name: 'Ice cream'),
          ],
        ),
      );
    }

    test('a change here reaches a known peer without Update now', () async {
      await pairedWithServedB();
      await addExpenseOnA();

      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      orchestrator.requestLanSync(delay: Duration.zero);
      await synced.timeout(const Duration(seconds: 10));

      final names = (await phoneB.group('beach'))!.expenses.map((e) => e.name);
      expect(names, contains('Ice cream'));
    });

    test('requests close together make one exchange', () async {
      await pairedWithServedB();
      await addExpenseOnA();

      var exchanges = 0;
      final sub = lan.events.listen((e) {
        if (e is SyncStarted) exchanges++;
      });
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      for (var i = 0; i < 3; i++) {
        orchestrator.requestLanSync(delay: const Duration(milliseconds: 50));
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      // On a slow machine the exchange can still be running: closing B's
      // database under it failed the test.
      await synced.timeout(const Duration(seconds: 10));
      await sub.cancel();

      expect(exchanges, 1);
    });

    test('the same phone found twice at once: one exchange', () async {
      await pairedWithServedB();
      await addExpenseOnA();

      var exchanges = 0;
      final sub = lan.events.listen((e) {
        if (e is SyncStarted) exchanges++;
      });
      await Future.wait([lan.syncKnownPeers(), lan.syncKnownPeers()]);
      await later();
      await sub.cancel();

      expect(exchanges, 1);
      final names = (await phoneB.group('beach'))!.expenses.map((e) => e.name);
      expect(names, contains('Ice cream'));
    });

    test('with Wi-Fi sync off, nothing is exchanged', () async {
      await pairedWithServedB();
      await lan.setEnabled(false);
      await addExpenseOnA();

      var exchanges = 0;
      final sub = lan.events.listen((e) {
        if (e is SyncStarted) exchanges++;
      });
      orchestrator.requestLanSync(delay: Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await sub.cancel();

      expect(exchanges, 0);
      final names = (await phoneB.group('beach'))!.expenses.map((e) => e.name);
      expect(names, isNot(contains('Ice cream')));
    });
  });
  group('pairing only while the invitation is open', () {
    test('a group without an open invitation is refused', () async {
      expect(await phoneB.pair(port(), 'beach'), HttpStatus.forbidden);
      expect(await SyncDao(await phoneA.database).isPaired('phone-b'), isFalse);
    });

    test('closing the invitation refuses it again', () async {
      orchestrator.closeInvite('trip');
      expect(await phoneB.pair(port(), 'trip'), HttpStatus.forbidden);
    });

    test('an expired invitation is refused', () async {
      orchestrator.openInvite('trip', validFor: const Duration(seconds: -1));
      expect(orchestrator.isInviteOpen('trip'), isFalse);
      expect(await phoneB.pair(port(), 'trip'), HttpStatus.forbidden);
    });

    test('a QR code built here opens it', () async {
      orchestrator.closeInvite('trip');
      final payload = await orchestrator.buildOwnPairingPayload(
        groupId: 'trip',
        groupTitle: 'Trip',
      );
      // No Wi-Fi address on the test machine: no code, nothing opened.
      expect(orchestrator.isInviteOpen('trip'), payload != null);
    });
  });

  group('history', () {
    test('B starts: one entry on A, with what was sent and received', () async {
      await phoneB.pair(port(), 'trip');
      await phoneB.exchange(port());
      await later();

      final history = await orchestrator.getHistory();
      expect(history, hasLength(1));
      expect(history.single['channel'], 'lan');
      expect(history.single['sent'], 1); // the trip
      expect(history.single['applied'], 0);
    });

    test('A starts: one entry on A, with what was sent and received', () async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach');
      await synced.timeout(const Duration(seconds: 10));
      await later();

      final history = await orchestrator.getHistory();
      expect(history, hasLength(1));
      expect(history.single['peerId'], 'phone-b');
      expect(history.single['applied'], 1); // the beach
      expect(history.single['sent'], 0);
    });

    test('Bluetooth exchanges are recorded as Bluetooth', () async {
      await phoneB.pair(port(), 'trip');
      final dao = SyncDao(await phoneA.database);
      await orchestrator.handleIncomingDelta({
        'schema': DeltaBuilder.schemaVersion,
        'device_id': 'phone-b',
        'timestamp': 1,
        'groups': <Object>[],
        'deleted_groups': <Object>[],
      }, 'phone-b');
      await later();
      final history = await orchestrator.getHistory();
      expect(history.single['channel'], 'bluetooth');
      expect(await dao.getLastSyncTime('phone-b'), isNotNull);
    });
  });

  group('when B misbehaves', () {
    Future<int> pairedWithServedB() async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach');
      await synced.timeout(const Duration(seconds: 10));
      return bPort;
    }

    test('a phone that stops answering is dropped, and the next exchange '
        'still runs', () async {
      await pairedWithServedB();
      phoneB.hang = true;

      final failed = orchestrator.events.firstWhere((e) => e is SyncFailed);
      orchestrator.requestLanSync(delay: Duration.zero);
      final event = await failed.timeout(const Duration(seconds: 10));
      expect((event as SyncFailed).unreachable, isTrue);
      expect(event.peerId, 'phone-b');

      phoneB.hang = false;
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      orchestrator.requestLanSync(delay: Duration.zero);
      await synced.timeout(const Duration(seconds: 10));
    });

    test('a phone that forgot this one asks to pair again', () async {
      await pairedWithServedB();
      phoneB.refuse = (HttpStatus.forbidden, {'error': 'not_paired'});

      final failed = orchestrator.events.firstWhere((e) => e is SyncFailed);
      orchestrator.requestLanSync(delay: Duration.zero);
      final event = await failed.timeout(const Duration(seconds: 10));
      expect((event as SyncFailed).reason, SyncProblemReason.notPaired);
    });

    test('a phone that forgot this one is forgotten here too', () async {
      await pairedWithServedB();
      phoneB.forgotA = (sentAt) => sentAt;

      final forgot = orchestrator.events.firstWhere(
        (e) => e is PeerForgotThisDevice,
      );
      orchestrator.requestLanSync(delay: Duration.zero);
      final event = await forgot.timeout(const Duration(seconds: 10));

      expect((event as PeerForgotThisDevice).deviceName, 'Phone B');
      expect(await orchestrator.getPairedDevices(), isEmpty);
      expect(orchestrator.problems, isEmpty);
      expect((await onA('beach'))?.title, 'Beach', reason: 'the copy stays');
    });

    test('a notice for another request is not believed', () async {
      await pairedWithServedB();
      phoneB.forgotA = (sentAt) => sentAt - 1; // replayed

      final failed = orchestrator.events.firstWhere((e) => e is SyncFailed);
      orchestrator.requestLanSync(delay: Duration.zero);
      final event = await failed.timeout(const Duration(seconds: 10));

      expect((event as SyncFailed).reason, SyncProblemReason.notPaired);
      expect(await orchestrator.getPairedDevices(), hasLength(1));
    });

    test('two phones, one frozen: the other is updated at once', () async {
      await pairedWithServedB();
      final phoneC = _PhoneB(_database(dir, 'c'), id: 'phone-c');
      await phoneC.init();
      await phoneC.repo.saveGroup(_group('lake', title: 'Lake'));
      final cPort = await phoneC.serve();
      addTearDown(phoneC.close);
      final paired = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-c',
      );
      await lan.pairWithHost('127.0.0.1', cPort, groupId: 'lake');
      await paired.timeout(const Duration(seconds: 10));
      phoneB.hang = true; // B frozen halfway

      final watch = Stopwatch()..start();
      final fromC = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-c',
      );
      await lan.syncKnownPeers().timeout(const Duration(seconds: 10));
      await fromC.timeout(const Duration(seconds: 10));
      // C isn't kept waiting behind B's exchange timeout (2 s here).
      expect(watch.elapsed, lessThan(const Duration(seconds: 4)));
    });

    test('any other error is the peer\'s', () async {
      await pairedWithServedB();
      phoneB.refuse = (HttpStatus.internalServerError, {'error': 'boom'});

      final failed = orchestrator.events.firstWhere((e) => e is SyncFailed);
      orchestrator.requestLanSync(delay: Duration.zero);
      final event = await failed.timeout(const Duration(seconds: 10));
      expect((event as SyncFailed).reason, SyncProblemReason.peerError);
    });

    test('Update now exchanges with a known phone without restarting the '
        'server', () async {
      await pairedWithServedB();
      final before = lan.port;

      final synced = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-b',
      );
      await orchestrator.triggerManualSync('lan');
      await synced.timeout(const Duration(seconds: 10));
      expect(lan.isActive, isTrue);
      expect(lan.port, before);
    });
  });

  test('the group\'s state uses the latest exchange, logged or not', () async {
    await phoneB.pair(port(), 'trip');
    await phoneB.exchange(port());
    await later();
    // B changes the trip: A's history has an entry for it.
    final trip = (await phoneB.group('trip'))!;
    await phoneB.repo.saveGroup(trip.copyWith(title: 'Trip (B)'));
    await later();
    await phoneB.exchange(port());
    expect(await orchestrator.getHistory(groupId: 'trip'), isNotEmpty);

    // Two days on, an exchange that brought nothing for the trip: only in
    // the sync log.
    final later2d = DateTime.now().add(const Duration(days: 2));
    await (await phoneA.database)
        .insert(SqliteExpenseGroupRepository.tableSyncLog, {
          'peer_id': 'phone-b',
          'channel': 'lan',
          'synced_at': later2d.millisecondsSinceEpoch,
          'delta_sent': 0,
          'delta_recv': 0,
        });
    final status = await orchestrator.getGroupSyncStatus(
      'trip',
      now: later2d.add(const Duration(hours: 1)),
    );
    expect(status.health, GroupSyncHealth.ok);
  });

  test('a port already taken: Wi-Fi sync starts on a free one', () async {
    final taken = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final other = LanSyncChannel(port: taken.port, mdns: false);
    try {
      await other.start(onDelta: (_, _, {sent}) async => {});
      expect(other.isActive, isTrue);
      expect(other.port, isNot(taken.port));
      final client = HttpClient();
      final request = await client.getUrl(
        Uri.parse('http://127.0.0.1:${other.port}/sync/ping'),
      );
      expect((await request.close()).statusCode, 200);
      client.close();
    } finally {
      await other.stop();
      other.dispose();
      await taken.close();
    }
  });

  group('who starts the exchange', () {
    /// B, with a device id smaller than A's, paired with A (B serves).
    Future<_PhoneB> smallerB({bool knowsSyncRequest = true}) async {
      final b = _PhoneB(_database(dir, 'b0'), id: 'phone-0')
        ..knowsSyncRequest = knowsSyncRequest;
      await b.init();
      await b.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await b.serve();
      addTearDown(b.close);
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach');
      await synced.timeout(const Duration(seconds: 10));
      b.paths.clear();
      return b;
    }

    test('A, with the larger id, asks B to start it', () async {
      final b = await smallerB();

      await lan.syncKnownPeers();

      expect(b.paths, contains('/sync/request'));
      expect(b.paths, isNot(contains('/sync/delta')));
    });

    test('a phone before 2.6 (no /sync/request): A starts it', () async {
      final b = await smallerB(knowsSyncRequest: false);

      final synced = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-0',
      );
      await lan.syncKnownPeers();
      await synced.timeout(const Duration(seconds: 10));

      expect(b.paths, containsAllInOrder(['/sync/request', '/sync/delta']));
    });

    test('asked by a paired phone, A starts the exchange with it', () async {
      final b = _PhoneB(_database(dir, 'bz'), id: 'phone-z');
      await b.init();
      final bPort = await b.serve();
      addTearDown(b.close);
      expect(await b.pair(port(), 'trip'), 200);
      await b.exchange(port());
      b.paths.clear();

      final synced = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-z',
      );
      final (status, _) = await _post(port(), '/sync/request', {
        'device_id': 'phone-z',
        'port': bPort,
      });
      expect(status, HttpStatus.accepted);
      await synced.timeout(const Duration(seconds: 10));
      expect(b.paths, contains('/sync/delta'));
    });

    test('a phone that isn\'t paired can\'t ask', () async {
      final (status, body) = await _post(port(), '/sync/request', {
        'device_id': 'phone-x',
        'port': 1,
      });
      expect(status, HttpStatus.forbidden);
      expect(body['error'], 'not_paired');
    });
  });

  group('size limits', () {
    test('a pairing request over 64 KB is refused', () async {
      final (status, body) = await _post(port(), '/pair', {
        'device_id': 'phone-x',
        'public_key': 'k',
        'group_id': 'trip',
        'padding': 'x' * (LanSyncChannel.maxSmallBodyBytes + 1),
      });
      expect(status, HttpStatus.requestEntityTooLarge);
      expect(body['error'], 'too_large');
    });

    test('a delta over the limit is refused before reading it', () async {
      await orchestrator.dispose();
      lan = LanSyncChannel(port: 0, mdns: false, maxDeltaBytes: 16 * 1024);
      orchestrator = SyncOrchestrator(
        lanChannel: lan,
        syncManager: SyncManager(repository: phoneA),
      );
      await orchestrator.initialize();
      orchestrator.openInvite('trip');
      expect(await phoneB.pair(port(), 'trip'), 200);

      final (status, body) = await _post(port(), '/sync/delta', {
        'device_id': 'phone-b',
        'envelope': 'x' * (32 * 1024),
      });
      expect(status, HttpStatus.requestEntityTooLarge);
      expect(body['error'], 'too_large');
      expect(
        await phoneB.exchange(port()),
        200,
        reason: 'a normal one is fine',
      );
    });
  });

  group('sharing another group with a paired device (#808)', () {
    /// A scanned B's QR code for "beach" (B serves): A knows B's address.
    Future<void> pairedWithServedBShared() async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();
      final synced = orchestrator.events.firstWhere((e) => e is SyncCompleted);
      await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach');
      await synced.timeout(const Duration(seconds: 10));
    }

    test('B offers a group: A keeps it until answered', () async {
      expect(await phoneB.pair(port(), 'trip'), 200);
      final changed = orchestrator.events.firstWhere(
        (e) => e is GroupOffersChanged && e.received != null,
      );

      expect(
        await phoneB.message(port(), {
          'type': 'group_offer',
          'group_id': 'beach',
          'group_title': 'Beach',
          'device_name': 'Phone B',
          'people': 3,
          'expenses': 12,
        }),
        HttpStatus.accepted,
      );

      final offer = (await changed as GroupOffersChanged).received!;
      expect(offer.groupTitle, 'Beach');
      expect(offer.people, 3);
      expect(await orchestrator.getGroupOffers(), hasLength(1));
    });

    test('A accepts: B is told, A grants the group', () async {
      await phoneB.repo.saveGroup(_group('beach', title: 'Beach'));
      final bPort = await phoneB.serve();
      expect(await phoneB.pair(port(), 'trip'), 200);
      await phoneB.message(port(), {
        'type': 'group_offer',
        'group_id': 'beach',
        'group_title': 'Beach',
      });
      final offer = (await orchestrator.getGroupOffers()).single;
      expect(bPort, isPositive);

      expect(
        await orchestrator.acceptGroupOffer(offer),
        GroupOfferResult.delivered,
      );

      expect(phoneB.messages.single, {
        'type': 'group_offer_reply',
        'group_id': 'beach',
        'accepted': true,
      });
      final dao = SyncDao(await phoneA.database);
      expect(await dao.isGroupGranted('phone-b', 'beach'), isTrue);
      expect(await orchestrator.getGroupOffers(), isEmpty);
    });

    test('A declines: the offer goes, B is told', () async {
      await phoneB.serve();
      expect(await phoneB.pair(port(), 'trip'), 200);
      await phoneB.message(port(), {
        'type': 'group_offer',
        'group_id': 'beach',
        'group_title': 'Beach',
      });
      final offer = (await orchestrator.getGroupOffers()).single;

      await orchestrator.declineGroupOffer(offer);

      expect(phoneB.messages.single['accepted'], isFalse);
      final dao = SyncDao(await phoneA.database);
      expect(await dao.isGroupGranted('phone-b', 'beach'), isFalse);
      expect(await orchestrator.getGroupOffers(), isEmpty);
    });

    test('A offers: B accepts and gets the group', () async {
      await pairedWithServedBShared();
      expect(
        await orchestrator.offerGroup('phone-b', (await onA('ski'))!),
        GroupOfferResult.delivered,
      );
      expect(phoneB.messages.single['type'], 'group_offer');
      expect(phoneB.messages.single['group_title'], 'Ski');
      expect(
        orchestrator.sentOfferState('phone-b', 'ski'),
        GroupOfferState.pending,
      );

      // B accepts: it grants A the group, then answers.
      await SyncDao(
        await phoneB.repo.database,
      ).grantGroupAccess('phone-a', 'ski');
      final synced = orchestrator.events.firstWhere(
        (e) => e is SyncCompleted && e.result.peerId == 'phone-b',
      );
      expect(
        await phoneB.message(port(), {
          'type': 'group_offer_reply',
          'group_id': 'ski',
          'accepted': true,
        }),
        HttpStatus.accepted,
      );
      await synced.timeout(const Duration(seconds: 10));

      expect(orchestrator.sentOfferState('phone-b', 'ski'), isNull);
      expect((await phoneB.group('ski'))?.title, 'Ski');
    });

    test('an answer to an offer A never made is refused', () async {
      expect(await phoneB.pair(port(), 'trip'), 200);

      expect(
        await phoneB.message(port(), {
          'type': 'group_offer_reply',
          'group_id': 'ski',
          'accepted': true,
        }),
        HttpStatus.unprocessableEntity,
      );
      final dao = SyncDao(await phoneA.database);
      expect(await dao.isGroupGranted('phone-b', 'ski'), isFalse);
    });

    test('a phone that isn\'t paired can\'t offer', () async {
      final stranger = _PhoneB(_database(dir, 'x'), id: 'phone-x');
      await stranger.init();
      stranger.sharedKey = await AesGcm.with256bits().newSecretKey();
      expect(
        await stranger.message(port(), {
          'type': 'group_offer',
          'group_id': 'g',
          'group_title': 'G',
        }),
        HttpStatus.forbidden,
      );
      expect(await orchestrator.getGroupOffers(), isEmpty);
      await stranger.repo.close();
    });

    test('a phone on 2.5 doesn\'t know offers: unsupported', () async {
      await pairedWithServedBShared();
      phoneB.knowsSyncRequest = false; // no /sync/message either

      expect(
        await orchestrator.offerGroup('phone-b', (await onA('ski'))!),
        GroupOfferResult.unsupported,
      );
      expect(orchestrator.sentOfferState('phone-b', 'ski'), isNull);
    });
  });
}
