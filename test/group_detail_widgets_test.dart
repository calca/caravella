import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/pages/tabs/usecase/daily_totals_utils.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/details/widgets/grouped_expense_list.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_balances_view.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_map_card.dart';
import 'package:io_caravella_egm/manager/details/widgets/record_payment_sheet.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_statistics_view.dart';
import 'package:material_ui/material_ui.dart';

final _anna = ExpenseParticipant(id: 'a', name: 'Anna');
final _luca = ExpenseParticipant(id: 'l', name: 'Luca');
final _food = ExpenseCategory(id: 'f', name: 'Food');

ExpenseDetails _expense(
  String name,
  double amount,
  DateTime date,
  ExpenseParticipant by, {
  ExpenseLocation? location,
}) => ExpenseDetails(
  name: name,
  amount: amount,
  date: date,
  paidBy: by,
  category: _food,
  location: location,
);

ExpenseGroup _group(List<ExpenseDetails> expenses) => ExpenseGroup(
  title: 'Rome',
  expenses: expenses,
  participants: [_anna, _luca],
  categories: [_food],
  currency: '€',
);

Widget _wrap(Widget child, {bool sliver = false}) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: Scaffold(
    body: sliver
        ? CustomScrollView(slivers: [child])
        : SingleChildScrollView(child: child),
  ),
);

void main() {
  final day1 = DateTime(2026, 10, 16, 9);
  final day2 = DateTime(2026, 10, 17, 20);

  test('groupByDay groups by calendar day, newest first', () {
    final days = WeekGroupedExpenseSliver.groupByDay([
      _expense('Breakfast', 10, day1, _anna),
      _expense('Dinner', 40, day2, _luca),
      _expense('Lunch', 20, day1.add(const Duration(hours: 4)), _luca),
    ]);
    expect(days.map((d) => d.$1.day), [17, 16]);
    expect(days.last.$2.map((e) => e.name), ['Lunch', 'Breakfast']);
  });

  test('groupByWeek groups Monday to Sunday, newest first', () {
    final weeks = WeekGroupedExpenseSliver.groupByWeek([
      _expense('Sun', 10, DateTime(2026, 10, 18), _anna),
      _expense('Mon', 20, DateTime(2026, 10, 12), _luca),
      _expense('Prev Sun', 5, DateTime(2026, 10, 11), _luca),
    ]);
    expect(weeks.map((w) => w.$1), [
      DateTime(2026, 10, 12),
      DateTime(2026, 10, 5),
    ]);
    expect(weeks.first.$2.map((e) => e.name), ['Sun', 'Mon']);
  });

  testWidgets('week sections show the week and its total', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WeekGroupedExpenseSliver(
          expenses: [
            _expense('Breakfast', 10, DateTime(2025, 3, 4), _anna),
            _expense('Lunch', 20, DateTime(2025, 3, 6), _luca),
          ],
          currency: '€',
          onExpenseTap: (_) {},
        ),
        sliver: true,
      ),
    );
    expect(find.text('3 MAR 2025 – 9 MAR 2025'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('the current week is named', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WeekGroupedExpenseSliver(
          expenses: [_expense('Today', 10, DateTime.now(), _anna)],
          currency: '€',
          onExpenseTap: (_) {},
        ),
        sliver: true,
      ),
    );
    expect(find.text('THIS WEEK'), findsOneWidget);
  });

  testWidgets('a week total shows only with more than one expense', (
    tester,
  ) async {
    bool isAmount(Widget w, double v) => w is CurrencyDisplay && w.value == v;
    await tester.pumpWidget(
      _wrap(
        WeekGroupedExpenseSliver(
          expenses: [
            _expense('Breakfast', 10, DateTime(2025, 3, 4), _anna),
            _expense('Lunch', 20, DateTime(2025, 3, 6), _luca),
            _expense('Taxi', 15, DateTime(2025, 3, 12), _luca),
          ],
          currency: '€',
          onExpenseTap: (_) {},
        ),
        sliver: true,
      ),
    );
    // Two expenses: the week shows 30.
    expect(find.byWidgetPredicate((w) => isAmount(w, 30)), findsOneWidget);
    // One expense: 15 only on its row, not again as the week's total.
    expect(find.byWidgetPredicate((w) => isAmount(w, 15)), findsOneWidget);
  });

  testWidgets('balances show who gets back, who owes and how to settle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(group: _group([_expense('Hotel', 100, day1, _anna)])),
      ),
    );
    expect(
      find.bySemanticsLabel('Anna gets back 50.00 €, Paid 100.00 € in all'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Luca owes 50.00 €, Paid 0.00 € in all'),
      findsOneWidget,
    );
    expect(find.text('Paid 100.00 € in all'), findsOneWidget);
    expect(find.bySemanticsLabel('Luca pays Anna 50.00 €'), findsOneWidget);
  });

  testWidgets('balances start from the share per person', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(group: _group([_expense('Hotel', 100, day1, _anna)])),
      ),
    );
    expect(find.text('Share per person'), findsOneWidget);
    expect(find.text('The total divided by 2'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Share per person: 50')),
      findsOneWidget,
    );
  });

  testWidgets('balances say when everyone is even', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(
          group: _group([
            _expense('Hotel', 50, day1, _anna),
            _expense('Dinner', 50, day2, _luca),
          ]),
        ),
      ),
    );
    expect(find.text('All settled up'), findsOneWidget);
  });

  testWidgets('only the top 4 payers are shown', (tester) async {
    final people = [
      for (var i = 0; i < 6; i++) ExpenseParticipant(id: 'p$i', name: 'P$i'),
    ];
    final group = ExpenseGroup(
      title: 'Big',
      currency: '€',
      participants: people,
      categories: [_food],
      expenses: [
        for (var i = 0; i < 6; i++)
          ExpenseDetails(
            name: 'E$i',
            amount: 10.0 * (i + 1),
            date: day1,
            paidBy: people[i],
            category: _food,
          ),
      ],
    );
    await tester.pumpWidget(_wrap(GroupPayersBubbles(group: group)));
    // The name, and the avatar's initials.
    for (final name in ['P5', 'P4', 'P3', 'P2']) {
      expect(find.text(name), findsWidgets);
    }
    expect(find.text('P1'), findsNothing);
    expect(find.text('P0'), findsNothing);
  });

  group('Record a payment (#838)', () {
    Finder inSheet(Finder f) =>
        find.descendant(of: find.byType(RecordPaymentSheet), matching: f);

    testWidgets('the row opens it filled in: Mark as paid pays it in full', (
      tester,
    ) async {
      List<SettlePayment>? saved;
      await tester.pumpWidget(
        _wrap(
          GroupBalancesView(
            group: _group([_expense('Hotel', 100, day1, _anna)]),
            onPaymentsChanged: (p) async => saved = p,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Luca pays Anna')));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('50.00')), findsOneWidget);
      expect(inSheet(find.text('Remind Luca')), findsOneWidget);

      await tester.tap(inSheet(find.text('Mark as paid')));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(saved!.single.fromId, _luca.id);
      expect(saved!.single.toId, _anna.id);
      expect(saved!.single.amount, 50);
    });

    testWidgets('a smaller amount pays part of it', (tester) async {
      List<SettlePayment>? saved;
      await tester.pumpWidget(
        _wrap(
          GroupBalancesView(
            group: _group([_expense('Hotel', 100, day1, _anna)]),
            onPaymentsChanged: (p) async => saved = p,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Luca pays Anna')));
      await tester.pumpAndSettle();
      await tester.enterText(inSheet(find.byType(TextField)), '20');
      await tester.tap(inSheet(find.text('Mark as paid')));
      await tester.pumpAndSettle();
      expect(saved!.single.amount, 20);
    });

    testWidgets('any payment: who gives, to whom, how much', (tester) async {
      List<SettlePayment>? saved;
      await tester.pumpWidget(
        _wrap(
          GroupBalancesView(
            group: _group([_expense('Hotel', 100, day1, _anna)]),
            onPaymentsChanged: (p) async => saved = p,
          ),
        ),
      );
      await tester.tap(find.text('Record a payment'));
      await tester.pumpAndSettle();
      final save = tester.widget<FilledButton>(
        inSheet(find.widgetWithText(FilledButton, 'Save')),
      );
      expect(save.onPressed, isNull, reason: 'nothing chosen yet');

      // Anna gives Luca 30: the first row of names is who gives.
      await tester.tap(inSheet(find.text('Anna')).first);
      await tester.pump();
      // Anna is no longer among whom she can give to.
      expect(inSheet(find.text('Anna')), findsOneWidget);
      await tester.tap(inSheet(find.text('Luca')).last);
      await tester.enterText(inSheet(find.byType(TextField)), '30');
      await tester.pump();
      expect(
        inSheet(
          find.text(
            'It’s not an expense: it only changes what Anna and Luca owe or '
            'get back.',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(inSheet(find.text('Save')));
      await tester.pumpAndSettle();

      final payment = saved!.single;
      expect((payment.fromId, payment.toId, payment.amount), ('a', 'l', 30.0));
    });

    testWidgets('dismissed: nothing changes', (tester) async {
      var called = false;
      await tester.pumpWidget(
        _wrap(
          GroupBalancesView(
            group: _group([_expense('Hotel', 100, day1, _anna)]),
            onPaymentsChanged: (p) async => called = true,
          ),
        ),
      );
      await tester.tap(find.text('Record a payment'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(RecordPaymentSheet), findsNothing);
      expect(called, isFalse);
    });
  });

  testWidgets('a paid payment stays, checked, and can be unticked', (
    tester,
  ) async {
    final group = _group([_expense('Hotel', 100, day1, _anna)]);
    final paidGroup = markSettlementPaid(
      group,
      computeSettlements(group).single,
      date: DateTime(2026, 11, 10),
    );
    List<SettlePayment>? saved;
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(
          group: paidGroup,
          onPaymentsChanged: (p) async => saved = p,
        ),
      ),
    );
    expect(find.text('All settled up'), findsOneWidget);
    expect(find.text('Paid · Nov 10'), findsOneWidget);
    expect(find.bySemanticsLabel('Luca paid Anna 50.00 €'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Luca owes 50.00 €')), findsNothing);
    // No reminder for a payment already made.
    expect(find.byTooltip('Send reminder: Luca'), findsNothing);
    await tester.tap(find.byTooltip('Mark as not paid'));
    expect(saved, isEmpty);
  });

  testWidgets('without a callback Settle up is read-only', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(group: _group([_expense('Hotel', 100, day1, _anna)])),
      ),
    );
    expect(find.byTooltip('Mark as paid'), findsNothing);
    expect(find.text('Record a payment'), findsNothing);
  });

  test('payer avatars grow with what they paid', () {
    expect(
      GroupPayersBubbles.sizeFor(100, 100),
      greaterThan(GroupPayersBubbles.sizeFor(25, 100)),
    );
    expect(
      GroupPayersBubbles.sizeFor(0, 100),
      GroupPayersBubbles.sizeFor(0, 0),
    );
  });

  test('places are counted once per spot', () {
    ExpenseLocation at(double lat, double lon) =>
        ExpenseLocation(latitude: lat, longitude: lon);
    final group = _group([
      _expense('A', 1, day1, _anna, location: at(45.0001, 9.0001)),
      _expense('B', 1, day1, _anna, location: at(45.0002, 9.0002)),
      _expense('C', 1, day1, _anna, location: at(46, 10)),
      _expense('D', 1, day1, _anna),
    ]);
    expect(groupPlacesCount(group), 2);
    expect(groupPlacesCount(_group([])), 0);
  });

  test('highest expense and most expensive day', () {
    final group = _group([
      _expense('Breakfast', 10, day1, _anna),
      _expense('Lunch', 30, day1.add(const Duration(hours: 4)), _luca),
      _expense('Dinner', 35, day2, _luca),
    ]);
    expect(highestExpense(group)?.name, 'Dinner');
    final (day, total) = mostExpensiveDay(group)!;
    expect(day, DateTime(2026, 10, 16));
    expect(total, 40);
    expect(highestExpense(_group([])), isNull);
    expect(mostExpensiveDay(_group([])), isNull);
  });

  group('map card', () {
    final placed = _expense(
      'Lunch',
      10,
      day1,
      _anna,
      location: ExpenseLocation(latitude: 45, longitude: 9),
    );

    testWidgets('with places: opens the map', (tester) async {
      await tester.pumpWidget(_wrap(GroupMapCard(group: _group([placed]))));
      expect(find.text('1 place'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });

    testWidgets('no places, location off: leads to the setting', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        _wrap(
          GroupMapCard(
            group: _group([_expense('Lunch', 10, day1, _anna)]),
            onEnableLocation: () => opened++,
          ),
        ),
      );
      expect(find.textContaining('Turn on automatic location'), findsOneWidget);
      await tester.tap(find.byType(GroupMapCard));
      expect(opened, 1);
    });

    testWidgets('no places, location on: a note, not tappable', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        _wrap(
          GroupMapCard(
            group: _group([
              _expense('Lunch', 10, day1, _anna),
            ]).copyWith(autoLocationEnabled: true),
            onEnableLocation: () => opened++,
          ),
        ),
      );
      expect(find.text('No expenses with a place yet'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      await tester.tap(find.byType(GroupMapCard));
      expect(opened, 0);
    });
  });

  testWidgets('statistics at 200% text: no overflow, records stacked', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final group = _group([
      _expense('Breakfast', 10, day1, _anna),
      _expense('Dinner', 35, day2, _luca),
    ]);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: _wrap(GroupStatisticsView(group: group)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final highest = tester.getTopLeft(find.text('Highest expense'));
    final day = tester.getTopLeft(find.text('Most expensive day'));
    expect(day.dy, greaterThan(highest.dy), reason: 'one per row');
  });

  test('most expensive month', () {
    final group = _group([
      _expense('Rent', 500, DateTime(2026, 9, 1), _anna),
      _expense('Bills', 120, DateTime(2026, 9, 20), _luca),
      _expense('Rent', 550, DateTime(2026, 10, 1), _anna),
    ]);
    final (month, total) = mostExpensiveMonth(group)!;
    expect(month, DateTime(2026, 9));
    expect(total, 620);
    expect(mostExpensiveMonth(_group([])), isNull);
  });

  testWidgets('spending pace: average per day, over what, and counts', (
    tester,
  ) async {
    final pace = SpendingPace(
      unit: SpendingPaceUnit.day,
      start: DateTime(2026, 10, 16),
      end: DateTime(2026, 10, 25),
      periods: 10,
      activePeriods: 8,
      total: 1354.80,
      expenseCount: 14,
    );
    await tester.pumpWidget(_wrap(SpendingPaceCard(pace: pace, currency: '€')));
    expect(find.text('SPENDING PACE'), findsOneWidget);
    expect(find.text('per day'), findsOneWidget);
    expect(find.textContaining('Average over 10 days'), findsOneWidget);
    expect(find.text('14 expenses'), findsOneWidget);
    expect(find.textContaining('per expense'), findsOneWidget);
    expect(find.text('8 of 10 days with expenses'), findsOneWidget);
  });

  testWidgets('spending pace: long groups are per month', (tester) async {
    final pace = SpendingPace(
      unit: SpendingPaceUnit.month,
      start: DateTime(2026, 3, 1),
      end: DateTime(2026, 9, 30),
      periods: 7,
      activePeriods: 3,
      total: 1400,
      expenseCount: 3,
    );
    await tester.pumpWidget(_wrap(SpendingPaceCard(pace: pace, currency: '€')));
    expect(find.text('per month'), findsOneWidget);
    expect(find.textContaining('Average over 7 months'), findsOneWidget);
    expect(find.text('3 of 7 months with expenses'), findsOneWidget);
  });

  test('days and months with expenses agree with the number', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.stats_active_days(1, 1), '1 of 1 day with expenses');
    expect(en.stats_active_days(1, 3), '1 of 3 days with expenses');
    expect(en.stats_active_months(1, 1), '1 of 1 month with expenses');

    final it = lookupAppLocalizations(const Locale('it'));
    expect(it.stats_active_days(1, 1), '1 giorno su 1 con spese');
    expect(it.stats_active_days(1, 3), '1 giorno su 3 con spese');
    expect(it.stats_active_days(2, 3), '2 giorni su 3 con spese');
    expect(it.stats_active_months(1, 2), '1 mese su 2 con spese');

    final es = lookupAppLocalizations(const Locale('es'));
    expect(es.stats_active_days(1, 1), '1 de 1 día con gastos');
    expect(es.stats_active_months(2, 3), '2 de 3 meses con gastos');

    final pt = lookupAppLocalizations(const Locale('pt'));
    expect(pt.stats_active_days(1, 1), '1 de 1 dia com despesas');
    expect(pt.stats_active_months(1, 1), '1 de 1 mês com despesas');
  });

  testWidgets('spending pace amounts use the language decimal separator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('it'),
        home: Scaffold(
          body: SpendingPaceCard(
            pace: SpendingPace(
              unit: SpendingPaceUnit.day,
              start: DateTime(2026, 11, 5),
              end: DateTime(2026, 11, 5),
              periods: 1,
              activePeriods: 1,
              total: 67,
              expenseCount: 3,
            ),
            currency: '€',
            participants: 2,
          ),
        ),
      ),
    );

    expect(find.text('22,33 € a spesa'), findsOneWidget);
    expect(find.text('33,50 € a testa'), findsOneWidget);
    expect(find.text('1 giorno su 1 con spese'), findsOneWidget);
  });

  group('statistics chart', () {
    Future<void> pump(WidgetTester tester, ExpenseGroup group) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(GroupStatisticsView(group: group)));
      await tester.pumpAndSettle();
    }

    testWidgets('three expenses on the same day show one bar', (tester) async {
      final today = DateTime.now();
      await pump(
        tester,
        _group([
          _expense('Lunch', 20, today, _anna),
          _expense('Dinner', 35.5, today, _anna),
          _expense('Taxi', 12, today, _luca),
        ]),
      );

      expect(find.text('DAY BY DAY'), findsOneWidget);
      expect(find.byKey(SpendingBars.barKey(0)), findsOneWidget);
      expect(find.byKey(SpendingBars.barKey(1)), findsNothing);
      expect(find.text('67.50 €'), findsOneWidget);
    });

    testWidgets('whole amounts above the bars have no decimals', (
      tester,
    ) async {
      final today = DateTime.now();
      await pump(
        tester,
        _group([
          _expense('Lunch', 30, today.subtract(const Duration(days: 1)), _anna),
          _expense('Dinner', 40, today, _anna),
        ]),
      );

      expect(find.text('30 €'), findsOneWidget);
      expect(find.text('40 €'), findsOneWidget);
    });
  });

  group('one spending chart, step by length', () {
    final now = DateTime(2026, 10, 19);
    ExpenseGroup span(DateTime from, DateTime to) => _group([
      _expense('first', 10, from, _anna),
      _expense('last', 20, to, _luca),
    ]);

    test('up to 31 days: day by day over the whole period', () {
      final s = buildGroupSpendingSeries(
        span(DateTime(2026, 10, 1), DateTime(2026, 10, 10)),
        now: now,
      )!;
      expect(s.step, SpendingStep.day);
      expect(s.values.length, 10);
      expect(s.values.first, 10);
      expect(s.values.last, 20);
    });

    test('up to ~6 months: week by week', () {
      final s = buildGroupSpendingSeries(
        span(DateTime(2026, 6, 1), DateTime(2026, 8, 30)),
        now: now,
      )!;
      expect(s.step, SpendingStep.week);
      expect(s.values.reduce((a, b) => a + b), 30);
    });

    test('longer: month by month', () {
      final s = buildGroupSpendingSeries(
        span(DateTime(2025, 1, 15), DateTime(2026, 3, 2)),
        now: now,
      )!;
      expect(s.step, SpendingStep.month);
      expect(s.values.length, 15);
      expect(s.values.first, 10);
      expect(s.values.last, 20);
    });

    test('an ongoing group stops at today', () {
      final g = ExpenseGroup(
        title: 'Flat',
        expenses: [_expense('rent', 100, DateTime(2026, 10, 3), _anna)],
        participants: [_anna],
        currency: '€',
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2027, 6, 30),
      );
      final s = buildGroupSpendingSeries(g, now: now)!;
      expect(s.step, SpendingStep.day);
      expect(s.end, now);
    });
  });

  testWidgets('balances: share the summary or a reminder', (tester) async {
    final shared = <String>[];
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(
          group: _group([_expense('Hotel', 100, day1, _anna)]),
          share: (text) async => shared.add(text),
        ),
      ),
    );
    // Read-only (no payments callback): the row sends the reminder.
    await tester.tap(find.bySemanticsLabel(RegExp('^Luca pays Anna')));
    await tester.tap(find.text('Share balances'));
    expect(shared, [
      'Hi Luca! For “Rome” you owe 50.00 € to Anna.',
      'Rome · balances\nLuca → Anna: 50.00 €\n'
          'Total 100.00 € · 50.00 € per person',
    ]);
  });

  testWidgets('expense row: calendar date, payer · category, amount', (
    tester,
  ) async {
    final e = _expense('Ferry', 86, DateTime(2026, 10, 16, 9), _luca);
    var tapped = 0;
    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            ExpenseDayRow(expense: e, currency: '€', onTap: () => tapped++),
            ExpenseDayRow(expense: e, currency: '€', showMonth: true),
          ],
        ),
      ),
    );
    expect(find.text('FRI'), findsOneWidget);
    expect(find.text('OCT'), findsOneWidget);
    expect(find.text('16'), findsNWidgets(2));
    expect(find.text('Luca · Food'), findsNWidgets(2));
    await tester.tap(find.text('FRI'));
    expect(tapped, 1);
    expect(
      find.bySemanticsLabel(RegExp(r'^Ferry, Luca · Food, Friday, October 16')),
      findsNWidgets(2),
    );
  });
}
