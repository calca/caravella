import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #813, phase 2: a group's files go from phone to phone over Wi-Fi, by
/// their content's hash, encrypted with the pairing's key. Phone A is the
/// app's real [LanSyncChannel] behind a [SyncOrchestrator]; phone B speaks
/// the same HTTP protocol from this test.

// SHA-256 of "hello".
const _hello =
    '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824';

ExpenseGroup _group(
  String id, {
  String title = 'Trip',
  String? file,
  List<String> attachments = const [],
}) {
  final anna = ExpenseParticipant(id: '${id}_anna', name: 'Anna');
  final food = ExpenseCategory(id: '${id}_food', name: 'Food');
  return ExpenseGroup(
    id: id,
    title: title,
    currency: 'EUR',
    participants: [anna],
    categories: [food],
    expenses: [
      ExpenseDetails(
        id: '${id}_soup',
        name: 'Soup',
        amount: 10,
        paidBy: anna,
        category: food,
        date: DateTime(2026, 12, 1),
        attachments: attachments,
      ),
    ],
    timestamp: DateTime(2026, 12, 1),
    file: file,
    syncEnabled: true,
  );
}

/// Phone B: pairs with A (either way), asks A for files, and gives A the
/// ones in [files].
class _PhoneB {
  final _x25519 = X25519();
  late final SimpleKeyPair _keys;
  SecretKey? key;
  HttpServer? _server;

  /// The files B gives, by hash.
  final files = <String, List<int>>{};

  /// B is an app before 2.6: no `/sync/file`.
  bool old = false;

  Future<void> init() async => _keys = await _x25519.newKeyPair();

  Future<SecretKey> _derive(String publicKey) async {
    final secret = await _x25519.sharedSecretKey(
      keyPair: _keys,
      remotePublicKey: SimplePublicKey(
        base64Decode(publicKey),
        type: KeyPairType.x25519,
      ),
    );
    return Hkdf(
      hmac: Hmac.sha256(),
      outputLength: 32,
    ).deriveKey(secretKey: secret, info: utf8.encode('caravella-sync-v1'));
  }

  /// POST /pair to A, as after scanning A's QR code for [groupId].
  Future<void> pair(int port, String groupId) async {
    final (status, body) = await _post(port, '/pair', {
      'device_id': 'phone-b',
      'device_name': 'Phone B',
      'platform': 'android',
      'public_key': base64Encode((await _keys.extractPublicKey()).bytes),
      'group_id': groupId,
    });
    expect(status, 200);
    key = await _derive(_json(body)['public_key'] as String);
  }

  /// B asks A for the file [sha]: A's status and the decrypted bytes.
  Future<(int, Uint8List?)> ask(int port, String sha, {String? as}) async {
    final (status, body) = await _post(port, '/sync/file', {
      'device_id': as ?? 'phone-b',
      'envelope': await SyncEnvelope.encrypt(key!, {'sha256': sha}),
    });
    if (status != 200) return (status, null);
    return (status, await SyncEnvelope.decryptBytes(key!, body));
  }

  /// B as the phone whose QR code A scans: answers /pair and /sync/file.
  Future<int> serve() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final json = body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(body) as Map<String, dynamic>;
      final response = request.response;
      switch (request.uri.path) {
        case '/pair':
          key = await _derive(json['public_key'] as String);
          response
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'device_id': 'phone-b',
                'device_name': 'Phone B',
                'platform': 'android',
                'public_key': base64Encode(
                  (await _keys.extractPublicKey()).bytes,
                ),
              }),
            );
        case '/sync/file' when !old:
          final asked = await SyncEnvelope.decrypt(
            key!,
            json['envelope'] as String,
          );
          final bytes = files[asked['sha256']];
          if (bytes == null) {
            response
              ..statusCode = HttpStatus.notFound
              ..headers.contentType = ContentType.json
              ..write(jsonEncode({'error': 'no_file'}));
          } else {
            response.add(await SyncEnvelope.encryptBytes(key!, bytes));
          }
        default:
          response.statusCode = HttpStatus.notFound;
          response.write('Route not found');
      }
      await response.close();
    });
    return _server!.port;
  }

  Future<void> close() async => _server?.close(force: true);

  static Map<String, dynamic> _json(List<int> body) =>
      jsonDecode(utf8.decode(body)) as Map<String, dynamic>;

  static Future<(int, List<int>)> _post(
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
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
      }
      return (response.statusCode, bytes);
    } finally {
      client.close();
    }
  }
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

  /// What A's photos become when they go (see [PhotoShrinker]).
  final shrunk = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);

  File fileOnA(String name, String content) => File('${dir.path}/a/$name')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  /// A hashes its files when it builds a delta: the hashes B asks for.
  Future<void> hashed(String path) async =>
      FileRefs.of(await phoneA.database, path);

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'sync_device_id': 'phone-a',
      'sync_lan_enabled': true,
    });
    FlutterSecureStorage.setMockInitialValues({});
    DeviceKeyManager.resetForTesting();
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();

    dir = Directory.systemTemp.createTempSync('file_transfer');
    phoneA = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    lan = LanSyncChannel(
      port: 0,
      mdns: false,
      exchangeTimeout: const Duration(seconds: 2),
    );
    orchestrator = SyncOrchestrator(
      lanChannel: lan,
      syncManager: SyncManager(
        repository: phoneA,
        files: FileTransfer(
          shrinkPhoto: (_) async => shrunk,
          pathFor: (groupId, title, name) async =>
              '${dir.path}/arrived/$groupId/$name',
        ),
      ),
    );
    await orchestrator.initialize();
    phoneB = _PhoneB();
    await phoneB.init();
  });

  tearDown(() async {
    await orchestrator.dispose();
    await phoneA.close();
    await phoneB.close();
    DeviceIdentity.reset();
    dir.deleteSync(recursive: true);
  });

  group('A gives its files', () {
    setUp(() async {
      orchestrator.openInvite('trip');
    });

    test('a file of a group B was granted, encrypted for B', () async {
      final menu = fileOnA('menu.pdf', 'hello');
      await phoneA.saveGroup(_group('trip', attachments: [menu.path]));
      await hashed(menu.path);
      await phoneB.pair(lan.port, 'trip');

      final (status, bytes) = await phoneB.ask(lan.port, _hello);
      expect(status, 200);
      expect(utf8.decode(bytes!), 'hello');
    });

    test('a photo goes smaller', () async {
      final cover = fileOnA('cover.png', 'hello');
      await phoneA.saveGroup(_group('trip', file: cover.path));
      await hashed(cover.path);
      await phoneB.pair(lan.port, 'trip');

      final (status, bytes) = await phoneB.ask(lan.port, _hello);
      expect(status, 200);
      expect(bytes, shrunk);
    });

    test('nothing from a group B was not granted', () async {
      final menu = fileOnA('menu.pdf', 'hello');
      await phoneA.saveGroup(_group('trip'));
      await phoneA.saveGroup(
        _group('ski', title: 'Ski', attachments: [menu.path]),
      );
      await hashed(menu.path);
      await phoneB.pair(lan.port, 'trip');

      expect((await phoneB.ask(lan.port, _hello)).$1, HttpStatus.notFound);
    });

    test('no video, no file changed since, nothing unknown', () async {
      final video = fileOnA('walk.mp4', 'hello');
      final menu = fileOnA('menu.pdf', 'hi');
      await phoneA.saveGroup(
        _group('trip', attachments: [video.path, menu.path]),
      );
      await hashed(video.path);
      await hashed(menu.path);
      await phoneB.pair(lan.port, 'trip');
      final hi = (await FileRefs.of(await phoneA.database, menu.path))!.sha256;
      menu.writeAsStringSync('changed');
      menu.setLastModifiedSync(DateTime(2027));

      expect((await phoneB.ask(lan.port, _hello)).$1, HttpStatus.notFound);
      expect((await phoneB.ask(lan.port, hi)).$1, HttpStatus.notFound);
      expect((await phoneB.ask(lan.port, 'f' * 64)).$1, HttpStatus.notFound);
    });

    test('nothing for a phone that never paired', () async {
      final menu = fileOnA('menu.pdf', 'hello');
      await phoneA.saveGroup(_group('trip', attachments: [menu.path]));
      await hashed(menu.path);
      await phoneB.pair(lan.port, 'trip');

      final (status, _) = await phoneB.ask(lan.port, _hello, as: 'stranger');
      expect(status, HttpStatus.forbidden);
    });
  });

  group('over Bluetooth only photos (#813, phase 3)', () {
    test('A gives a photo, not a PDF', () async {
      orchestrator.openInvite('trip');
      final menu = fileOnA('menu.pdf', 'hello');
      final cover = fileOnA('cover.jpg', 'hi');
      await phoneA.saveGroup(
        _group('trip', file: cover.path, attachments: [menu.path]),
      );
      await hashed(menu.path);
      final hi = (await FileRefs.of(await phoneA.database, cover.path))!;
      await phoneB.pair(lan.port, 'trip');

      expect(await orchestrator.servePhoto('phone-b', _hello), isNull);
      expect(await orchestrator.servePhoto('phone-b', hi.sha256), shrunk);
      expect(await orchestrator.serveFile('phone-b', _hello), isNotNull);
    });

    test('A asks only for photos, and uses its own copies', () async {
      final own = fileOnA('mine.jpg', 'hello');
      await hashed(own.path);
      await phoneA.saveGroup(
        _group(
          'beach',
          title: 'Beach',
          file: 'caravella-file:${'b' * 64}/cover.jpg',
          attachments: [
            'caravella-file:${'c' * 64}/menu.pdf',
            'caravella-file:$_hello/receipt.jpg',
          ],
        ),
      );
      await SyncDao(await phoneA.database).grantGroupAccess('phone-b', 'beach');
      final arrived = orchestrator.events.firstWhere((e) => e is FilesArrived);

      final ask = await orchestrator.filesToAsk('phone-b', photosOnly: true);

      expect(ask.map((f) => f.name), ['cover.jpg']);
      expect(((await arrived) as FilesArrived).groupIds, {'beach'});
      final beach = (await phoneA.getGroupById('beach')).unwrap()!;
      expect(beach.expenses.single.attachments.last, own.path);
    });
  });

  group('A gets the files it misses', () {
    final placeholder = 'caravella-file:$_hello/menu.pdf';

    /// A scans B's code for "beach", and tries the first exchange (B
    /// answers no deltas here).
    Future<void> pairWithB() async {
      final bPort = await phoneB.serve();
      final tried = lan.events.firstWhere(
        (e) => e is SyncFailed || e is SyncCompleted,
      );
      expect(
        await lan.pairWithHost('127.0.0.1', bPort, groupId: 'beach'),
        isTrue,
      );
      await tried.timeout(const Duration(seconds: 10));
    }

    /// A has the group "beach", shared with B, whose expense's attachment
    /// and cover are only on B; A paired with B by scanning B's code.
    Future<void> sharedWithB() async {
      await phoneA.saveGroup(
        _group('beach', title: 'Beach', attachments: [placeholder]),
      );
      final db = await phoneA.database;
      await FileRefs.rememberRemote(
        db,
        const FileRef(
          sha256: _hello,
          size: 5,
          name: 'menu.pdf',
          ownerId: 'phone-b',
          ownerName: 'Bea',
        ),
      );
      await pairWithB();
    }

    Future<Map<String, Object?>> beachRow() async =>
        (await (await phoneA.database).query(
          kTableGroups,
          where: 'id = ?',
          whereArgs: ['beach'],
        )).single;

    test('a file from B takes its placeholder\'s place', () async {
      await sharedWithB();
      phoneB.files[_hello] = utf8.encode('hello');
      final before = await beachRow();
      final arrived = orchestrator.events.firstWhere((e) => e is FilesArrived);

      await orchestrator.fetchFilesFrom('phone-b');

      expect(((await arrived) as FilesArrived).groupIds, {'beach'});
      final beach = (await phoneA.getGroupById('beach')).unwrap()!;
      final path = beach.expenses.single.attachments.single;
      expect(path, '${dir.path}/arrived/beach/menu.pdf');
      expect(File(path).readAsStringSync(), 'hello');
      // Not a change to sync: the other phones know it by its hash.
      final after = await beachRow();
      expect(after['updated_at'], before['updated_at']);
      expect(after['device_id'], before['device_id']);
      // It goes on to other phones as the same file.
      final ref = (await FileRefs.of(await phoneA.database, path))!;
      expect(ref.sha256, _hello);
    });

    test('a photo that came smaller is a JPEG', () async {
      await sharedWithB();
      phoneB.files[_hello] = shrunk;
      final db = await phoneA.database;
      await db.update(
        kTableGroups,
        {'file': 'caravella-file:$_hello/cover.png'},
        where: 'id = ?',
        whereArgs: ['beach'],
      );

      await orchestrator.fetchFilesFrom('phone-b');

      final beach = (await phoneA.getGroupById('beach')).unwrap()!;
      expect(beach.file, '${dir.path}/arrived/beach/cover.jpg');
      // The same content for the attachment: placed without asking again.
      expect(beach.expenses.single.attachments.single, beach.file);
    });

    test('it counts as arriving while it comes', () async {
      await sharedWithB();
      phoneB.files[_hello] = utf8.encode('hello');
      final seen = <Set<String>>[];
      orchestrator.arrivingFiles.addListener(
        () => seen.add(orchestrator.arrivingFiles.value),
      );

      await orchestrator.fetchFilesFrom('phone-b');

      expect(seen, [
        {_hello},
        <String>{},
      ]);
    });

    test('one B doesn\'t have stops arriving', () async {
      await sharedWithB();

      await orchestrator.fetchFilesFrom('phone-b');

      expect(orchestrator.arrivingFiles.value, isEmpty);
    });

    test('a file B doesn\'t have stays a placeholder', () async {
      await sharedWithB();

      await orchestrator.fetchFilesFrom('phone-b');

      final beach = (await phoneA.getGroupById('beach')).unwrap()!;
      expect(beach.expenses.single.attachments, [placeholder]);
    });

    test('an app before 2.6 isn\'t asked again', () async {
      await sharedWithB();
      phoneB
        ..old = true
        ..files[_hello] = utf8.encode('hello');

      await orchestrator.fetchFilesFrom('phone-b');
      phoneB.old = false;
      await orchestrator.fetchFilesFrom('phone-b');

      final beach = (await phoneA.getGroupById('beach')).unwrap()!;
      expect(beach.expenses.single.attachments, [placeholder]);
    });

    test('a video isn\'t asked for', () async {
      await phoneA.saveGroup(
        _group(
          'beach',
          title: 'Beach',
          attachments: ['caravella-file:$_hello/walk.mp4'],
        ),
      );
      await pairWithB();

      expect(
        await FileTransfer().wanted(await phoneA.database, 'phone-b'),
        isEmpty,
      );
    });
  });
}
