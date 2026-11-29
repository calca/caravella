import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A phone sharing the group "trip" (see expense_merge_sync_test.dart).
class _Phone {
  _Phone(this.id, this.repo) : manager = SyncManager(repository: repo) {
    sync = SyncOrchestrator(lanChannel: LanSyncChannel(), syncManager: manager);
  }

  final String id;
  final SqliteExpenseGroupRepository repo;
  final SyncManager manager;
  late final SyncOrchestrator sync;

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
    dir = Directory.systemTemp.createTempSync('second_group_sync');
  });

  tearDown(() {
    dir.deleteSync(recursive: true);
    DeviceIdentity.reset();
  });

  ExpenseGroup group(String id, String title) => ExpenseGroup(
    id: id,
    title: title,
    currency: '€',
    participants: [ExpenseParticipant(name: 'Anna', id: '$id-anna')],
    categories: [ExpenseCategory(name: 'Food', id: '$id-food')],
    expenses: const [],
    timestamp: DateTime(2026, 11, 1),
    syncEnabled: true,
  );

  /// A second group shared with a phone already paired for the first one
  /// (its own QR code, or invited again) used to reach it only once it
  /// changed: it was older than the last exchange between the two.
  test('a second group shared with a paired phone arrives at once', () async {
    _Phone phone(String id) => _Phone(
      id,
      SqliteExpenseGroupRepository(databasePath: '${dir.path}/$id.db'),
    );
    final a = phone('phone-a');
    final b = phone('phone-b');
    addTearDown(() async {
      await a.close();
      await b.close();
    });
    for (final (p, peer) in [(a, b), (b, a)]) {
      await p.manager.start();
      await SyncDao(await p.repo.database).grantGroupAccess(peer.id, 'trip');
    }
    (await a.repo.saveGroup(group('trip', 'Norway'))).unwrap();
    (await a.repo.saveGroup(group('ski', 'Ski'))).unwrap();
    await a.settle();
    await a.syncWith(b);
    expect((await b.repo.getGroupById('ski')).unwrap(), isNull);

    // Ski shared with B now (both phones grant it, as pairing does).
    for (final (p, peer) in [(a, b), (b, a)]) {
      await SyncDao(await p.repo.database).grantGroupAccess(peer.id, 'ski');
    }
    await a.settle();
    await b.syncWith(a);

    expect((await b.repo.getGroupById('ski')).unwrap()?.title, 'Ski');
  });
}
