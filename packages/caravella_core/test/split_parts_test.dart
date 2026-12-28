import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #878 and #879: an expense split in unequal parts, or paid by several
/// people.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sofia = ExpenseParticipant(name: 'Sofia', id: 'sofia');
  final people = [anna, luca, marco, sofia];
  final home = ExpenseCategory(name: 'Home', id: 'home');

  ExpenseDetails expense(
    double amount, {
    String id = 'e',
    ExpenseParticipant? paidBy,
    ExpenseSplit? split,
    Map<String, int>? payers,
    List<String>? sharedWith,
  }) => ExpenseDetails(
    id: id,
    name: id,
    category: home,
    amount: amount,
    paidBy: paidBy ?? anna,
    date: DateTime(2026, 12, 19),
    split: split,
    payers: payers,
    sharedWith: sharedWith,
  );

  ExpenseGroup trip(List<ExpenseDetails> expenses) => ExpenseGroup(
    id: 'trip',
    title: 'Trip',
    currency: '€',
    participants: people,
    categories: [home],
    expenses: expenses,
    timestamp: DateTime(2026, 12, 1),
    syncEnabled: true,
  );

  final rent = ExpenseSplit(SplitMode.shares, {
    'anna': 200,
    'luca': 100,
    'marco': 100,
    'sofia': 50,
  });

  group('allocateCents', () {
    test('adds up to the total, the odd cents to who lost the most', () {
      expect(allocateCents(1000, {'a': 1, 'b': 1, 'c': 1}), {
        'a': 334,
        'b': 333,
        'c': 333,
      });
      expect(allocateCents(1000, {'a': 200, 'b': 100}), {'a': 667, 'b': 333});
    });

    test('the order people are in does not matter', () {
      expect(allocateCents(100, {'c': 1, 'b': 1, 'a': 1})['a'], 34);
    });

    test('money in is the mirror; nobody gets nothing', () {
      expect(allocateCents(-1000, {'a': 200, 'b': 100}), {
        'a': -667,
        'b': -333,
      });
      expect(allocateCents(1000, {}), isEmpty);
    });

    test('always exact, whatever the weights', () {
      for (var cents = 1; cents < 500; cents += 7) {
        for (final w in [
          {'a': 3333, 'b': 3333, 'c': 3334},
          {'a': 1, 'b': 999983},
          {'a': 50, 'b': 100, 'c': 200, 'd': 700},
        ]) {
          final got = allocateCents(cents, w);
          expect(got.values.reduce((a, b) => a + b), cents);
        }
      }
    });
  });

  group('balances', () {
    test('shares: 2, 1, 1 and a half of 900 €', () {
      final g = trip([expense(900, split: rent)]);
      expect(g.expenses.single.sharesAmong(people), {
        'anna': 400,
        'luca': 200,
        'marco': 200,
        'sofia': 100,
      });
      expect(computeBalances(g), {
        'anna': 500,
        'luca': -200,
        'marco': -200,
        'sofia': -100,
      });
    });

    test('percent and exact amounts, without someone', () {
      final g = trip([
        expense(
          50,
          id: 'p',
          split: ExpenseSplit(SplitMode.percent, {'anna': 7000, 'luca': 3000}),
        ),
        expense(
          84,
          id: 'a',
          paidBy: luca,
          split: ExpenseSplit(SplitMode.amounts, {
            'anna': 2800,
            'luca': 3100,
            'marco': 2500,
          }),
        ),
      ]);
      expect(computeBalances(g), {
        'anna': 50 - 35 - 28,
        'luca': 84 - 15 - 31,
        'marco': -25,
        'sofia': 0,
      });
    });

    test('several payers: each is credited what they paid', () {
      final g = trip([
        expense(84, payers: {'anna': 5000, 'marco': 3400}),
      ]);
      expect(computeBalances(g), {
        'anna': 29,
        'luca': -21,
        'marco': 13,
        'sofia': -21,
      });
      expect(g.getParticipantTotals(), {
        'anna': 50,
        'luca': 0,
        'marco': 34,
        'sofia': 0,
      });
    });

    test('mixed with equal thirds, everything settles to zero', () {
      final g = trip([
        expense(100, id: '1', sharedWith: ['anna', 'luca', 'marco']),
        expense(10, id: '2', paidBy: sofia, split: rent),
        expense(33.33, id: '3', split: rent, payers: {'luca': 1, 'sofia': 2}),
        expense(-20, id: '4', paidBy: marco, split: rent),
      ]);
      final sum = computeBalances(g).values.reduce((a, b) => a + b);
      expect(sum, closeTo(0, 1e-9));
      final paid = computeSettlements(
        g,
      ).fold(g, (group, s) => markSettlementPaid(group, s));
      expect(computeSettlements(paid), isEmpty);
    });

    test('money in: the parts are what each one gets back', () {
      final g = trip([expense(-90, split: rent)]);
      expect(computeBalances(g), {
        'anna': -50,
        'luca': 20,
        'marco': 20,
        'sofia': 10,
      });
    });

    test('typed in kroner: the parts follow the converted amount', () {
      // 634 kr = 54.51 €, half and half less 100 kr.
      final e = expense(
        54.51,
        split: ExpenseSplit(SplitMode.amounts, {'anna': 36700, 'luca': 26700}),
      );
      final shares = e.sharesAmong(people);
      expect(shares['anna']! + shares['luca']!, closeTo(54.51, 1e-9));
      expect(shares['anna'], 31.55);
    });

    test('the report counts parts and payers', () {
      final report = GroupReport.build(
        trip([
          expense(900, split: rent, payers: {'anna': 60000, 'luca': 30000}),
        ]),
        const ReportPeriod.all(),
      );
      final a = report.people.firstWhere((p) => p.id == 'anna');
      expect((a.paid, a.share, a.balance), (600, 400, 200));
    });
  });

  test('who has a part or paid some can not leave the group', () {
    final e = expense(
      10,
      split: ExpenseSplit(SplitMode.shares, {'luca': 100}),
      payers: {'anna': 500, 'marco': 500},
    );
    expect(
      [for (final p in people) e.dependsOn(p.id)],
      [true, true, true, false],
    );
  });

  test('JSON keeps parts and payers; an ordinary expense has neither', () {
    final e = expense(900, split: rent, payers: {'anna': 1, 'luca': 2});
    final back = ExpenseDetails.fromJson(e.toJson());
    expect(back.split, rent);
    expect(back.payers, {'anna': 1, 'luca': 2});
    final plain = expense(1).toJson();
    expect(plain.containsKey('split') || plain.containsKey('payers'), isFalse);
  });

  group('storage and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'sync_device_id': 'mine'});
      DeviceIdentity.reset();
      await DeviceIdentity.initialize();
      dir = Directory.systemTemp.createTempSync('split_parts');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });
    tearDown(() async {
      await repo.close();
      dir.deleteSync(recursive: true);
    });

    Future<ExpenseDetails> stored() async =>
        (await repo.getGroupById('trip')).unwrap()!.expenses.single;

    test('stored and read back', () async {
      (await repo.saveGroup(
        trip([
          expense(900, split: rent, payers: {'anna': 1, 'luca': 2}),
        ]),
      )).unwrap();
      final e = await stored();
      expect(e.split, rent);
      expect(e.payers, {'anna': 1, 'luca': 2});
    });

    Map<String, dynamic> delta(
      ExpenseDetails e, {
      required bool knows,
      required int at,
    }) => {
      'schema': 2,
      if (knows) DeltaBuilder.knowsSplitsKey: true,
      'device_id': 'peer',
      'device_name': 'Pixel',
      'timestamp': SyncClock.nowMs(),
      'groups': [
        {
          ...trip([e]).toJson(),
          '_sync': {
            'device_id': 'peer',
            'updated_at': at,
            'meta_updated_at': at,
            'sync_version': 2,
            'expenses': {'e': at},
            'deleted_expenses': <String, int>{},
          },
        },
      ],
      'deleted_groups': <Map<String, dynamic>>[],
    };

    test('an edit from 2.7 keeps the parts and payers it does not know, '
        'one from 2.8 can take them off', () async {
      (await repo.saveGroup(
        trip([
          expense(900, split: rent, payers: {'anna': 60000, 'luca': 30000}),
        ]),
      )).unwrap();
      final db = await repo.database;
      final now = SyncClock.nowMs();
      final resolver = ConflictResolver(syncDao: SyncDao(db));
      await resolver.applyDelta(
        db,
        delta(expense(950), knows: false, at: now + 60000),
        'lan',
        checkGrants: false,
      );
      var e = await stored();
      expect(e.amount, 950);
      expect(e.split, rent);
      expect(e.payers, {'anna': 60000, 'luca': 30000});

      await resolver.applyDelta(
        db,
        delta(expense(950), knows: true, at: now + 120000),
        'lan',
        checkGrants: false,
      );
      e = await stored();
      expect(e.split, isNull);
      expect(e.payers, isNull);
    });
  });

  test('CSV with each one\'s part and payers is read back', () {
    final table = CsvTable.parse(
      'Name,Amount,Paid by,Category,Date,Split among\n'
      'Dinner,84.00,Anna: 50.00; Marco: 34.00,Food,2026-12-19,'
      'Anna: 28.00; Luca: 31.00; Marco: 25.00\n'
      'Taxi,10.00,Luca,Transport,2026-12-19,Marco: 10.00;\n',
    );
    final d = CsvImport.read(
      table,
      CsvImport.detect(table.header),
      payer: 'Me',
    );
    expect(d.participants.map((p) => p.name), ['Anna', 'Marco', 'Luca']);
    final ids = {for (final p in d.participants) p.name: p.id};
    final dinner = d.expenses.first;
    expect(dinner.payers, {ids['Anna']: 5000, ids['Marco']: 3400});
    expect(dinner.split!.parts, {
      ids['Anna']: 2800,
      ids['Luca']: 3100,
      ids['Marco']: 2500,
    });
    expect(d.expenses.last.splitAmong(d.participants).single.name, 'Marco');
  });
}
