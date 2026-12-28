import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/main/app_shell.dart';
import 'package:io_caravella_egm/main/caravella_app.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/expense/pages/expense_form_page.dart';
import 'package:io_caravella_egm/manager/expense/widgets/when_sheet.dart';
import 'package:io_caravella_egm/manager/group/pages/expense_group_recurring_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

/// Expenses that repeat (#602, canvas Ric28*).
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final home = ExpenseCategory(name: 'Home', id: 'home');
  final now = DateTime.now();
  // The first of last month: added by the rule on the first of this one.
  final start = DateTime(now.year, now.month - 1, 1, 9);

  final rent = ExpenseDetails(
    id: 'rent',
    name: 'Rent',
    amount: 900,
    category: home,
    paidBy: anna,
    date: start,
  );
  final rule = RecurringExpense.startingFrom(
    rent,
    RepeatEvery.month,
    now: start,
  );

  ExpenseGroup house({List<RecurringExpense> recurring = const []}) =>
      ExpenseGroup(
        id: 'house',
        title: 'House',
        currency: '€',
        participants: [anna, luca],
        categories: [home],
        expenses: [rent],
        recurring: recurring,
      );

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.reset();
    await PreferencesService.initialize();
  });

  Widget app(Widget child, {double textScale = 1}) => ToastProvider.create(
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: gen.AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      theme: CaravellaThemes.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: AppFrame(child: child),
      ),
      home: child,
    ),
  );

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Real database work, seen by the widgets.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('the form', () {
    late List<(ExpenseDetails, RepeatEdit?)> saved;

    Future<void> open(
      WidgetTester tester,
      ExpenseGroup group, {
      ExpenseDetails? expense,
      double textScale = 1,
    }) async {
      tall(tester);
      saved = [];
      await tester.pumpWidget(
        app(
          textScale: textScale,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ExpenseFormPage(
                    group: group,
                    initialExpense: expense,
                    onExpenseSaved: (e, repeat) => saved.add((e, repeat)),
                    onCategoryAdded: (_) {},
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    // The row of the date opens the sheet, "Never" there opens the menu.
    Future<void> choose(WidgetTester tester, String from, String every) async {
      await tester.tap(find.byIcon(Icons.event_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(WhenSheet), findsOneWidget);
      await tester.tap(find.text(from).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(every).last);
      await tester.pumpAndSettle();
    }

    Future<void> done(WidgetTester tester) async {
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(WhenSheet), findsNothing);
    }

    testWidgets('made to repeat from the date\'s sheet', (tester) async {
      await open(tester, house(), expense: rent);
      expect(find.text('Doesn’t repeat'), findsOneWidget);
      await choose(tester, 'Never', 'Every month');
      expect(find.text('Repeats'), findsOneWidget);
      expect(find.textContaining('next: '), findsWidgets);
      expect(find.text('No end'), findsOneWidget);
      await done(tester);
      expect(
        find.textContaining('Every month, on day 1 · next:'),
        findsOneWidget,
      );
      await choose(tester, 'Every month', 'Every week');
      await done(tester);
      await save(tester);
      expect(saved.single.$2!.every, RepeatEvery.week);
      expect(saved.single.$2!.until, isNull);
    });

    testWidgets('back to never saves nothing', (tester) async {
      await open(tester, house(), expense: rent);
      await choose(tester, 'Never', 'Every month');
      await tester.tap(find.text('Every month').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Never').last);
      await tester.pumpAndSettle();
      expect(find.text('No end'), findsNothing);
      await done(tester);
      expect(find.text('Doesn’t repeat'), findsOneWidget);
      await save(tester);
      expect(saved.single.$2, isNull);
    });

    final repeating = house(recurring: [rule]);

    testWidgets('changed: only this one, the next too, or back', (
      tester,
    ) async {
      Future<void> change(String choice) async {
        await open(tester, repeating, expense: rent);
        expect(find.textContaining('Every month, on day 1'), findsOneWidget);
        await tester.enterText(find.byType(TextField).at(1), '950');
        await save(tester);
        expect(find.text('What do you want to change?'), findsOneWidget);
        expect(find.textContaining('stay at €900.00'), findsOneWidget);
        expect(find.textContaining('€950.00 from '), findsOneWidget);
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();
      }

      await change('Only this one');
      expect(saved.single.$1.amount, 950);
      expect(saved.single.$2, isNull);
      await change('This and the next ones');
      expect(saved.single.$2!.changeNext, isTrue);
      await change('Cancel');
      expect(saved, isEmpty);
      expect(find.byType(ExpenseFormPage), findsOneWidget);
    });

    testWidgets('only the note changed: nothing asked', (tester) async {
      await open(tester, repeating, expense: rent);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'December');
      await save(tester);
      expect(saved.single.$1.note, 'December');
      expect(saved.single.$2, isNull);
    });

    testWidgets('stopped', (tester) async {
      await open(tester, repeating, expense: rent);
      await choose(tester, 'Every month', 'Never');
      expect(find.textContaining('No more will be added'), findsOneWidget);
      await done(tester);
      expect(find.text('Doesn’t repeat any more'), findsOneWidget);
      await save(tester);
      expect(saved.single.$2, isNotNull);
      expect(saved.single.$2!.every, isNull);
    });

    testWidgets('fits at 200% text', (tester) async {
      await open(tester, repeating, expense: rent, textScale: 2);
      await tester.ensureVisible(find.textContaining('Every month, on day 1'));
      await tester.tap(find.textContaining('Every month, on day 1'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the list marks it, also for TalkBack', (tester) async {
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Column(
            children: [
              ExpenseDayRow(expense: rent, currency: '€', repeats: true),
              ExpenseDayRow(expense: rent, currency: '€'),
            ],
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Repeats')), findsOneWidget);
    final rows = find.byType(ExpenseDayRow);
    expect(tester.getSize(rows.first), tester.getSize(rows.last));
  });

  testWidgets('the group\'s page: next, ended, and stopping one with no '
      'expenses left', (tester) async {
    tall(tester);
    final gym = RecurringExpense.startingFrom(
      rent.copyWith(id: 'gym', name: 'Gym', amount: 40),
      RepeatEvery.week,
      now: now,
    );
    final ended = RecurringExpense.startingFrom(
      rent.copyWith(id: 'pool', name: 'Pool', amount: 55),
      RepeatEvery.month,
      now: start,
    ).stopped(start.millisecondsSinceEpoch + 1);
    final trip = house(recurring: [rule, gym, ended]).copyWith(
      expenses: [
        rent,
        rent.copyWith(id: 'pool', name: 'Pool'),
      ],
    );
    await tester.runAsync(() async {
      ExpenseGroupRepositoryFactory.reset();
      useTestDatabase();
      await ExpenseGroupStorageV2.addExpenseGroup(trip);
    });
    await tester.pumpWidget(app(ExpenseGroupRecurringPage(trip: trip)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Every week · next:'), findsOneWidget);
    expect(
      find.text('Ended'.toUpperCase()).evaluate().length +
          find.text('Ended').evaluate().length,
      1,
    );
    expect(find.textContaining('ended '), findsOneWidget);

    await tester.tap(find.text('Rent'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gym'));
    await tester.pumpAndSettle();
    expect(find.text('Stop “Gym”?'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await settle(tester);
    expect(find.text('Gym'), findsNothing);
    final stored = await tester.runAsync(
      () => ExpenseGroupStorageV2.getTripById('house'),
    );
    expect(stored!.activeRecurring.single.id, rule.id);
  });

  testWidgets('undoing an archive puts them back', (tester) async {
    final group = await tester.runAsync(() async {
      ExpenseGroupRepositoryFactory.reset();
      useTestDatabase();
      await ExpenseGroupStorageV2.addExpenseGroup(house(recurring: [rule]));
      await ExpenseGroupStorageV2.updateGroupArchive('house', true);
      await ExpenseGroupStorageV2.updateGroupArchive('house', false);
      final stopped = await ExpenseGroupStorageV2.getTripById('house');
      expect(stopped!.activeRecurring, isEmpty);
      await ExpenseGroupStorageV2.restoreRecurring(house(recurring: [rule]));
      return ExpenseGroupStorageV2.getTripById('house');
    });
    expect(group!.activeRecurring.single.next, rule.next);
  });

  testWidgets('opening the app adds the ones due and says so, once', (
    tester,
  ) async {
    tall(tester);
    await tester.runAsync(() async {
      ExpenseGroupRepositoryFactory.reset();
      useTestDatabase();
      await ExpenseGroupStorageV2.addExpenseGroup(house(recurring: [rule]));
    });
    await tester.pumpWidget(
      app(const AppShell(home: Text('home'), groups: Text('groups'))),
    );
    await settle(tester);
    expect(find.text('1 repeating expense added'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    final stored = await tester.runAsync(
      () => ExpenseGroupStorageV2.getTripById('house'),
    );
    expect(stored!.expenses, hasLength(2));
    expect(stored.expenses.first.date, DateTime(now.year, now.month, 1, 9));

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.textContaining('repeating expense'), findsNothing);
  });
}
