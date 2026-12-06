import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #733: an expense split among only some of the group's people.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sara = ExpenseParticipant(name: 'Sara', id: 'sara');
  final food = ExpenseCategory(name: 'Food', id: 'food');

  ExpenseDetails expense(
    String id,
    double amount,
    ExpenseParticipant paidBy, {
    List<String>? sharedWith,
  }) => ExpenseDetails(
    id: id,
    name: id,
    category: food,
    amount: amount,
    paidBy: paidBy,
    date: DateTime(2026, 12, 6),
    sharedWith: sharedWith,
  );

  ExpenseGroup trip(
    List<ExpenseDetails> expenses, {
    List<ExpenseParticipant>? people,
  }) => ExpenseGroup(
    id: 'trip',
    title: 'Trip',
    currency: '€',
    participants: people ?? [anna, luca, marco],
    categories: [food],
    expenses: expenses,
    timestamp: DateTime(2026, 12, 1),
    syncEnabled: true,
  );

  group('balances', () {
    test('A pays a pizza B ordered: B owes A all of it', () {
      final g = trip([
        expense('pizza', 12, anna, sharedWith: ['luca']),
      ]);
      expect(computeBalances(g), {'anna': 12, 'luca': -12, 'marco': 0});
      expect(computeSettlements(g), [
        const Settlement(fromId: 'luca', toId: 'anna', amount: 12),
      ]);
    });

    test('mixed with expenses for everyone', () {
      final g = trip([
        expense('hotel', 90, anna),
        expense('taxi', 20, luca, sharedWith: ['luca', 'marco']),
      ]);
      // Anna: +90 − 30; Luca: +20 − 30 − 10; Marco: −30 − 10.
      expect(computeBalances(g), {'anna': 60, 'luca': -20, 'marco': -40});
    });

    test('shares that don\'t divide evenly still add up to zero', () {
      final g = trip(
        [
          expense('a', 100, anna),
          expense('b', 10, luca, sharedWith: ['anna', 'marco', 'sara']),
          expense('c', 7, marco, sharedWith: ['luca', 'sara']),
        ],
        people: [anna, luca, marco, sara],
      );
      final balances = computeBalances(g);
      expect(
        balances.values.fold<double>(0, (a, b) => a + b),
        closeTo(0, 1e-9),
      );
      final settled = {for (final p in g.participants) p.id: 0};
      for (final s in computeSettlements(g)) {
        final c = (s.amount * 100).round();
        settled[s.fromId] = settled[s.fromId]! + c;
        settled[s.toId] = settled[s.toId]! - c;
      }
      for (final p in g.participants) {
        expect(
          (balances[p.id]! * 100 + settled[p.id]!).abs(),
          lessThanOrEqualTo(1),
          reason: '${p.name} settles to within a cent',
        );
      }
    });

    test('someone no longer in the group is left out of the split', () {
      final e = expense('pizza', 12, anna, sharedWith: ['gone', 'luca']);
      expect(e.splitAmong([anna, luca, marco]), [luca]);
      final nobody = expense('x', 9, anna, sharedWith: ['gone']);
      expect(nobody.splitAmong([anna, luca, marco]), hasLength(3));
      expect(nobody.isSplitAmongSome([anna, luca, marco]), isFalse);
    });
  });

  group('model', () {
    test('JSON keeps who it is for; nobody named means everyone', () {
      final e = expense('pizza', 12, anna, sharedWith: ['luca']);
      final back = ExpenseDetails.fromJson(e.toJson());
      expect(back.sharedWith, ['luca']);
      expect(expense('x', 1, anna, sharedWith: const []).sharedWith, isNull);
      expect(expense('x', 1, anna).toJson().containsKey('sharedWith'), false);
      expect(e.copyWith(sharedWith: null).sharedWith, isNull);
      expect(e.copyWith(name: 'p').sharedWith, ['luca']);
    });
  });

  group('storage and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('split_some');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });

    tearDown(() async {
      await repo.close();
      dir.deleteSync(recursive: true);
    });

    test('saved and read back', () async {
      (await repo.saveGroup(
        trip([
          expense('pizza', 12, anna, sharedWith: ['luca']),
          expense('hotel', 90, anna),
        ]),
      )).unwrap();
      final g = (await repo.getGroupById('trip')).unwrap()!;
      final byId = {for (final e in g.expenses) e.id: e};
      expect(byId['pizza']!.sharedWith, ['luca']);
      expect(byId['hotel']!.sharedWith, isNull);
    });

    for (final merge in [true, false]) {
      test(
        'a 2.5 peer\'s copy keeps who it is for (${merge ? 'merged' : 'whole'})',
        () async {
          (await repo.saveGroup(
            trip([
              expense('pizza', 12, anna, sharedWith: ['luca']),
            ]),
          )).unwrap();
          final db = await repo.database;
          final dao = SyncDao(db);
          await dao.grantGroupAccess('pixel', 'trip');
          final later = SyncClock.nowMs() + 1000;
          // 2.5 renames the pizza and sends it back without `sharedWith`.
          final theirs = trip([expense('pizza', 12, anna)]).toJson();
          (theirs['expenses'] as List).single['name'] = 'Pizza margherita';
          await ConflictResolver(syncDao: dao).applyDelta(db, {
            'schema': 2,
            'device_id': 'pixel',
            'device_name': 'Pixel 9',
            'timestamp': later,
            'groups': [
              {
                ...theirs,
                '_sync': {
                  'device_id': 'pixel',
                  'updated_at': later,
                  'sync_version': 2,
                  'deleted': false,
                  if (merge) ...{
                    'expenses': {'pizza': later},
                    'deleted_expenses': <String, int>{},
                    'meta_updated_at': later,
                  },
                },
              },
            ],
            'deleted_groups': const [],
          }, 'lan');

          final pizza = (await repo.getGroupById(
            'trip',
          )).unwrap()!.expenses.single;
          expect(pizza.name, 'Pizza margherita');
          expect(pizza.sharedWith, ['luca']);
        },
      );
    }
  });

  group('backup', () {
    Map<String, dynamic> jsonOf(List<int> zip) =>
        jsonDecode(
              utf8.decode(
                ZipDecoder()
                        .decodeBytes(zip)
                        .findFile(ExpenseGroupStorageV2.fileName)!
                        .content
                    as List<int>,
              ),
            )
            as Map<String, dynamic>;

    test('format 3 only with an expense for only some people', () {
      expect(
        jsonOf(
          BackupArchive.encode([
            trip([expense('a', 1, anna)]),
          ]),
        )['format'],
        2,
      );
      final split = BackupArchive.encode([
        trip([
          expense('pizza', 12, anna, sharedWith: ['luca']),
        ]),
      ]);
      expect(jsonOf(split)['format'], 3);
      expect(BackupArchive.decode(split).single.expenses.single.sharedWith, [
        'luca',
      ]);
    });
  });
}
