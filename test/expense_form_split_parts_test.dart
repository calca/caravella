import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/details/export/csv_exporter.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_component.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_config.dart';
import 'package:io_caravella_egm/manager/expense/state/split_entry.dart';
import 'package:io_caravella_egm/manager/expense/widgets/part_field.dart';
import 'package:material_ui/material_ui.dart';

/// #878 and #879 in the expense form (canvas Split28A, Split28Importi and
/// Split28Paga).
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
                editHeader: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String name) => find.descendant(
    of: find.ancestor(of: find.text(name).last, matching: find.byType(PartRow)),
    matching: find.byType(TextField),
  );

  Future<void> openSplit(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FormPill, 'For whom'));
    await tester.pumpAndSettle();
  }

  testWidgets('shares: one each, then two for Anna', (tester) async {
    await pumpForm(tester);
    expect(find.text('Shares'), findsNothing, reason: 'only once opened');
    await openSplit(tester);
    await tester.tap(find.text('Shares'));
    await tester.pumpAndSettle();
    expect(find.text('4 shares · €21.00 each'), findsOneWidget);
    // A touch elsewhere (scrolling) leaves it open; the arrow closes it.
    await tester.tap(find.text('CATEGORY'));
    await tester.pumpAndSettle();
    expect(find.text('Shares'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.expand_less_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Shares'), findsNothing);
    await tester.tap(find.text('Split by shares'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More shares for Anna'));
    await tester.tap(find.byTooltip('Fewer shares for Sofia'));
    await tester.pump();
    await tester.tap(find.byTooltip('Fewer shares for Sofia'));
    await tester.pumpAndSettle();
    expect(find.text('€42.00'), findsOneWidget);
    expect(find.textContaining('Paid by Anna · by shares'), findsOneWidget);
    expect(valid, isTrue);
  });

  testWidgets('amounts: Save is off until they add up; the rest in a tap', (
    tester,
  ) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.tap(find.text('Amounts'));
    await tester.pumpAndSettle();
    expect(find.text('€84.00 missing'), findsOneWidget);
    expect(valid, isFalse);
    await tester.enterText(field('Anna'), '28');
    await tester.enterText(field('Luca'), '31,00');
    await tester.enterText(field('Marco'), '15');
    await tester.pumpAndSettle();
    // Under the parts and, for when the keyboard hides that, the title.
    expect(find.text('€10.00 missing'), findsNWidgets(2));
    expect(valid, isFalse);
    await tester.tap(find.text('Give the rest to Sofia'));
    await tester.pumpAndSettle();
    expect(find.text('€84.00 of €84.00'), findsOneWidget);
    expect(valid, isTrue);
    await tester.enterText(field('Anna'), '30');
    await tester.pumpAndSettle();
    expect(find.text('€2.00 too much'), findsNWidgets(2));
    expect(valid, isFalse);
  });

  testWidgets('percent: what is missing is a percentage', (tester) async {
    await pumpForm(tester);
    await openSplit(tester);
    await tester.tap(find.text('%'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Anna'), '85');
    await tester.pumpAndSettle();
    expect(find.text('15% missing'), findsNWidgets(2));
  });

  testWidgets('several people: the untyped one gets the rest', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Several people'));
    await tester.pumpAndSettle();
    expect(find.byType(PartRow), findsNothing);
    await tester.tap(find.text('Marco'));
    await tester.pumpAndSettle();
    expect(find.byType(PartRow), findsNWidgets(2));
    await tester.enterText(field('Anna'), '50');
    await tester.pumpAndSettle();
    expect(find.text('The rest, by itself'), findsOneWidget);
    expect(find.text('34.00'), findsOneWidget);
    expect(find.textContaining('Paid by Anna and Marco'), findsOneWidget);
    expect(valid, isTrue);

    // Back to one person: the first one stays.
    await tester.tap(find.text('One person'));
    await tester.pumpAndSettle();
    expect(find.byType(PartRow), findsNothing);
    expect(find.textContaining('Paid by Anna ·'), findsOneWidget);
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
    await tester.tap(find.text('Split by shares'));
    await tester.pumpAndSettle();
    expect(find.text('½'), findsOneWidget);
    expect(find.text('4.5 shares · €200.00 each'), findsOneWidget);
  });

  testWidgets('what is saved: parts, payers, and equal parts as equal', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.text('Several people'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marco'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Anna'), '30');
    await openSplit(tester);
    await tester.tap(find.text('Shares'));
    await tester.pumpAndSettle();
    save!();
    await tester.pumpAndSettle();
    var e = saved.single;
    // Marco paid the most: he is the one shown alone.
    expect(e.paidBy.id, 'marco');
    expect(e.payers, {'anna': 3000, 'marco': 5400});
    expect(e.split, isNull, reason: 'one share each is an equal split');
    expect(e.sharedWith, isNull);

    await tester.tap(find.byTooltip('More shares for Luca'));
    await tester.pumpAndSettle();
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
      await tester.tap(find.widgetWithText(FormPill, gloc.payers_several));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marco'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(FormPill, gloc.split_title),
      );
      await tester.tap(find.widgetWithText(FormPill, gloc.split_title));
      await tester.pumpAndSettle();
      for (final mode in [
        gloc.split_mode_amounts,
        '%',
        gloc.split_mode_shares,
      ]) {
        await tester.ensureVisible(find.text(mode).first);
        await tester.tap(find.text(mode).first);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
