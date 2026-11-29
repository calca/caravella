import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The sync history survives a restart (#810): it used to live only in
/// memory and was empty after every one.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone-a'});
    FlutterSecureStorage.setMockInitialValues({});
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    dir = Directory.systemTemp.createTempSync('sync_history_persisted');
  });

  tearDown(() {
    DeviceIdentity.reset();
    dir.deleteSync(recursive: true);
  });

  Future<(SqliteExpenseGroupRepository, SyncOrchestrator)> start() async {
    final repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    final orchestrator = SyncOrchestrator(
      lanChannel: LanSyncChannel(mdns: false, port: 0),
      syncManager: SyncManager(repository: repo),
    );
    await orchestrator.initialize();
    return (repo, orchestrator);
  }

  Map<String, dynamic> emptyDelta(String from) => {
    'schema': 2,
    'device_id': from,
    'device_name': 'Pixel 9',
    'timestamp': SyncClock.nowMs(),
    'groups': const [],
    'deleted_groups': const [],
  };

  test('an exchange is still in the history after a restart', () async {
    var (repo, orchestrator) = await start();
    await orchestrator.handleIncomingDelta(emptyDelta('phone-b'), 'phone-b');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await orchestrator.getHistory(), hasLength(1));
    await orchestrator.dispose();
    await repo.close();

    (repo, orchestrator) = await start();
    final history = await orchestrator.getHistory();
    expect(history, hasLength(1));
    expect(history.single['peerId'], 'phone-b');
    expect(history.single['peerName'], 'Pixel 9');
    expect(history.single['channel'], 'bluetooth');
    expect(history.single['failed'], isFalse);
    await orchestrator.dispose();
    await repo.close();
  });

  test('it keeps the latest ${SyncDao.maxHistory} entries', () async {
    final (repo, orchestrator) = await start();
    final dao = SyncDao(await repo.database);
    for (var i = 0; i < SyncDao.maxHistory + 5; i++) {
      await dao.insertHistoryEntry(
        at: i,
        channel: 'lan',
        peerId: 'p$i',
        applied: 0,
        skipped: 0,
        sent: 0,
        errors: 0,
        failed: false,
        groupIds: const [],
      );
    }
    final rows = await dao.getHistoryEntries(limit: 1000);
    expect(rows, hasLength(SyncDao.maxHistory));
    expect(rows.first['peer_id'], 'p${SyncDao.maxHistory + 4}');
    await orchestrator.dispose();
    await repo.close();
  });
}
