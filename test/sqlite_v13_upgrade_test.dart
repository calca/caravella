import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 2.5 → 2.6: a real database written by 2.5.2 (schema v13), opened by
/// this app, which upgrades it to the current schema (payments' grants,
/// sync history, offers, file refs, "for whom", currency code).
///
/// The fixture (`test/fixtures/sqlite_v13_2_5_2.db`) was made on the 2.5.2
/// staging app on an emulator, from the demo backup: Chicago archived, Ski
/// deleted, Giulia → Pietro 14.03 ticked in Bruges, Flat 3B with a monthly
/// budget, Norway with NOK as second currency (two expenses entered in
/// kroner), one attachment. The figures below are what 2.5.2 showed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late SqliteExpenseGroupRepository repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('sqlite_v13_upgrade');
    final path = '${dir.path}/expense_groups.db';
    File('test/fixtures/sqlite_v13_2_5_2.db').copySync(path);
    repo = SqliteExpenseGroupRepository(databasePath: path);
  });

  tearDown(() async {
    await repo.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<List<ExpenseGroup>> all() async {
    final active = (await repo.getActiveGroups()).unwrap();
    final archived = (await repo.getArchivedGroups()).unwrap();
    return [...active, ...archived];
  }

  ExpenseGroup named(List<ExpenseGroup> groups, String title) =>
      groups.singleWhere((g) => g.title == title);

  double total(ExpenseGroup g) =>
      g.expenses.fold(0.0, (s, e) => s + (e.amount ?? 0));

  test('the schema is the current one', () async {
    final db = await repo.database;
    final version = (await db.rawQuery('PRAGMA user_version')).first.values;
    expect(version.single, greaterThanOrEqualTo(19));
    Future<List<String>> columns(String table) async => [
      for (final c in await db.rawQuery('PRAGMA table_info($table)'))
        c['name']! as String,
    ];
    expect(await columns('expenses'), contains('shared_with'));
    expect(await columns('groups'), contains('currency_code'));
  });

  test(
    'every group comes through, archived still archived, deleted gone',
    () async {
      final groups = await all();
      expect(groups.map((g) => g.title).toSet(), {
        'Lisbon',
        'Weekend in Bruges',
        'Norway Road Trip',
        '20261206_lisbon_export.csv',
        'Spese casa',
        'Chicago Conference',
        'Porto',
        'Flat 3B',
      });
      final archived = (await repo.getArchivedGroups()).unwrap();
      expect(archived.map((g) => g.title), ['Chicago Conference']);
    },
  );

  test('expenses and totals are the same', () async {
    final groups = await all();
    final expected = {
      'Weekend in Bruges': (5, 438.10),
      'Norway Road Trip': (12, 1354.79),
      'Chicago Conference': (3, 776.50),
      'Flat 3B': (11, 5525.20),
      'Porto': (5, 202.00),
      'Spese casa': (3, 182.20),
    };
    for (final MapEntry(key: title, value: (count, sum)) in expected.entries) {
      final g = named(groups, title);
      expect(g.expenses, hasLength(count), reason: title);
      expect(total(g), closeTo(sum, 0.001), reason: title);
    }
    // Nothing is "for some people" yet, and no currency code was stored.
    for (final g in groups) {
      expect(g.expenses.where((e) => e.sharedWith != null), isEmpty);
    }
  });

  test('payments, balances, budget and second currency are kept', () async {
    final groups = await all();

    final bruges = named(groups, 'Weekend in Bruges');
    expect(bruges.payments, hasLength(1));
    expect(bruges.payments.single.amount, 14.03);
    // As 2.5.2 showed after the tick: only Anna → Pietro is left.
    final left = computeSettlements(bruges);
    String name(String id) =>
        bruges.participants.singleWhere((p) => p.id == id).name;
    expect(
      [for (final s in left) '${name(s.fromId)} → ${name(s.toId)} ${s.amount}'],
      ['Anna → Pietro 79.93'],
    );

    final flat = named(groups, 'Flat 3B');
    expect(flat.budget?.amount, 2000);

    final norway = named(groups, 'Norway Road Trip');
    expect(norway.secondCurrency?.code, 'NOK');
    expect(norway.expenses.where((e) => e.original != null), hasLength(2));
  });

  test('the attachment is still on its expense', () async {
    final groups = await all();
    final attached = [
      for (final g in groups)
        for (final e in g.expenses) ...e.attachments,
    ];
    expect(attached, hasLength(1));
    expect(attached.single, endsWith('receipt.png'));
  });

  test('upgraded data can be saved and read back', () async {
    final bruges = named(await all(), 'Weekend in Bruges');
    final luca = bruges.participants.first;
    final edited = bruges.copyWith(
      expenses: [
        bruges.expenses.first.copyWith(sharedWith: [luca.id]),
        ...bruges.expenses.skip(1),
      ],
    );
    (await repo.saveGroup(edited)).unwrap();
    final back = (await repo.getGroupById(bruges.id)).unwrap()!;
    expect(back.expenses.first.sharedWith, [luca.id]);
    expect(back.payments, hasLength(1));
  });
}
