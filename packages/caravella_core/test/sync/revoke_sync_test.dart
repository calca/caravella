import 'dart:async';
import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _anna = ExpenseParticipant(name: 'Anna', id: 'anna');
final _food = ExpenseCategory(name: 'Food', id: 'food');

/// A phone sharing the group "trip" (see expense_merge_sync_test.dart).
/// [old] makes it an app before 2.6: it ignores `revoked_groups`.
class _Phone {
  _Phone(this.id, this.repo, {this.old = false})
    : manager = SyncManager(repository: repo) {
    sync = SyncOrchestrator(lanChannel: LanSyncChannel(), syncManager: manager);
    _sub = manager.events.listen((e) {
      if (e is SyncCompleted) results.add(e.result);
    });
  }

  final String id;
  final bool old;
  final SqliteExpenseGroupRepository repo;
  final SyncManager manager;
  late final SyncOrchestrator sync;
  late final StreamSubscription<SyncEvent> _sub;

  /// What each exchange applied here.
  final results = <SyncResult>[];

  Future<SyncDao> get dao async => SyncDao(await repo.database);

  Future<Map<String, dynamic>> _handle(
    Map<String, dynamic> delta,
    _Phone from,
  ) => sync.handleIncomingDelta(
    delta.isEmpty
        ? delta
        : {
            for (final e in delta.entries)
              if (!(old && e.key == 'revoked_groups')) e.key: e.value,
            'device_id': from.id,
          },
    from.id,
  );

  Future<void> syncWith(_Phone peer) async {
    final mine = await _handle(const {}, peer);
    final theirs = await peer._handle(mine, this);
    await _handle(theirs, peer);
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  Future<ExpenseGroup> trip() async =>
      (await repo.getGroupById('trip')).unwrap()!;

  Future<void> rename(String title) async {
    (await repo.saveGroup((await trip()).copyWith(title: title))).unwrap();
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  Future<void> close() async {
    await _sub.cancel();
    await repo.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone'});
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    dir = Directory.systemTemp.createTempSync('revoke_sync');
  });

  tearDown(() {
    dir.deleteSync(recursive: true);
    DeviceIdentity.reset();
  });

  /// A and B sharing "trip", after a first exchange.
  Future<(_Phone, _Phone)> phones({bool oldB = false}) async {
    _Phone phone(String id, {bool old = false}) => _Phone(
      id,
      SqliteExpenseGroupRepository(databasePath: '${dir.path}/$id.db'),
      old: old,
    );
    final a = phone('phone-a');
    final b = phone('phone-b', old: oldB);
    final trip = ExpenseGroup(
      id: 'trip',
      title: 'Norway',
      currency: '€',
      participants: [_anna],
      categories: [_food],
      expenses: const [],
      timestamp: DateTime(2026, 11, 1),
      syncEnabled: true,
    );
    for (final (phone, peer) in [(a, b), (b, a)]) {
      await phone.manager.start();
      await phone.repo.saveGroup(trip);
      await (await phone.dao).grantGroupAccess(peer.id, 'trip');
    }
    await a.syncWith(b);
    a.results.clear();
    b.results.clear();
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    return (a, b);
  }

  for (final startedByA in [true, false]) {
    final who = startedByA ? 'A' : 'B';
    test('A takes the group off B: B stops sharing it, keeps its copy, '
        'started by $who', () async {
      final (a, b) = await phones();
      await a.manager.revokeGroupAccess(b.id, 'trip');
      await b.rename('From B');

      startedByA ? await a.syncWith(b) : await b.syncWith(a);

      expect(await (await b.dao).isGroupGranted(a.id, 'trip'), isFalse);
      expect(b.results.expand((r) => r.unsharedGroupIds), ['trip']);
      expect((await b.trip()).title, 'From B');
      expect((await a.trip()).title, 'Norway');
      expect(a.results.expand((r) => r.problems), isEmpty);

      // Said once: the next exchange has nothing to say.
      b.results.clear();
      await b.syncWith(a);
      expect(b.results.expand((r) => r.unsharedGroupIds), isEmpty);
    });
  }

  test(
    'a phone before 2.6 keeps sending the group: skipped, no problem',
    () async {
      final (a, b) = await phones(oldB: true);
      await a.manager.revokeGroupAccess(b.id, 'trip');
      await b.rename('From B');

      await b.syncWith(a);
      await b.rename('From B again');
      await a.syncWith(b);

      expect(await (await b.dao).isGroupGranted(a.id, 'trip'), isTrue);
      expect((await a.trip()).title, 'Norway');
      expect(a.results.expand((r) => r.problems), isEmpty);
      expect(a.results.every((r) => r.errors == 0), isTrue);
    },
  );

  test('a group never shared with the peer is still a problem', () async {
    final (a, b) = await phones();
    await (await a.dao).revokeGroupAccess(b.id, 'trip');
    await (await a.dao).grantGroupAccess(b.id, 'trip');
    await (await a.dao).removePairedDevice(b.id);
    await (await a.dao).addPairedDevice(
      deviceId: b.id,
      deviceName: 'B',
      platform: 'android',
    );
    await b.rename('From B');

    await b.syncWith(a);

    expect(a.results.expand((r) => r.problems).map((p) => p.reason), [
      SyncProblemReason.notShared,
    ]);
    expect(await (await a.dao).getRevokedGroupIds(b.id), isEmpty);
  });

  // #895: the shared dot goes with the last device.
  group('the last device gone: the group is local again', () {
    test('taken off here: local on both phones, an event for Home', () async {
      final (a, b) = await phones();
      final events = <SyncEvent>[];
      final sub = a.sync.events.listen(events.add);
      addTearDown(sub.cancel);

      await a.sync.revokeGroupAccess(b.id, 'trip');
      await Future<void>.delayed(Duration.zero);

      expect((await a.trip()).syncEnabled, isFalse);
      expect(events.whereType<GroupsNoLongerShared>().single.groupIds, {
        'trip',
      });

      await b.syncWith(a);
      expect((await b.trip()).syncEnabled, isFalse);
    });

    test('another device still shares it: still shared', () async {
      final (a, b) = await phones();
      await (await a.dao).grantGroupAccess('phone-c', 'trip');

      expect(await a.manager.revokeGroupAccess(b.id, 'trip'), isEmpty);
      expect((await a.trip()).syncEnabled, isTrue);
    });

    test('the device forgotten: local again', () async {
      final (a, b) = await phones();
      final events = <SyncEvent>[];
      final sub = a.sync.events.listen(events.add);
      addTearDown(sub.cancel);

      await a.sync.removePairedDevice(b.id);
      await Future<void>.delayed(Duration.zero);

      expect((await a.trip()).syncEnabled, isFalse);
      expect(events.whereType<GroupsNoLongerShared>(), hasLength(1));
    });

    test('paired again for it: shared once more', () async {
      final (a, b) = await phones();
      await a.manager.revokeGroupAccess(b.id, 'trip');
      expect((await a.trip()).syncEnabled, isFalse);

      // A grant alone doesn't share a group (the sync_enabled boundary).
      await a.manager.grantGroupAccess(b.id, 'trip');
      expect((await a.trip()).syncEnabled, isFalse);

      await a.sync.handlePairingCompleted(b.id, 'B', 'android', 'trip');
      expect((await a.trip()).syncEnabled, isTrue);
    });
  });
}
