import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _anna = ExpenseParticipant(name: 'Anna', id: 'anna');
final _luca = ExpenseParticipant(name: 'Luca', id: 'luca');
final _food = ExpenseCategory(name: 'Food', id: 'food');

ExpenseDetails _expense(String id, {List<String>? sharedWith}) =>
    ExpenseDetails(
      id: id,
      name: id,
      category: _food,
      amount: 12,
      paidBy: _anna,
      date: DateTime(2026, 12, 9),
      sharedWith: sharedWith,
    );

/// A phone sharing "trip". With [legacy] it answers as 2.5 did: a delta in
/// a newer format is refused (and the answer is still sent, 200), and its
/// own deltas have no split, `reads` or `acked`.
class _Phone {
  _Phone(this.id, this.repo) : manager = SyncManager(repository: repo) {
    sync = SyncOrchestrator(lanChannel: LanSyncChannel(), syncManager: manager);
  }

  final String id;
  final SqliteExpenseGroupRepository repo;
  final SyncManager manager;
  late final SyncOrchestrator sync;
  bool legacy = false;

  /// How many deltas this phone refused for their format.
  int refused = 0;

  Map<String, dynamic> _asLegacy(Map<String, dynamic> delta) {
    if (delta.isEmpty) return delta;
    final out = {...delta}
      ..remove('reads')
      ..remove(DeltaBuilder.knowsSplitsKey)
      ..remove('acked')
      ..['schema'] = 2;
    out['groups'] = [
      for (final g in (delta['groups'] as List).cast<Map<String, dynamic>>())
        {
          ...g,
          'expenses': [
            for (final e in (g['expenses'] as List).cast<Map>())
              Map<String, dynamic>.from(e)
                ..remove('sharedWith')
                ..remove('split')
                ..remove('payers'),
          ],
        },
    ];
    return out;
  }

  Future<Map<String, dynamic>> _handle(
    Map<String, dynamic> delta,
    _Phone from, {
    int? sent,
  }) async {
    final incoming = delta.isEmpty ? delta : {...delta, 'device_id': from.id};
    if (legacy && (incoming['schema'] as int? ?? 1) > 2) {
      // 2.5: the newer delta can't be read; its own goes back anyway.
      refused++;
      return sent != null
          ? const {}
          : _asLegacy(await manager.getOutgoingDelta(from.id));
    }
    final answer = await sync.handleIncomingDelta(
      incoming,
      from.id,
      channel: 'lan',
    );
    return legacy ? _asLegacy(answer) : answer;
  }

  /// One exchange started by this phone (as the Wi-Fi channel runs it).
  Future<void> syncWith(_Phone peer) async {
    final mine = await _handle(const {}, peer);
    final theirs = await peer._handle(mine, this);
    await _handle(theirs, peer, sent: 1);
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  Future<ExpenseGroup> trip() async =>
      (await repo.getGroupById('trip')).unwrap()!;

  Future<ExpenseDetails?> expense(String id) async =>
      (await trip()).expenses.where((e) => e.id == id).firstOrNull;

  Future<void> edit(ExpenseGroup Function(ExpenseGroup) change) async {
    (await repo.saveGroup(change(await trip()))).unwrap();
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  Future<int> groupsInNextDelta(_Phone peer) async =>
      ((await manager.getOutgoingDelta(peer.id))['groups'] as List).length;
}

/// Mixed versions (found on the phones on 2026-12-09): a change the other
/// phone can't read must not be lost, an upgrade sends everything once,
/// and a split kept against an older copy goes back to it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late _Phone s25;
  late _Phone pixel;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone'});
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    dir = Directory.systemTemp.createTempSync('mixed_versions');
    _Phone phone(String id) => _Phone(
      id,
      SqliteExpenseGroupRepository(databasePath: '${dir.path}/$id.db'),
    );
    s25 = phone('s25');
    pixel = phone('pixel');
    final trip = ExpenseGroup(
      id: 'trip',
      title: 'Prova',
      currency: '€',
      participants: [_anna, _luca],
      categories: [_food],
      expenses: [_expense('hotel'), _expense('dinner')],
      timestamp: DateTime(2026, 12, 1),
      syncEnabled: true,
    );
    for (final (phone, peer) in [(s25, pixel), (pixel, s25)]) {
      await phone.manager.start();
      await phone.repo.saveGroup(trip);
      await SyncDao(
        await phone.repo.database,
      ).grantGroupAccess(peer.id, 'trip');
    }
  });

  tearDown(() async {
    await s25.repo.close();
    await pixel.repo.close();
    dir.deleteSync(recursive: true);
  });

  /// Until both phones have the same copy: their first copies were saved
  /// apart, so the first exchanges merge them.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await s25.syncWith(pixel);
      await pixel.syncWith(s25);
    }
  }

  test('a split a 2.5 phone refused is sent again, and lands after its '
      'upgrade', () async {
    pixel.legacy = true;
    await s25.syncWith(pixel);
    await s25.syncWith(pixel);
    await s25.edit(
      (g) => g.copyWith(
        expenses: [
          ...g.expenses,
          _expense('pizza', sharedWith: ['luca']),
        ],
      ),
    );

    await s25.syncWith(pixel);
    expect(pixel.refused, 1);
    expect(await pixel.expense('pizza'), isNull);
    // Not delivered: still in the next delta (before 2.6 it was lost here).
    expect(await s25.groupsInNextDelta(pixel), 1);
    await s25.syncWith(pixel);
    expect(pixel.refused, 2, reason: 'refused again: it asks to update');

    pixel.legacy = false; // the Pixel is updated
    await s25.syncWith(pixel);
    expect((await pixel.expense('pizza'))?.sharedWith, ['luca']);
  });

  test('what a 2.5 phone reads is delivered once', () async {
    pixel.legacy = true;
    await s25.syncWith(pixel);
    await s25.edit(
      (g) => g.copyWith(expenses: [...g.expenses, _expense('taxi')]),
    );
    await s25.syncWith(pixel);
    expect(await pixel.expense('taxi'), isNotNull);
    expect(await s25.groupsInNextDelta(pixel), 0);
  });

  test(
    '2.6 phones acknowledge: nothing is sent twice once both read it',
    () async {
      await settle();
      expect(await s25.groupsInNextDelta(pixel), 0);
      expect(await pixel.groupsInNextDelta(s25), 0);
    },
  );

  test('a delta the other phone did not apply is not acknowledged', () async {
    await settle();
    await s25.edit(
      (g) => g.copyWith(expenses: [...g.expenses, _expense('taxi')]),
    );
    // Built, but never reached the Pixel (the request failed).
    await s25.manager.getOutgoingDelta(pixel.id);
    await pixel.syncWith(s25); // the Pixel's acked is from before the taxi
    expect(await s25.groupsInNextDelta(pixel), 1);
  });

  test('after the upgrade (no state yet) and after pairing again, the '
      'first delta is a full one', () async {
    await settle();
    expect(await s25.groupsInNextDelta(pixel), 0);

    final dao = SyncDao(await s25.repo.database);
    await dao.removePairedDevice(pixel.id);
    // Paired again for the group: granted and shared once more, as
    // SyncOrchestrator.handlePairingCompleted does (the last device
    // forgotten made it local, #895).
    await dao.grantGroupAccess(pixel.id, 'trip');
    await dao.shareAgain('trip');
    expect(await s25.groupsInNextDelta(pixel), 1);
  });

  test('a split kept against a 2.5 copy goes back to it: both phones end '
      'with the same expense', () async {
    pixel.legacy = true;
    await s25.syncWith(pixel);
    // The S25 makes the dinner for Luca only; the Pixel (2.5) refuses it.
    await s25.edit(
      (g) => g.copyWith(
        expenses: [
          for (final e in g.expenses)
            e.id == 'dinner' ? e.copyWith(sharedWith: ['luca']) : e,
        ],
      ),
    );
    await s25.syncWith(pixel);
    // The Pixel renames the dinner and sends it, without the split.
    await pixel.edit(
      (g) => g.copyWith(
        expenses: [
          for (final e in g.expenses)
            e.id == 'dinner' ? e.copyWith(name: 'Dinner by the lake') : e,
        ],
      ),
    );
    // ignore: avoid_print
    await pixel.syncWith(s25);
    final mine = (await s25.expense('dinner'))!;
    expect(mine.name, 'Dinner by the lake');
    expect(mine.sharedWith, ['luca']);

    pixel.legacy = false;
    await s25.syncWith(pixel);
    await pixel.syncWith(s25);
    final theirs = (await pixel.expense('dinner'))!;
    expect(theirs.name, 'Dinner by the lake');
    expect(theirs.sharedWith, ['luca']);
    expect(
      computeBalances(await pixel.trip()),
      computeBalances(await s25.trip()),
    );
  });
}
