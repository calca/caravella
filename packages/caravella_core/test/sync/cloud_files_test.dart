import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #813, phase 4: the groups' files on Google Drive, one blob per content
/// hash next to the shards, for the user's own devices.

// SHA-256 of "hello".
const _hello =
    '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824';

/// The account's `appDataFolder`, in memory: shards and blobs.
class _FakeDrive extends CloudRelayChannel {
  final shards = <String, String>{};
  final blobs = <String, (List<int>, DateTime)>{};
  final uploaded = <String>[];

  @override
  String get channelName => 'cloud';

  @override
  bool get carriesFiles => true;

  @override
  Future<void> uploadShard(String deviceId, String jsonPayload) async =>
      shards[deviceId] = jsonPayload;

  @override
  Future<List<String>> downloadAllShards() async => shards.values.toList();

  @override
  Future<Map<String, DateTime>> listBlobs() async => {
    for (final MapEntry(:key, :value) in blobs.entries) key: value.$2,
  };

  @override
  Future<void> uploadBlob(String sha256, List<int> bytes) async {
    uploaded.add(sha256);
    blobs[sha256] = (bytes, DateTime.now().toUtc());
  }

  @override
  Future<Uint8List?> downloadBlob(String sha256) async {
    final blob = blobs[sha256];
    return blob == null ? null : Uint8List.fromList(blob.$1);
  }

  @override
  Future<void> deleteBlob(String sha256) async => blobs.remove(sha256);

  @override
  Future<void> start({required CloudSyncCycle cycle}) async {}

  @override
  Future<void> stop() async {}
}

ExpenseGroup _group(
  String id, {
  String? file,
  List<String> attachments = const [],
}) {
  final anna = ExpenseParticipant(name: 'Anna', id: '${id}_p');
  final food = ExpenseCategory(name: 'Food', id: '${id}_c');
  return ExpenseGroup(
    id: id,
    title: 'Trip',
    currency: '€',
    participants: [anna],
    categories: [food],
    expenses: [
      ExpenseDetails(
        id: '${id}_e',
        name: 'Dinner',
        category: food,
        amount: 30,
        paidBy: anna,
        date: DateTime(2026, 11, 1),
        attachments: attachments,
      ),
    ],
    timestamp: DateTime(2026, 11, 1),
    file: file,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late SqliteExpenseGroupRepository phone;
  late _FakeDrive drive;
  late SyncOrchestrator orchestrator;
  final shrunk = Uint8List.fromList([0xFF, 0xD8, 0xFF, 9]);

  File file(String name, String content) => File('${dir.path}/own/$name')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'sync_device_id': 'phone-a',
      'sync_cloud_enabled': true,
    });
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    dir = Directory.systemTemp.createTempSync('cloud_files');
    phone = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    drive = _FakeDrive();
    orchestrator = SyncOrchestrator(
      lanChannel: LanSyncChannel(mdns: false),
      syncManager: SyncManager(
        repository: phone,
        files: FileTransfer(
          shrinkPhoto: (_) async => shrunk,
          pathFor: (groupId, title, name) async =>
              '${dir.path}/arrived/$groupId/$name',
        ),
      ),
      cloudChannel: drive,
    );
    await orchestrator.initialize();
  });

  tearDown(() async {
    await orchestrator.dispose();
    await phone.close();
    DeviceIdentity.reset();
    dir.deleteSync(recursive: true);
  });

  test('its own files go up once: a photo smaller, no video', () async {
    final cover = file('cover.png', 'cover');
    final menu = file('menu.pdf', 'hello');
    final video = file('walk.mp4', 'video');
    await phone.saveGroup(
      _group('trip', file: cover.path, attachments: [menu.path, video.path]),
    );

    await orchestrator.cloudFilesNow();
    await orchestrator.cloudFilesNow();

    expect(drive.uploaded, hasLength(2), reason: 'not uploaded again');
    expect(utf8.decode(drive.blobs[_hello]!.$1), 'hello');
    final coverHash = drive.uploaded.firstWhere((h) => h != _hello);
    expect(drive.blobs[coverHash]!.$1, shrunk);
  });

  test('a file only a placeholder here comes down from Drive', () async {
    await phone.saveGroup(
      _group('trip', attachments: ['caravella-file:$_hello/menu.pdf']),
    );
    drive.blobs[_hello] = (utf8.encode('hello'), DateTime.now().toUtc());
    final arrived = orchestrator.events.firstWhere((e) => e is FilesArrived);

    await orchestrator.cloudFilesNow();

    expect(((await arrived) as FilesArrived).groupIds, {'trip'});
    final trip = (await phone.getGroupById('trip')).unwrap()!;
    final path = trip.expenses.single.attachments.single;
    expect(File(path).readAsStringSync(), 'hello');
    expect(drive.uploaded, isEmpty, reason: 'Drive has it already');
  });

  test('a file no group uses goes, a month after its upload', () async {
    final old = DateTime.now().toUtc().subtract(const Duration(days: 31));
    final recent = DateTime.now().toUtc().subtract(const Duration(days: 2));
    await phone.saveGroup(
      _group('trip', attachments: ['caravella-file:${'a' * 64}/menu.pdf']),
    );
    drive.blobs
      ..['a' * 64] = (utf8.encode('used'), old)
      ..['b' * 64] = (utf8.encode('unused, old'), old)
      ..['c' * 64] = (utf8.encode('unused, recent'), recent);

    await orchestrator.cloudFilesNow();

    expect(drive.blobs.keys, unorderedEquals(['a' * 64, 'c' * 64]));
  });

  test('a Drive cycle syncs the files after it', () async {
    final menu = file('menu.pdf', 'hello');
    await phone.saveGroup(_group('trip', attachments: [menu.path]));

    final result = await orchestrator.syncCloudNow();
    expect(result.errors, 0);
    await orchestrator.cloudFilesNow(); // joins the run the cycle started

    expect(drive.blobs.keys, [_hello]);
  });
}
