import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_schema.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Expenses that repeat (#602).
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final home = ExpenseCategory(name: 'Home', id: 'home');

  ExpenseDetails rent({
    String id = 'rent',
    double amount = 900,
    DateTime? date,
    String? note,
  }) => ExpenseDetails(
    id: id,
    name: 'Rent',
    amount: amount,
    category: home,
    paidBy: anna,
    date: date ?? DateTime(2026, 12, 1, 9, 30),
    note: note,
    split: ExpenseSplit(SplitMode.shares, {'anna': 200, 'luca': 100}),
  );

  ExpenseGroup house({
    List<ExpenseDetails>? expenses,
    List<RecurringExpense> recurring = const [],
    String title = 'House',
  }) => ExpenseGroup(
    id: 'house',
    title: title,
    currency: '€',
    participants: [anna, luca],
    categories: [home],
    expenses: expenses ?? [rent()],
    recurring: recurring,
  );

  RecurringExpense rule(
    DateTime start,
    RepeatEvery every, {
    DateTime? until,
    DateTime? now,
  }) => RecurringExpense.startingFrom(
    rent(date: start),
    every,
    until: until,
    now: now ?? start,
  );

  List<DateTime> days(RecurringExpense r, DateTime now) => [
    for (final e in r.due(house(), now)) RecurringExpense.dayOf(e.date),
  ];

  group('which days', () {
    test('the 31st falls on the last day, and stays the 31st', () {
      expect(
        days(
          rule(DateTime(2027, 1, 31), RepeatEvery.month),
          DateTime(2027, 5, 1),
        ),
        [DateTime(2027, 2, 28), DateTime(2027, 3, 31), DateTime(2027, 4, 30)],
      );
    });

    test('29 February every year', () {
      expect(
        days(
          rule(DateTime(2028, 2, 29), RepeatEvery.year),
          DateTime(2032, 3, 1),
        ),
        [
          DateTime(2029, 2, 28),
          DateTime(2030, 2, 28),
          DateTime(2031, 2, 28),
          DateTime(2032, 2, 29),
        ],
      );
    });

    test('every week, across the clock changes', () {
      final all = days(
        rule(DateTime(2027, 3, 14), RepeatEvery.week),
        DateTime(2027, 11, 7),
      );
      expect(all.first, DateTime(2027, 3, 21));
      expect(all.last, DateTime(2027, 11, 7));
      expect(all, hasLength(34));
      expect(all.every((d) => d.weekday == DateTime.sunday), isTrue);
    });

    test('the end is included', () {
      final r = rule(
        DateTime(2027, 1, 1),
        RepeatEvery.month,
        until: DateTime(2027, 3, 1),
      );
      expect(days(r, DateTime(2028)), [
        DateTime(2027, 2, 1),
        DateTime(2027, 3, 1),
      ]);
      expect(r.copyWith(through: DateTime(2027, 3, 1)).isActive, isFalse);
    });

    test('set on an old expense, it adds nothing in the past', () {
      final r = rule(
        DateTime(2026, 6, 15),
        RepeatEvery.month,
        now: DateTime(2026, 12, 28),
      );
      expect(r.next, DateTime(2027, 1, 15));
      expect(days(r, DateTime(2027, 1, 14, 23, 59)), isEmpty);
      expect(days(r, DateTime(2027, 1, 15)), [DateTime(2027, 1, 15)]);
    });
  });

  test('the next ones carry what repeats, not the note', () {
    final r = RecurringExpense.startingFrom(
      rent(note: 'December'),
      RepeatEvery.month,
      now: DateTime(2026, 12, 1),
    );
    final e = r.due(house(), DateTime(2027, 1, 1)).single;
    expect(e.date, DateTime(2027, 1, 1, 9, 30));
    expect(
      (e.name, e.amount, e.paidBy.id, e.note),
      ('Rent', 900.0, 'anna', null),
    );
    expect(e.split, rent().split);
    // With the names of now.
    final renamed = house().copyWith(
      participants: [
        ExpenseParticipant(name: 'Annabella', id: 'anna'),
        luca,
      ],
    );
    expect(
      r.due(renamed, DateTime(2027, 1, 1)).single.paidBy.name,
      'Annabella',
    );
  });

  test('JSON: there and back, a newer frequency left out', () {
    final r = rule(
      DateTime(2027, 1, 31, 8),
      RepeatEvery.month,
      until: DateTime(2028, 1, 31),
    );
    final json = r.toJson();
    expect(RecurringExpense.fromJson(json)!.toJson(), json);
    expect(
      RecurringExpense.listFromJson([
        json,
        {...json, 'every': 'fortnight'},
        3,
      ]),
      hasLength(1),
    );
    expect(house().toJson().containsKey('recurring'), isFalse);
  });

  group('saving an expense', () {
    final now = DateTime(2027, 2, 3, 10);
    final monthly = rule(DateTime(2026, 12, 1, 9, 30), RepeatEvery.month);
    final caughtUp = monthly.copyWith(through: DateTime(2027, 2, 1));
    final february = monthly.due(house(), now).last;
    final g = house(
      expenses: [rent(), ...monthly.due(house(), now)],
      recurring: [caughtUp],
    );

    test('one of the series knows it repeats', () {
      expect(g.recurringOf('rent')?.id, monthly.id);
      expect(g.recurringOf(february.id)?.id, monthly.id);
      expect(g.recurringOf('other'), isNull);
      expect(g.repeatingIds, hasLength(3));
    });

    RecurringExpense nextAfter(RepeatEdit edit, {double amount = 950}) {
      final saved = rent(id: february.id, date: february.date, amount: amount);
      return RecurringExpense.applied(g, saved, edit, now: now).last;
    }

    test('only this one: the next stay as they were', () {
      final r = nextAfter(
        const RepeatEdit(RepeatEvery.month, changeNext: false),
      );
      expect(r.due(g, DateTime(2027, 3, 1)).single.amount, 900);
    });

    test('this and the next', () {
      final r = nextAfter(const RepeatEdit(RepeatEvery.month));
      expect(r.id, monthly.id);
      expect(r.due(g, DateTime(2027, 3, 1)).single.amount, 950);
    });

    test('stopped: no more, and it can start again', () {
      final rules = RecurringExpense.applied(
        g,
        february,
        const RepeatEdit(null),
        now: now,
      );
      final stopped = g.copyWith(recurring: rules);
      expect(stopped.activeRecurring, isEmpty);
      expect(stopped.recurringOf(february.id), isNull);
      final again = stopped.copyWith(
        recurring: RecurringExpense.applied(
          stopped,
          february,
          const RepeatEdit(RepeatEvery.month),
          now: now,
        ),
      );
      expect(again.recurringOf(february.id)?.next, DateTime(2027, 3, 1));
    });

    test('another frequency: the old rule ends, no doubles', () {
      // Also from the first expense, which both rules then start from.
      for (final e in [rent(), february]) {
        final changed = g.copyWith(
          recurring: RecurringExpense.applied(
            g,
            e,
            const RepeatEdit(RepeatEvery.week),
            now: now,
          ),
        );
        final r = changed.activeRecurring.single;
        expect(r.every, RepeatEvery.week);
        expect(changed.recurringOf(e.id), same(r));
        expect(r.next!.isAfter(now), isTrue);
      }
    });

    test('the first one moved before any other: the day of them all', () {
      final alone = house(recurring: [monthly]);
      final r = RecurringExpense.applied(
        alone,
        rent(date: DateTime(2026, 12, 5)),
        const RepeatEdit(RepeatEvery.month),
        now: DateTime(2026, 12, 2),
      ).single;
      expect(r.next, DateTime(2027, 1, 5));
      // Not once there are others.
      final later = RecurringExpense.applied(
        g,
        rent(date: DateTime(2026, 12, 5)),
        const RepeatEdit(RepeatEvery.month),
        now: now,
      ).single;
      expect(later.next, DateTime(2027, 3, 1));
    });

    test('someone in one that repeats can\'t leave the group', () {
      final noExpenses = house(expenses: [], recurring: [monthly]);
      expect(noExpenses.dependsOn('luca'), isTrue);
      expect(noExpenses.usesCategory('home'), isTrue);
      final stopped = noExpenses.copyWith(recurring: [monthly.stopped(1)]);
      expect(stopped.dependsOn('luca'), isFalse);
    });

    test('what counts as a change', () {
      expect(RecurringExpense.differs(rent(), rent(note: 'x')), isFalse);
      expect(RecurringExpense.differs(rent(), rent(amount: 1)), isTrue);
      expect(
        RecurringExpense.differs(rent(), rent().copyWith(split: null)),
        isTrue,
      );
    });
  });

  group('database and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository a;
    late SqliteExpenseGroupRepository b;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('recurring');
      a = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
      b = SqliteExpenseGroupRepository(databasePath: '${dir.path}/b.db');
    });

    tearDown(() async {
      await a.close();
      await b.close();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    Future<ExpenseGroup> of(SqliteExpenseGroupRepository repo) async =>
        (await repo.getGroupById('house')).unwrap()!;
    Future<int> addDue(SqliteExpenseGroupRepository repo, DateTime now) async =>
        (await repo.addDueExpenses(now)).unwrap()['house'] ?? 0;
    Future<void> save(SqliteExpenseGroupRepository repo, ExpenseGroup g) async {
      // Each save at a later time, as when a person does it.
      await Future<void>.delayed(const Duration(milliseconds: 3));
      (await repo.saveGroup(g)).unwrap();
    }

    /// What [from] would send, as DeltaBuilder writes it; [old] as a 2.7
    /// app, which knows no rules.
    Future<void> send(
      SqliteExpenseGroupRepository from,
      SqliteExpenseGroupRepository to, {
      bool old = false,
    }) async {
      final src = await from.database;
      final row = (await src.query(kTableGroups)).single;
      final json = (await of(from)).toJson();
      if (old) json.remove('recurring');
      json['_sync'] = {
        'device_id': 'peer',
        'updated_at': row['updated_at'],
        'meta_updated_at': row['meta_updated_at'],
        'sync_version': 1,
        'expenses': {
          for (final e in await src.query(kTableExpenses))
            e['id'] as String: e['updated_at'] as int,
        },
        'deleted_expenses': {
          for (final t in await src.query(kTableExpenseTombstones))
            t['expense_id'] as String: t['deleted_at'] as int,
        },
      };
      final db = await to.database;
      final dao = SyncDao(db);
      await dao.grantGroupAccess('peer', 'house');
      final result = await ConflictResolver(syncDao: dao).applyDelta(db, {
        'schema': 5,
        if (!old) DeltaBuilder.knowsSplitsKey: true,
        'device_id': 'peer',
        'device_name': 'Peer',
        'timestamp': SyncClock.nowMs(),
        'groups': [json],
        'deleted_groups': const [],
      }, 'lan');
      expect(result.errors, 0);
    }

    Map<String, double?> amounts(ExpenseGroup g) => {
      for (final e in g.expenses) e.id: e.amount,
    };

    final monthly = rule(DateTime(2026, 6, 1, 9), RepeatEvery.month);
    final june = rent(date: DateTime(2026, 6, 1, 9));
    ExpenseGroup start() => house(expenses: [june], recurring: [monthly]);

    test('added once, all the ones missed, at their day', () async {
      await save(a, start());
      final before = (await (await a.database).query(kTableGroups)).single;
      expect(await addDue(a, DateTime(2026, 9, 3)), 3);
      expect(await addDue(a, DateTime(2026, 9, 3)), 0);
      final g = await of(a);
      expect(g.expenses.first.date, DateTime(2026, 9, 1, 9));
      expect(g.repeatingIds, {for (final e in g.expenses) e.id});
      // This phone's name or budget don't become the newer ones.
      final after = (await (await a.database).query(kTableGroups)).single;
      expect(after['meta_updated_at'], before['meta_updated_at']);
      expect(
        after['updated_at'] as int,
        greaterThan(before['updated_at'] as int),
      );
    });

    test('one deleted stays deleted', () async {
      await save(a, start());
      await addDue(a, DateTime(2026, 7, 1));
      final g = await of(a);
      await save(a, g.copyWith(expenses: [june]));
      expect(await addDue(a, DateTime(2026, 7, 20)), 0);
      expect(await addDue(a, DateTime(2026, 8, 1)), 1);
    });

    test('an archived group gets none', () async {
      await save(a, start().copyWith(archived: true));
      expect(await addDue(a, DateTime(2026, 9, 3)), 0);
    });

    test('archiving stops them, for the other phones too', () async {
      await save(a, start());
      await send(a, b);
      await Future<void>.delayed(const Duration(milliseconds: 3));
      (await a.archiveGroup('house')).unwrap();
      expect((await of(a)).activeRecurring, isEmpty);
      await send(a, b);
      expect((await of(b)).archived, isTrue);
      expect((await of(b)).activeRecurring, isEmpty);
      // Out of the archive nothing missed arrives.
      (await a.unarchiveGroup('house')).unwrap();
      expect(await addDue(a, DateTime(2026, 12, 1)), 0);
      expect((await of(a)).recurring, hasLength(1));
    });

    test('archived by an older app: they stop when it comes back', () async {
      await save(a, start().copyWith(archived: true));
      (await a.unarchiveGroup('house')).unwrap();
      expect(await addDue(a, DateTime(2026, 12, 1)), 0);
    });

    test('changing the group\'s settings leaves the rules alone', () async {
      await save(a, start());
      final open = await of(a);
      await addDue(a, DateTime(2026, 7, 1));
      (await a.updateGroupMetadata(open.copyWith(title: 'Flat'))).unwrap();
      final g = await of(a);
      expect(g.title, 'Flat');
      expect(g.recurring.single.through, DateTime(2026, 7, 1));
    });

    test('two phones add the same rent: one expense', () async {
      await save(a, start());
      await save(b, start());
      await addDue(a, DateTime(2026, 7, 1));
      await addDue(b, DateTime(2026, 8, 2));
      await send(a, b);
      await send(b, a);
      expect(amounts(await of(a)), amounts(await of(b)));
      expect((await of(a)).expenses, hasLength(3));
      expect((await of(a)).recurring.single.through, DateTime(2026, 8, 1));
      expect(await addDue(a, DateTime(2026, 8, 5)), 0);
    });

    test(
      'a phone that adds it late doesn\'t undo an edit or a deletion',
      () async {
        await save(a, start());
        await save(b, start());
        await addDue(a, DateTime(2026, 8, 1));
        var g = await of(a);
        final july = g.expenses.firstWhere((e) => e.date.month == 7).id;
        final august = g.expenses.firstWhere((e) => e.date.month == 8).id;
        await save(
          a,
          g.copyWith(
            expenses: [
              for (final e in g.expenses)
                if (e.id != august) e.id == july ? e.copyWith(amount: 700) : e,
            ],
          ),
        );
        // Later, offline until then.
        await Future<void>.delayed(const Duration(milliseconds: 3));
        await addDue(b, DateTime(2026, 8, 2));
        await send(b, a);
        await send(a, b);
        for (final repo in [a, b]) {
          g = await of(repo);
          expect(amounts(g), {'rent': 900, july: 700});
        }
      },
    );

    test(
      'the rent changed on one phone while the other added the old one',
      () async {
        await save(a, start());
        await save(b, start());
        final at = DateTime(2026, 6, 20).millisecondsSinceEpoch;
        final g = await of(a);
        await save(
          a,
          g.copyWith(
            recurring: [
              g.recurring.single.copyWith(
                template: rent(amount: 950),
                changedAt: at,
              ),
            ],
          ),
        );
        await addDue(a, DateTime(2026, 6, 20));
        await addDue(b, DateTime(2026, 6, 25));
        await send(a, b);
        expect(await addDue(b, DateTime(2026, 7, 1)), 1);
        await send(b, a);
        expect((await of(a)).expenses.first.amount, 950);
        expect(amounts(await of(a)), amounts(await of(b)));
      },
    );

    test('changed after the day on one, already added on the other', () async {
      // A changes it on 3 July without July yet; B added July at 900.
      await save(b, start());
      await addDue(b, DateTime(2026, 7, 1));
      await save(
        a,
        start().copyWith(
          recurring: [
            monthly.copyWith(
              template: rent(amount: 950),
              changedAt: DateTime(2026, 7, 3).millisecondsSinceEpoch,
            ),
          ],
        ),
      );
      await addDue(a, DateTime(2026, 7, 3));
      await send(a, b);
      await send(b, a);
      expect(amounts(await of(a)), amounts(await of(b)));
      expect((await of(b)).expenses.first.amount, 950);
    });

    test('a 2.7 phone gets the expenses and doesn\'t erase the rule', () async {
      await save(a, start());
      await addDue(a, DateTime(2026, 7, 1));
      await save(b, (await of(a)).copyWith(title: 'Flat', recurring: []));
      await send(b, a, old: true);
      final g = await of(a);
      expect(g.title, 'Flat');
      expect(g.recurring.single.id, monthly.id);
      // The rule alone doesn't stop that phone.
      final plain = rent().copyWith(split: null);
      expect(
        DeltaBuilder.schemaFor([
          house(expenses: [plain], recurring: [monthly]).toJson(),
        ]),
        2,
      );
    });

    test('a group new to a phone comes with its rules', () async {
      await save(a, start());
      await send(a, b);
      expect(await addDue(b, DateTime(2026, 7, 1)), 1);
    });
  });

  test('a v23 database upgrades with none', () async {
    final dir = Directory.systemTemp.createTempSync('recurring_v23');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/expense_groups.db';
    final db = await databaseFactoryFfi.openDatabase(path);
    await createSqliteSchema(db);
    await db.execute('ALTER TABLE groups DROP COLUMN recurring');
    await db.insert('groups', {
      'id': 'house',
      'title': 'House',
      'currency': '€',
      'timestamp': DateTime(2026, 12, 1).millisecondsSinceEpoch,
    });
    await db.setVersion(23);
    await db.close();

    final repo = SqliteExpenseGroupRepository(databasePath: path);
    addTearDown(repo.close);
    expect((await repo.getGroupById('house')).unwrap()!.recurring, isEmpty);
    (await repo.saveGroup(
      house(recurring: [rule(DateTime(2026, 12, 1), RepeatEvery.month)]),
    )).unwrap();
    expect(
      (await repo.getGroupById('house')).unwrap()!.recurring,
      hasLength(1),
    );
  });
}
