import 'dart:async';
import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _anna = ExpenseParticipant(name: 'Anna', id: 'anna');
final _food = ExpenseCategory(name: 'Food', id: 'food');

/// A phone sharing the group "trip" (see expense_merge_sync_test.dart).
class _Phone {
  _Phone(this.id, this.repo) : manager = SyncManager(repository: repo) {
    sync = SyncOrchestrator(lanChannel: LanSyncChannel(), syncManager: manager);
    _sub = manager.events.listen((e) {
      if (e is SyncCompleted) archivedHere.addAll(e.result.archivedGroupIds);
    });
  }

  final String id;
  final SqliteExpenseGroupRepository repo;
  final SyncManager manager;
  late final SyncOrchestrator sync;
  late final StreamSubscription<SyncEvent> _sub;

  /// The groups exchanges archived on this phone.
  final archivedHere = <String>{};

  Future<Map<String, dynamic>> _handle(
    Map<String, dynamic> delta,
    _Phone from,
  ) => sync.handleIncomingDelta(
    delta.isEmpty ? delta : {...delta, 'device_id': from.id},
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

  Future<void> edit(ExpenseGroup Function(ExpenseGroup) change) async {
    (await repo.saveGroup(change(await trip()))).unwrap();
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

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
  late _Phone a;
  late _Phone b;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone'});
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    dir = Directory.systemTemp.createTempSync('archive_pin_sync');
    _Phone phone(String id) => _Phone(
      id,
      SqliteExpenseGroupRepository(databasePath: '${dir.path}/$id.db'),
    );
    a = phone('phone-a');
    b = phone('phone-b');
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
    for (final phone in [a, b]) {
      await phone.manager.start();
      await phone.repo.saveGroup(trip);
      await SyncDao(
        await phone.repo.database,
      ).grantGroupAccess(phone == a ? b.id : a.id, 'trip');
    }
    await a.syncWith(b);
  });

  tearDown(() async {
    await a.close();
    await b.close();
    dir.deleteSync(recursive: true);
    DeviceIdentity.reset();
  });

  for (final startedByA in [true, false]) {
    final who = startedByA ? 'A' : 'B';
    test('archiving on A archives on B, started by $who', () async {
      (await a.repo.archiveGroup('trip')).unwrap();
      await a.settle();

      startedByA ? await a.syncWith(b) : await b.syncWith(a);

      expect((await b.trip()).archived, isTrue);
      expect(b.archivedHere, {'trip'});
      expect(a.archivedHere, isEmpty);
    });
  }

  test('unarchiving on B reaches A', () async {
    (await a.repo.archiveGroup('trip')).unwrap();
    await a.settle();
    await a.syncWith(b);

    (await b.repo.unarchiveGroup('trip')).unwrap();
    await b.settle();
    await b.syncWith(a);

    expect((await a.trip()).archived, isFalse);
    expect((await b.trip()).archived, isFalse);
  });

  test('archiving an archived group changes nothing', () async {
    (await a.repo.archiveGroup('trip')).unwrap();
    final db = await a.repo.database;
    Future<int> updatedAt() async =>
        (await db.query(
              kTableGroups,
              where: "id = 'trip'",
            )).single['updated_at']
            as int;
    final before = await updatedAt();
    await a.settle();

    (await a.repo.archiveGroup('trip')).unwrap();

    expect(await updatedAt(), before);
  });

  test('a pin stays on its phone', () async {
    (await a.repo.setPinnedGroup('trip')).unwrap();
    await a.edit((g) => g.copyWith(title: 'Norway 2026'));

    await a.syncWith(b);

    expect((await b.trip()).title, 'Norway 2026');
    expect((await b.trip()).pinned, isFalse);
    expect((await a.trip()).pinned, isTrue);

    await b.edit((g) => g.copyWith(title: 'Norway trip'));
    await b.syncWith(a);

    expect((await a.trip()).title, 'Norway trip');
    expect((await a.trip()).pinned, isTrue);
  });

  test(
    'the notification and the automatic place stay on their phone',
    () async {
      await a.edit(
        (g) => g.copyWith(
          title: 'Norway 2026',
          notificationEnabled: true,
          autoLocationEnabled: true,
        ),
      );

      await a.syncWith(b);

      final onB = await b.trip();
      expect(onB.title, 'Norway 2026');
      expect(onB.notificationEnabled, isFalse);
      expect(onB.autoLocationEnabled, isFalse);
    },
  );

  test('archiving a pinned group on the other phone unpins it here', () async {
    (await b.repo.setPinnedGroup('trip')).unwrap();
    (await a.repo.archiveGroup('trip')).unwrap();
    await a.settle();

    await a.syncWith(b);

    expect((await b.trip()).archived, isTrue);
    expect((await b.trip()).pinned, isFalse);
  });

  test('a group shared for the first time arrives unpinned', () async {
    final ski = ExpenseGroup(
      id: 'ski',
      title: 'Ski',
      currency: '€',
      participants: [ExpenseParticipant(name: 'Anna', id: 'anna-ski')],
      categories: [ExpenseCategory(name: 'Food', id: 'food-ski')],
      expenses: const [],
      timestamp: DateTime(2026, 11, 2),
      syncEnabled: true,
      pinned: true,
      notificationEnabled: true,
    );
    (await a.repo.saveGroup(ski)).unwrap();
    for (final (phone, peer) in [(a, b), (b, a)]) {
      await SyncDao(await phone.repo.database).grantGroupAccess(peer.id, 'ski');
    }
    await a.settle();

    await a.syncWith(b);

    final onB = (await b.repo.getGroupById('ski')).unwrap()!;
    expect(onB.pinned, isFalse);
    expect(onB.notificationEnabled, isFalse);
  });
}
