import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// How a group usually splits its expenses (#878).
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final people = [anna, luca, marco];
  final home = ExpenseCategory(name: 'Home', id: 'home');

  ExpenseDetails rent({List<String>? sharedWith, ExpenseSplit? split}) =>
      ExpenseDetails(
        id: 'rent',
        name: 'Rent',
        amount: 900,
        category: home,
        paidBy: anna,
        date: DateTime(2026, 12, 1),
        sharedWith: sharedWith,
        split: split,
      );

  ExpenseGroup house({GroupSplit? rule, String title = 'House'}) =>
      ExpenseGroup(
        id: 'house',
        title: title,
        currency: '€',
        participants: people,
        categories: [home],
        expenses: [rent()],
        defaultSplit: rule,
      );

  final shares = GroupSplit(SplitMode.shares, {'anna': 200, 'luca': 50});

  test('shares, one for who joined later', () {
    expect(shares.among(people)!.parts, {
      'anna': 200,
      'luca': 50,
      'marco': 100,
    });
    // Only among who the expense is for.
    expect(shares.among([anna, luca])!.parts, {'anna': 200, 'luca': 50});
  });

  test('percentages go back to 100 without who left', () {
    final percent = GroupSplit(SplitMode.percent, {
      'anna': 5000,
      'luca': 2500,
      'gone': 2500,
    });
    expect(percent.partOf('marco'), 0);
    expect(percent.among(people)!.parts, {'anna': 6667, 'luca': 3333});
    expect(percent.among([marco]), isNull);
  });

  test('a new expense: the same parts are saved as equal shares', () {
    expect(GroupSplit.forNewExpense(null, people), (
      sharedWith: null,
      split: null,
    ));
    expect(GroupSplit.forNewExpense(shares, people).split!.mode, shares.mode);
    final some = GroupSplit.forNewExpense(
      GroupSplit(SplitMode.shares, {'anna': 100, 'luca': 100, 'marco': 0}),
      people,
    );
    expect(some.sharedWith, ['anna', 'luca']);
    expect(some.split, isNull);
  });

  test('which expenses follow it', () {
    final rule = GroupSplit(SplitMode.shares, {
      'anna': 200,
      'luca': 100,
      'marco': 100,
    });
    bool follows(ExpenseDetails e, [GroupSplit? r]) =>
        (r ?? rule).isFollowedBy(e, people);
    expect(follows(rent(split: ExpenseSplit(rule.mode, rule.parts))), isTrue);
    // Typed as percent, the same.
    expect(
      follows(
        rent(
          split: ExpenseSplit(SplitMode.percent, {
            'anna': 5000,
            'luca': 2500,
            'marco': 2500,
          }),
        ),
      ),
      isTrue,
    );
    expect(follows(rent()), isFalse);
    expect(follows(rent(sharedWith: ['anna'])), isFalse);
    // Marco joined after the rule and the expense.
    expect(
      follows(
        rent(split: ExpenseSplit(shares.mode, {'anna': 200, 'luca': 50})),
        shares,
      ),
      isTrue,
    );
  });

  test('JSON: zero kept, amounts and rubbish refused', () {
    final rule = GroupSplit(SplitMode.percent, {'anna': 10000, 'luca': 0});
    expect(GroupSplit.fromJson(rule.toJson()), rule);
    expect(GroupSplit.fromJson(null), isNull);
    expect(
      GroupSplit.fromJson({
        'mode': 'amounts',
        'parts': {'anna': 1},
      }),
      isNull,
    );
    expect(
      GroupSplit.fromJson({
        'mode': 'shares',
        'parts': {'anna': 0},
      }),
      isNull,
    );
    // A group without one is written as before 2.8.
    expect(house().toJson().containsKey('defaultSplit'), isFalse);
  });

  group('database and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('group_split');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });

    tearDown(() async {
      await repo.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    Future<ExpenseGroup> stored() async =>
        (await repo.getGroupById('house')).unwrap()!;

    test('saved, read back, removed', () async {
      (await repo.saveGroup(house(rule: shares))).unwrap();
      expect((await stored()).defaultSplit, shares);
      (await repo.saveGroup(
        (await stored()).copyWith(defaultSplit: null),
      )).unwrap();
      expect((await stored()).defaultSplit, isNull);
    });

    Future<ExpenseGroup> receive(
      ExpenseGroup group, {
      required bool knows,
      bool stamps = true,
    }) async {
      final db = await repo.database;
      final dao = SyncDao(db);
      await dao.grantGroupAccess('pixel', 'house');
      final later = SyncClock.nowMs() + 1000;
      await ConflictResolver(syncDao: dao).applyDelta(db, {
        'schema': 2,
        if (knows) DeltaBuilder.knowsSplitsKey: true,
        'device_id': 'pixel',
        'device_name': 'Pixel 9',
        'timestamp': later,
        'groups': [
          {
            ...group.toJson(),
            '_sync': {
              'device_id': 'pixel',
              'updated_at': later,
              'meta_updated_at': later,
              'sync_version': 2,
              if (stamps) 'expenses': const <String, int>{},
            },
          },
        ],
        'deleted_groups': const [],
      }, 'lan');
      return stored();
    }

    for (final stamps in [true, false]) {
      test('a 2.7 peer keeps ours (merged: $stamps)', () async {
        (await repo.saveGroup(house(rule: shares))).unwrap();
        final g = await receive(
          house(title: 'Home'),
          knows: false,
          stamps: stamps,
        );
        expect(g.title, 'Home');
        expect(g.defaultSplit, shares);
      });

      test('a 2.8 peer changes it (merged: $stamps)', () async {
        (await repo.saveGroup(house())).unwrap();
        expect(
          (await receive(
            house(rule: shares),
            knows: true,
            stamps: stamps,
          )).defaultSplit,
          shares,
        );
      });
    }

    test('a 2.8 peer that went back to equal shares: here too', () async {
      (await repo.saveGroup(house(rule: shares))).unwrap();
      expect((await receive(house(), knows: true)).defaultSplit, isNull);
    });

    test('the rule alone doesn\'t stop a 2.7 peer', () {
      expect(DeltaBuilder.schemaFor([house(rule: shares).toJson()]), 2);
    });
  });

  test('a v22 database upgrades with no rule', () async {
    final dir = Directory.systemTemp.createTempSync('group_split_v22');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/expense_groups.db';
    final db = await databaseFactoryFfi.openDatabase(path);
    await createSqliteSchema(db);
    await db.execute('ALTER TABLE groups DROP COLUMN default_split');
    await db.insert('groups', {
      'id': 'house',
      'title': 'House',
      'currency': '€',
      'timestamp': DateTime(2026, 12, 1).millisecondsSinceEpoch,
    });
    await db.setVersion(22);
    await db.close();

    final repo = SqliteExpenseGroupRepository(databasePath: path);
    addTearDown(repo.close);
    expect((await repo.getGroupById('house')).unwrap()!.defaultSplit, isNull);
    (await repo.saveGroup(house(rule: shares))).unwrap();
    expect((await repo.getGroupById('house')).unwrap()!.defaultSplit, shares);
  });
}
