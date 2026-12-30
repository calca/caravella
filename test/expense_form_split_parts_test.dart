import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/details/export/csv_exporter.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_component.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_config.dart';
import 'package:io_caravella_egm/manager/expense/state/split_entry.dart';
import 'package:io_caravella_egm/manager/expense/widgets/paid_by_sheet.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// #878 and #879 in the expense form (canvas Per28C1-C4 and Split28Paga).
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sofia = ExpenseParticipant(name: 'Sofia', id: 'sofia');
  final people = [anna, luca, marco, sofia];
  final food = ExpenseCategory(name: 'Food', id: 'food');

  group('SplitEntry', () {
    test('− and + go through 0, ½, 1, 2', () {
      int up(int v) => SplitEntry.stepShare(v, up: true);
      int down(int v) => SplitEntry.stepShare(v, up: false);
      expect([up(0), up(50), up(100), up(200)], [50, 100, 200, 300]);
      expect(
        [down(300), down(200), down(100), down(50), down(0)],
        [
          200, 100, 50, 0, 0, //
        ],
      );
      expect([up(150), down(150)], [200, 100]);
    });

    test('shares become percent and amounts, which add up', () {
      const shares = SplitEntry(SplitMode.shares, {
        'anna': 200,
        'luca': 100,
        'marco': 100,
        'sofia': 50,
      });
      final percent = shares.inMode(SplitMode.percent, 90000);
      expect(percent.sum, 10000);
      final amounts = shares.inMode(SplitMode.amounts, 90000);
      expect(amounts.parts, {
        'anna': 40000,
        'luca': 20000,
        'marco': 20000,
        'sofia': 10000,
      });
    });

    test('the rest goes to who is still without, after the last typed', () {
      const entry = SplitEntry(SplitMode.amounts, {'anna': 2800, 'marco': 1});
      expect(entry.restTo(people, 8400), sofia);
      expect(entry.withPart('sofia', 1).restTo(people, 8400), luca);
      expect(const SplitEntry(SplitMode.amounts).restTo(people, 8400), isNull);
    });
  });

  group('the rest goes by itself', () {
    const even = {'anna': 1, 'luca': 1, 'marco': 1, 'sofia': 1};
    final all = const SplitEntry(SplitMode.amounts, {}, even).balanced(8400);

    test('to who has no typed part, and back', () {
      expect(all.parts.values, everyElement(2100));
      expect(all.isEven, isTrue);
      final one = all.typed('anna', 3000, 8400);
      expect(one.parts, {
        'anna': 3000,
        'luca': 1800,
        'marco': 1800,
        'sofia': 1800,
      });
      expect(one.isEven, isFalse);
      expect(one.balanced(9000).parts['luca'], 2000, reason: 'a new amount');
      expect(one.typed('anna', null, 8400).parts, all.parts);
      expect(one.toggled('sofia', 8400).parts, {
        'anna': 3000,
        'luca': 2700,
        'marco': 2700,
      });
    });

    test('too much is said, and nobody is lost', () {
      final over = all.typed('anna', 9000, 8400);
      expect(over.missing(8400), -600);
      expect(over.ids, hasLength(4));
      expect(over.typed('anna', 8000, 8400).isComplete(8400), isTrue);
    });

    test('percent from shares keeps their proportions', () {
      final percent = const SplitEntry(SplitMode.shares, {
        'anna': 100,
        'luca': 200,
        'marco': 100,
      }).inMode(SplitMode.percent, 8400);
      expect(percent.parts['luca'], 5000);
      expect(percent.typed('anna', 4000, 8400).parts, {
        'anna': 4000,
        'luca': 4000,
        'marco': 2000,
      });
    });

    test('somebody always stays', () {
      final one = const SplitEntry(SplitMode.shares, {'anna': 100});
      expect(identical(one.toggled('anna', 8400), one), isTrue);
    });
  });

  test('PayersEntry: who is not typed shares the rest', () {
    const both = PayersEntry({'anna': null, 'marco': null});
    expect(both.amounts(8400), {'anna': 4200, 'marco': 4200});
    expect(both.withAmount('anna', 5000).amounts(8400), {
      'anna': 5000,
      'marco': 3400,
    });
    final over = both.withAmount('anna', 9000);
    expect(over.missing(8400), -600);
    expect(over.isComplete(8400), isFalse);
  });

  late List<ExpenseDetails> saved;
  late bool valid;
  late VoidCallback? save;

  Future<void> pumpForm(
    WidgetTester tester, {
    ExpenseDetails? expense,
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    saved = [];
    valid = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: gen.AppLocalizations.supportedLocales,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ExpenseFormComponent(
              config: ExpenseFormConfig(
                initialExpense:
                    expense ??
                    ExpenseDetails(
                      id: 'e',
                      name: 'Dinner',
                      amount: 84,
                      paidBy: anna,
                      category: food,
                      date: DateTime(2026, 12, 19),
                    ),
                participants: people,
                categories: [food],
                onExpenseAdded: saved.add,
                onCategoryAdded: (_) {},
                onFormValidityChanged: (v) => valid = v,
                onSaveCallbackChanged: (v) => save = v,
                shouldAutoClose: false,
                currency: '€',
                groupId: 'g',
                autoLocationEnabled: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String name) => find.descendant(
    of: find.ancestor(
      of: find.text(name).last,
      matching: find.byType(SplitPersonRow),
    ),
    matching: find.byType(TextField),
  );

  /// One of the symbols beside the sheet's title.
  Finder mode(String symbol) => find.descendant(
    of: find.byType(PillSegmentedControl),
    matching: find.text(symbol),
  );
  String typedIn(WidgetTester tester, String name) =>
      tester.widget<TextField>(field(name)).controller!.text;

  Future<void> openSplit(
    WidgetTester tester, [
    String row = 'Split among everyone',
  ]) async {
    await tester.ensureVisible(find.text(row));
    await tester.tap(find.text(row));
    await tester.pumpAndSettle();
  }

  Future<void> done(WidgetTester tester) async {
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(SplitSheet), findsNothing);
  }

  Future<void> tick(WidgetTester tester, String name) async {
    await tester.tap(
      find.descendant(
        of: find.byType(SplitPersonRow),
        matching: find.text(name),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('equal: a tick takes someone out, the figures follow', (
    tester,
  ) async {
    await pumpForm(tester);
    expect(find.text('€21.00 per person'), findsOneWidget);
    await openSplit(tester);
    expect(
      find.text('Split among everyone · €21.00 per person'),
      findsOneWidget,
    );
    expect(typedIn(tester, 'Luca'), '21.00');
    await tick(tester, 'Sofia');
    expect(typedIn(tester, 'Luca'), '28.00');
    expect(find.text('Not included'), findsOneWidget);
    for (final name in ['Marco', 'Luca', 'Anna']) {
      await tick(tester, name);
    }
    expect(typedIn(tester, 'Anna'), '84.00', reason: 'the last one stays');
    await done(tester);
    expect(find.text('For Anna'), findsOneWidget);
    save!();
    await tester.pumpAndSettle();
    expect(saved.single.sharedWith, ['anna']);
  });

  testWidgets('a figure typed over equal shares: exact amounts, the others '
      'share the rest', (tester) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.tap(field('Anna'));
    await tester.pump();
    final focus = tester.binding.focusManager.primaryFocus;
    tester.testTextInput.enterText('30');
    await tester.pumpAndSettle();
    expect(
      tester.binding.focusManager.primaryFocus,
      focus,
      reason: 'the keyboard stays',
    );
    expect(find.text('Split by amounts'), findsWidgets);
    expect(typedIn(tester, 'Sofia'), '18.00');
    expect(find.text('The rest, by itself'), findsNWidgets(3));
    await tester.enterText(field('Luca'), '31,00');
    await tester.pumpAndSettle();
    expect(typedIn(tester, 'Marco'), '11.50');
    await done(tester);
    expect(valid, isTrue);
    save!();
    await tester.pumpAndSettle();
    expect(saved.single.split!.mode, SplitMode.amounts);
    expect(saved.single.split!.parts, {
      'anna': 3000,
      'luca': 3100,
      'marco': 1150,
      'sofia': 1150,
    });
  });

  testWidgets('too much: said under the title and on the page, Save off', (
    tester,
  ) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.enterText(field('Anna'), '90');
    await tester.pumpAndSettle();
    expect(valid, isFalse);
    // On the page behind, and in the sheet.
    expect(find.text('€6.00 too much'), findsNWidgets(2));
    // Emptied, she shares the rest again.
    await tester.enterText(field('Anna'), '');
    await tester.pumpAndSettle();
    expect(typedIn(tester, 'Luca'), '21.00');
    await done(tester);
    expect(
      find.text('Split among everyone'),
      findsOneWidget,
      reason: 'nothing typed is an equal split',
    );
  });

  testWidgets('shares: one each, then two for Anna', (tester) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.tap(mode('½'));
    await tester.pumpAndSettle();
    expect(find.text('4 shares · €21.00 each'), findsOneWidget);
    final before = tester.getTopLeft(find.text('Sofia').last);
    await tester.tap(find.byTooltip('More shares for Anna'));
    await tester.tap(find.byTooltip('Fewer shares for Sofia'));
    await tester.pump();
    await tester.tap(find.byTooltip('Fewer shares for Sofia'));
    await tester.pumpAndSettle();
    expect(find.text('Not included'), findsOneWidget);
    expect(find.text('€42.00'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Marco').last).dy, lessThan(before.dy));
    await done(tester);
    expect(find.text('Split by shares'), findsOneWidget);
    expect(valid, isTrue);
  });

  testWidgets('the rows stay where they are in every mode', (tester) async {
    await pumpForm(tester);
    await openSplit(tester);
    List<double> tops() => [
      for (final e in find.byType(SplitPersonRow).evaluate())
        tester.getTopLeft(find.byWidget(e.widget)).dy,
    ];
    final start = tops();
    for (final symbol in ['½', '%', '€', '=']) {
      await tester.tap(mode(symbol));
      await tester.pumpAndSettle();
      expect(tops(), start, reason: symbol);
    }
  });

  testWidgets('percent: the rest is a percentage too', (tester) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.tap(mode('%'));
    await tester.pumpAndSettle();
    expect(typedIn(tester, 'Anna'), '25');
    await tester.enterText(field('Anna'), '85');
    await tester.pumpAndSettle();
    expect(typedIn(tester, 'Luca'), '5');
    expect(find.text('€71.40'), findsOneWidget);
    await tester.enterText(field('Anna'), '110');
    await tester.pumpAndSettle();
    expect(find.text('10% too much'), findsNWidgets(2));
  });

  testWidgets('saved amounts: the last one can take what is missing', (
    tester,
  ) async {
    await pumpForm(
      tester,
      expense: ExpenseDetails(
        id: 'e',
        name: 'Dinner',
        amount: 84,
        paidBy: anna,
        category: food,
        date: DateTime(2026, 12, 19),
        split: ExpenseSplit(SplitMode.amounts, {'anna': 5000, 'luca': 3400}),
      ),
    );
    await openSplit(tester, 'Split by amounts');
    await tester.enterText(field('Anna'), '40');
    await tester.pumpAndSettle();
    expect(find.text('€10.00 missing'), findsNWidgets(2));
    await tester.tap(find.text('Give the rest to Luca'));
    await tester.pumpAndSettle();
    expect(typedIn(tester, 'Luca'), '44.00');
    expect(valid, isTrue);
  });

  testWidgets('several people: the untyped one gets the rest', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Paid by'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Several people'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(PaidBySheet),
      matching: find.byType(TextField),
    );
    expect(fields, findsNothing);
    await tick(tester, 'Marco');
    expect(fields, findsNWidgets(2));
    await tester.enterText(field('Anna'), '50');
    await tester.pumpAndSettle();
    expect(find.text('The rest, by itself'), findsOneWidget);
    expect(find.text('34.00'), findsOneWidget);
    // On the page behind too.
    expect(find.text('Anna €50.00 · Marco €34.00'), findsOneWidget);
    expect(valid, isTrue);

    // Back to one person: the first one stays, and picking another closes.
    await tester.tap(find.text('One person'));
    await tester.pumpAndSettle();
    expect(fields, findsNothing);
    await tester.tap(find.text('Luca'));
    await tester.pumpAndSettle();
    expect(find.byType(PaidBySheet), findsNothing);
    expect(find.text('Luca'), findsOneWidget);
    save!();
    await tester.pumpAndSettle();
    expect(saved.single.paidBy.id, 'luca');
    expect(saved.single.payers, isNull);
  });

  testWidgets('an expense with parts opens as it was, not changed', (
    tester,
  ) async {
    final expense = ExpenseDetails(
      id: 'e',
      name: 'Rent',
      amount: 900,
      paidBy: anna,
      category: food,
      date: DateTime(2026, 12, 19),
      split: ExpenseSplit(SplitMode.shares, {
        'anna': 200,
        'luca': 100,
        'marco': 100,
        'sofia': 50,
      }),
      payers: {'anna': 60000, 'luca': 30000},
    );
    await pumpForm(tester, expense: expense);
    expect(valid, isFalse, reason: 'nothing to save yet');
    expect(find.text('Split by shares'), findsOneWidget);
    expect(
      find.text('Anna €400.00 · Luca €200.00 · Marco €200.00 · Sofia €100.00'),
      findsOneWidget,
    );
    await openSplit(tester, 'Split by shares');
    expect(find.text('½'), findsNWidgets(2), reason: 'the mode and Sofia');
    expect(find.text('4.5 shares · €200.00 each'), findsOneWidget);
  });

  testWidgets('what is saved: parts, payers, and equal parts as equal', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.text('Paid by'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Several people'));
    await tester.pumpAndSettle();
    await tick(tester, 'Marco');
    await tester.enterText(field('Anna'), '30');
    await tester.pumpAndSettle();
    await done(tester);
    await openSplit(tester);
    await tester.tap(mode('½'));
    await tester.pumpAndSettle();
    await done(tester);
    save!();
    await tester.pumpAndSettle();
    var e = saved.single;
    // Marco paid the most: he is the one shown alone.
    expect(e.paidBy.id, 'marco');
    expect(e.payers, {'anna': 3000, 'marco': 5400});
    expect(e.split, isNull, reason: 'one share each is an equal split');
    expect(e.sharedWith, isNull);

    await openSplit(tester, 'Split by shares');
    await tester.tap(find.byTooltip('More shares for Luca'));
    await tester.pumpAndSettle();
    await done(tester);
    save!();
    await tester.pumpAndSettle();
    e = saved.last;
    expect(e.split!.parts, {
      'anna': 100,
      'luca': 200,
      'marco': 100,
      'sofia': 100,
    });
  });

  testWidgets('the CSV with parts and payers comes back the same', (
    tester,
  ) async {
    await pumpForm(tester);
    final loc = gen.AppLocalizations.of(
      tester.element(find.byType(ExpenseFormComponent)),
    );
    final group = ExpenseGroup(
      title: 'Trip',
      currency: '€',
      participants: people,
      categories: [food],
      timestamp: DateTime(2026, 12, 1),
      expenses: [
        ExpenseDetails(
          name: 'Dinner',
          amount: 84,
          paidBy: anna,
          category: food,
          date: DateTime(2026, 12, 19),
          split: ExpenseSplit(SplitMode.shares, {
            'anna': 200,
            'luca': 100,
            'sofia': 50,
          }),
          payers: {'anna': 5000, 'marco': 3400},
        ),
      ],
    );
    final csv = CsvExporter.generate(group, loc);
    expect(csv, contains('Anna: 50.00; Marco: 34.00'));
    expect(csv, contains('Anna: 48.00; Luca: 24.00; Sofia: 12.00'));
    final table = CsvTable.parse(csv);
    final back = CsvImport.read(
      table,
      CsvImport.detect(table.header),
      payer: 'Me',
    );
    Map<String, double> named(ExpenseGroup g) => {
      for (final p in g.participants) p.name: computeBalances(g)[p.id]!,
    };
    expect(
      named(
        group.copyWith(
          participants: back.participants,
          expenses: back.expenses,
        ),
      ),
      named(group),
    );
  });

  for (final locale in gen.AppLocalizations.supportedLocales) {
    testWidgets('no overflow with large text ($locale)', (tester) async {
      await pumpForm(tester, textScale: 2, locale: locale);
      final gloc = gen.AppLocalizations.of(
        tester.element(find.byType(ExpenseFormComponent)),
      );
      await tester.tap(find.text(gloc.paid_by));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(gloc.payers_several));
      await tester.tap(find.text(gloc.payers_several));
      await tester.pumpAndSettle();
      await tick(tester, 'Marco');
      await tester.tap(find.text(gloc.done));
      await tester.pumpAndSettle();
      await openSplit(tester, gloc.split_everyone);
      for (final symbol in ['€', '%', '½', '=']) {
        await tester.ensureVisible(mode(symbol));
        await tester.tap(mode(symbol));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
