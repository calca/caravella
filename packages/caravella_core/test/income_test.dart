import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #877: money in — a deposit returned, a refund — stored as a negative
/// amount, the reverse of an expense.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sara = ExpenseParticipant(name: 'Sara', id: 'sara');
  final home = ExpenseCategory(name: 'Home', id: 'home');

  ExpenseDetails expense(
    String id,
    double amount,
    ExpenseParticipant paidBy, {
    List<String>? sharedWith,
  }) => ExpenseDetails(
    id: id,
    name: id,
    category: home,
    amount: amount,
    paidBy: paidBy,
    date: DateTime(2026, 8, 12),
    sharedWith: sharedWith,
  );

  ExpenseGroup trip(List<ExpenseDetails> expenses) => ExpenseGroup(
    id: 'trip',
    title: 'Norway',
    currency: '€',
    participants: [anna, luca, marco, sara],
    categories: [home],
    expenses: expenses,
    timestamp: DateTime(2026, 8, 1),
  );

  group('balances', () {
    test('the deposit back: Anna holds it, each gets a quarter', () {
      final b = computeBalances(trip([expense('deposit', -120, anna)]));
      expect(b, {'anna': -90.0, 'luca': 30.0, 'marco': 30.0, 'sara': 30.0});
      expect(
        computeSettlements(trip([expense('deposit', -120, anna)])),
        unorderedEquals([
          Settlement(fromId: 'anna', toId: 'luca', amount: 30),
          Settlement(fromId: 'anna', toId: 'marco', amount: 30),
          Settlement(fromId: 'anna', toId: 'sara', amount: 30),
        ]),
      );
    });

    test('it nets out with the expense it comes from', () {
      final b = computeBalances(
        trip([expense('flat', 480, anna), expense('deposit', -120, anna)]),
      );
      // As if the flat had cost 360.
      expect(b, computeBalances(trip([expense('flat', 360, anna)])));
    });

    test('for only some people (#733)', () {
      final b = computeBalances(
        trip([
          expense('refund', -10, luca, sharedWith: ['anna', 'marco']),
        ]),
      );
      expect(b, {'anna': 5.0, 'luca': -10.0, 'marco': 5.0, 'sara': 0.0});
    });
  });

  group('totals', () {
    final g = trip([
      expense('flat', 480, anna),
      expense('deposit', -120, anna),
    ]);

    test('the total is net, the money in is apart', () {
      expect(expense('deposit', -120, anna).isIncome, isTrue);
      expect(expense('flat', 480, anna).isIncome, isFalse);
      expect(g.getTotalExpenses(), 360);
      expect(g.getIncomeTotal(), 120);
    });

    test('category totals and today count spending only', () {
      expect(g.getCategoryTotals()[home], 480);
      expect(g.getTodaySpendingSync(DateTime(2026, 8, 12, 20)), 480);
    });
  });

  group('storage, sync and backup', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('income');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });

    tearDown(() async {
      await repo.close();
      dir.deleteSync(recursive: true);
    });

    test('saved and read back', () async {
      (await repo.saveGroup(trip([expense('deposit', -120, anna)]))).unwrap();
      final e = (await repo.getGroupById('trip')).unwrap()!.expenses.single;
      expect(e.amount, -120);
      expect(e.isIncome, isTrue);
    });

    test('a delta with money in is version 4, refused by 2.6', () {
      Map<String, dynamic> json(List<ExpenseDetails> e) => trip(e).toJson();
      expect(
        DeltaBuilder.schemaFor([
          json([expense('a', 1, anna)]),
        ]),
        2,
      );
      expect(
        DeltaBuilder.schemaFor([
          json([
            expense('a', 1, anna, sharedWith: ['luca']),
            expense('deposit', -120, anna),
          ]),
        ]),
        4,
      );
    });

    test('a backup with money in is format 4', () {
      final zip = BackupArchive.encode([
        trip([expense('deposit', -120, anna)]),
      ]);
      final json =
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
      expect(json['format'], 4);
      expect(BackupArchive.decode(zip).single.expenses.single.amount, -120);
    });
  });
}
