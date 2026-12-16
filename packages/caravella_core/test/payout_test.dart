import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #876: how each person gets paid — PayPal, Revolut, Satispay, IBAN.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Payout way(PayoutKind kind, String input) => Payout.parse(kind, input)!;

  group('typed or pasted', () {
    test('PayPal: a name or a whole link', () {
      expect(Payout.parse(PayoutKind.paypal, 'AnnaRossi')?.value, 'AnnaRossi');
      expect(
        Payout.parse(
          PayoutKind.paypal,
          ' https://www.paypal.me/AnnaRossi/42EUR ',
        )?.value,
        'AnnaRossi',
      );
      expect(
        Payout.parse(PayoutKind.paypal, 'paypal.com/paypalme/anna')?.value,
        'anna',
      );
      expect(Payout.parse(PayoutKind.paypal, 'anna rossi'), isNull);
      expect(Payout.parse(PayoutKind.paypal, ''), isNull);
    });

    test('Revolut: @tag or revolut.me link', () {
      expect(Payout.parse(PayoutKind.revolut, '@anna.r')?.value, 'anna.r');
      expect(
        Payout.parse(PayoutKind.revolut, 'https://revolut.me/annar')?.value,
        'annar',
      );
      expect(Payout.parse(PayoutKind.revolut, '@'), isNull);
    });

    test('Satispay: a phone number', () {
      expect(
        Payout.parse(PayoutKind.satispay, '+39 347 123-4567')?.value,
        '+393471234567',
      );
      expect(Payout.parse(PayoutKind.satispay, '12'), isNull);
      expect(Payout.parse(PayoutKind.satispay, 'anna'), isNull);
    });

    test('IBAN: checked, stored without spaces, shown by four', () {
      final it = way(PayoutKind.iban, 'it60 x054 2811 1010 0000 0123 456');
      expect(it.value, 'IT60X0542811101000000123456');
      expect(it.display, 'IT60 X054 2811 1010 0000 0123 456');
      expect(
        Payout.parse(PayoutKind.iban, 'GB82 WEST 1234 5698 7654 32'),
        isNotNull,
      );
      // One digit wrong, or too short.
      expect(
        Payout.parse(PayoutKind.iban, 'IT60 X054 2811 1010 0000 0123 457'),
        isNull,
      );
      expect(Payout.parse(PayoutKind.iban, 'IT60'), isNull);
    });
  });

  test('links: PayPal with the amount, Revolut the profile, none to copy', () {
    final paypal = way(PayoutKind.paypal, 'AnnaRossi');
    expect(
      paypal.link(amount: 42, currencyCode: 'EUR').toString(),
      'https://paypal.me/AnnaRossi/42.00EUR',
    );
    expect(
      paypal.link(amount: 42.5).toString(),
      'https://paypal.me/AnnaRossi/42.50',
    );
    expect(paypal.link().toString(), 'https://paypal.me/AnnaRossi');
    expect(
      way(PayoutKind.revolut, '@annar').link(amount: 42).toString(),
      'https://revolut.me/annar',
    );
    expect(way(PayoutKind.satispay, '3471234567').link(amount: 42), isNull);
    expect(
      way(PayoutKind.iban, 'GB82WEST12345698765432').link(amount: 42),
      isNull,
    );
  });

  test('a reminder line for each way', () {
    expect(
      way(
        PayoutKind.paypal,
        'AnnaRossi',
      ).reminderLine(amount: 42, currencyCode: 'EUR', holder: 'Anna'),
      'PayPal: paypal.me/AnnaRossi/42.00EUR',
    );
    expect(
      way(
        PayoutKind.iban,
        'GB82WEST12345698765432',
      ).reminderLine(amount: 42, holder: 'Anna'),
      'IBAN: GB82 WEST 1234 5698 7654 32 (Anna)',
    );
    expect(
      way(PayoutKind.satispay, '3471234567').reminderLine(holder: 'Anna'),
      'Satispay: 3471234567',
    );
  });

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final annaWays = [
    way(PayoutKind.paypal, 'AnnaRossi'),
    way(PayoutKind.iban, 'GB82WEST12345698765432'),
  ];
  ExpenseGroup trip({
    Map<String, List<Payout>> payouts = const {},
    String title = 'Norway',
    List<ExpenseParticipant>? people,
  }) => ExpenseGroup(
    id: 'trip',
    title: title,
    currency: '€',
    participants: people ?? [anna, luca],
    expenses: const [],
    timestamp: DateTime(2026, 12, 1),
    syncEnabled: true,
    payouts: payouts,
  );

  test('JSON: always the key, even empty; bad entries left out', () {
    expect(trip().toJson()['payouts'], isEmpty);
    final back = ExpenseGroup.fromJson(
      trip(payouts: {'anna': annaWays}).toJson(),
    );
    expect(back.payoutsOf('anna'), annaWays);
    expect(back.payoutsOf('luca'), isEmpty);
    expect(
      payoutsFromJson({
        'anna': [
          {'kind': 'paypal', 'value': 'not valid!'},
          {'kind': 'cash', 'value': 'x'},
          {'kind': 'satispay', 'value': '3471234567'},
        ],
        'luca': [],
      }),
      {
        'anna': [way(PayoutKind.satispay, '3471234567')],
      },
    );
  });

  group('database and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('payouts');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });

    tearDown(() async {
      await repo.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('saved and read back; a person who leaves takes theirs', () async {
      (await repo.saveGroup(trip(payouts: {'anna': annaWays}))).unwrap();
      final g = (await repo.getGroupById('trip')).unwrap()!;
      expect(g.payoutsOf('anna'), annaWays);
      (await repo.saveGroup(g.copyWith(participants: [luca]))).unwrap();
      expect((await repo.getGroupById('trip')).unwrap()!.payouts, isEmpty);
    });

    Future<ExpenseGroup> receive(Map<String, dynamic> json) async {
      final db = await repo.database;
      final dao = SyncDao(db);
      await dao.grantGroupAccess('pixel', 'trip');
      final later = SyncClock.nowMs() + 1000;
      await ConflictResolver(syncDao: dao).applyDelta(db, {
        'schema': 3,
        'device_id': 'pixel',
        'device_name': 'Pixel 9',
        'timestamp': later,
        'groups': [
          {
            ...json,
            '_sync': {
              'device_id': 'pixel',
              'updated_at': later,
              'meta_updated_at': later,
              'sync_version': 2,
              'deleted': false,
              'expenses': const <String, int>{},
            },
          },
        ],
        'deleted_groups': const [],
      }, 'lan');
      return (await repo.getGroupById('trip')).unwrap()!;
    }

    test('a 2.6 peer\'s copy, without the key, keeps ours', () async {
      (await repo.saveGroup(trip(payouts: {'anna': annaWays}))).unwrap();
      final g = await receive(
        trip(title: 'Norway 2027').toJson()..remove('payouts'),
      );
      expect(g.title, 'Norway 2027');
      expect(g.payoutsOf('anna'), annaWays);
    });

    test('a 2.7 peer that removed them all: removed here too', () async {
      (await repo.saveGroup(trip(payouts: {'anna': annaWays}))).unwrap();
      final g = await receive(trip(title: 'Norway 2027').toJson());
      expect(g.title, 'Norway 2027');
      expect(g.payouts, isEmpty);
    });

    test('a 2.7 peer\'s new ones arrive', () async {
      (await repo.saveGroup(trip())).unwrap();
      final g = await receive(trip(payouts: {'luca': annaWays}).toJson());
      expect(g.payoutsOf('luca'), annaWays);
    });
  });

  test('a v19 database upgrades with no payouts, then keeps them', () async {
    final dir = Directory.systemTemp.createTempSync('payouts_v19');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/expense_groups.db';
    final db = await databaseFactoryFfi.openDatabase(path);
    await createSqliteSchema(db);
    await db.execute('ALTER TABLE groups DROP COLUMN payouts');
    await db.insert('groups', {
      'id': 'trip',
      'title': 'Norway',
      'currency': '€',
      'timestamp': DateTime(2026, 12, 1).millisecondsSinceEpoch,
    });
    await db.insert('participants', {
      'id': 'anna',
      'group_id': 'trip',
      'name': 'Anna',
    });
    await db.setVersion(19);
    await db.close();

    final repo = SqliteExpenseGroupRepository(databasePath: path);
    addTearDown(repo.close);
    final g = (await repo.getGroupById('trip')).unwrap()!;
    expect(g.payouts, isEmpty);
    (await repo.saveGroup(g.copyWith(payouts: {'anna': annaWays}))).unwrap();
    expect(
      (await repo.getGroupById('trip')).unwrap()!.payoutsOf('anna'),
      annaWays,
    );
  });
}
