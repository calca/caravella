import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/main/caravella_app.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/expense/state/expense_form_controller.dart';
import 'package:io_caravella_egm/manager/expense/state/expense_form_state.dart';
import 'package:io_caravella_egm/manager/expense/widgets/part_field.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_row.dart';
import 'package:io_caravella_egm/manager/group/pages/expense_group_split_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

/// How a group usually splits (#878, canvas Split28Gruppo), and several
/// payers in Home (#879, canvas Split28Avatar).
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sofia = ExpenseParticipant(name: 'Sofia', id: 'sofia');
  final people = [anna, luca, marco, sofia];
  final home = ExpenseCategory(name: 'Home', id: 'home');
  final shares = GroupSplit(SplitMode.shares, {
    'anna': 200,
    'luca': 100,
    'marco': 100,
    'sofia': 50,
  });
  final percent = GroupSplit(SplitMode.percent, {
    'anna': 5000,
    'luca': 2500,
    'marco': 2500,
    'sofia': 0,
  });

  ExpenseDetails rent({
    List<String>? sharedWith,
    ExpenseSplit? split,
    Map<String, int>? payers,
  }) => ExpenseDetails(
    id: 'rent',
    name: 'Rent',
    amount: 900,
    category: home,
    paidBy: anna,
    date: DateTime(2026, 12, 1),
    sharedWith: sharedWith,
    split: split,
    payers: payers,
  );

  Widget app(Widget child, {double textScale = 1}) => ToastProvider.create(
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: gen.AppLocalizations.supportedLocales,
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

  group('a new expense', () {
    ExpenseFormController form(GroupSplit? rule) {
      final c = ExpenseFormController(
        initialState: ExpenseFormState.initial(
          participants: people,
          categories: [home],
          defaultSplit: rule,
        ),
        categories: [home],
        defaultSplit: rule,
      )..finishInitialization();
      addTearDown(c.dispose);
      return c;
    }

    test('starts from the rule, also after the one before', () {
      final c = form(shares);
      expect(c.state.split!.parts, shares.parts);
      expect(c.state.isDirty, isFalse);
      c.setSplitMode(null, people);
      expect(c.state.split, isNull);
      c.reset(participants: people, categories: [home]);
      expect(c.state.split!.parts, shares.parts);
      expect(form(null).state.split, isNull);
    });

    test('for some people: their parts, back to 100%', () {
      final c = form(percent);
      c.setSplitMode(null, people);
      c.updateSharedWith(['anna', 'luca']);
      c.setSplitMode(SplitMode.percent, people);
      expect(c.state.split!.parts, {'anna': 6667, 'luca': 3333});
    });
  });

  testWidgets('the list says only what is not as usual', (tester) async {
    Future<void> row(ExpenseDetails e, GroupSplit? rule) => tester.pumpWidget(
      app(
        Scaffold(
          body: ExpenseDayRow(
            expense: e,
            currency: '€',
            participants: people,
            usualSplit: rule,
          ),
        ),
      ),
    );
    final usual = rent(split: ExpenseSplit(shares.mode, shares.parts));
    await row(usual, shares);
    expect(find.text('Anna · Home'), findsOneWidget);
    await row(usual, null);
    expect(find.text('Anna · Home · by shares'), findsOneWidget);
    await row(rent(), shares);
    expect(find.text('Anna · Home · equally'), findsOneWidget);
    await row(rent(), null);
    expect(find.text('Anna · Home'), findsOneWidget);
    await row(rent(sharedWith: ['sofia']), shares);
    expect(find.text('Anna · Home · for Sofia'), findsOneWidget);
  });

  group('the page', () {
    late bool? popped;

    Future<void> open(
      WidgetTester tester, {
      GroupSplit? rule,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      popped = null;
      final trip = ExpenseGroup(
        id: 'house',
        title: 'House',
        currency: '€',
        participants: people,
        categories: [home],
        expenses: [rent()],
        defaultSplit: rule,
      );
      await tester.runAsync(() async {
        ExpenseGroupRepositoryFactory.reset();
        useTestDatabase();
        await ExpenseGroupStorageV2.addExpenseGroup(trip);
      });
      await tester.pumpWidget(
        app(
          textScale: textScale,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  popped = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => ExpenseGroupSplitPage(trip: trip),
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

    Future<GroupSplit?> leave(WidgetTester tester) async {
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).last,
      );
      await navigator.maybePop();
      for (var i = 0; i < 40 && popped == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      final group = await tester.runAsync(
        () => ExpenseGroupStorageV2.getTripById('house'),
      );
      return group!.defaultSplit;
    }

    testWidgets('shares: saved on leaving, zero too', (tester) async {
      await open(tester);
      expect(find.byType(PartRow), findsNothing);
      await tester.tap(find.text('Shares'));
      await tester.pumpAndSettle();
      expect(find.text('25%'), findsNWidgets(4));
      await tester.tap(find.byTooltip('More shares for Anna'));
      await tester.tap(find.byTooltip('Fewer shares for Sofia'));
      await tester.pump();
      expect(find.text('44.4%'), findsOneWidget);
      expect(find.text('11.1%'), findsOneWidget);
      await tester.tap(find.byTooltip('Fewer shares for Sofia'));
      await tester.pumpAndSettle();
      expect(find.text('Not in new expenses'), findsOneWidget);
      final saved = await leave(tester);
      expect(popped, isTrue);
      expect(saved!.mode, SplitMode.shares);
      expect(saved.parts, {'anna': 200, 'luca': 100, 'marco': 100, 'sofia': 0});
    });

    testWidgets('percent that don\'t make 100 are not saved', (tester) async {
      await open(tester, rule: shares);
      await tester.tap(find.text('%'));
      await tester.pumpAndSettle();
      expect(find.text('100% of 100%'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '10');
      await tester.pumpAndSettle();
      expect(find.textContaining('missing'), findsOneWidget);
      expect(await leave(tester), shares);
      expect(popped, isFalse);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });

    testWidgets('one share each is equally; untouched changes nothing', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Shares'));
      await tester.pumpAndSettle();
      expect(await leave(tester), isNull);
      await open(tester, rule: shares);
      expect(await leave(tester), shares);
      expect(popped, isFalse);
    });

    testWidgets('back to equally', (tester) async {
      await open(tester, rule: shares);
      await tester.tap(find.text('Equally'));
      await tester.pumpAndSettle();
      expect(await leave(tester), isNull);
      expect(popped, isTrue);
    });

    testWidgets('fits at 200% text', (tester) async {
      await open(tester, rule: percent, textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Shares'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('several payers: two avatars, or the first and how many', (
    tester,
  ) async {
    Future<void> card(Map<String, int>? payers) async {
      final e = rent(payers: payers);
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (c) {
              context = c;
              final several = SplitText.severalPayers(
                gen.AppLocalizations.of(context),
                e,
                people,
              );
              return Scaffold(
                body: ExpenseAmountCard(
                  title: e.name!,
                  amount: e.amount!,
                  checked: true,
                  paidBy: e.paidBy,
                  payers: several?.$1 ?? const [],
                  payersLabel: several?.$2,
                  compact: true,
                ),
              );
            },
          ),
        ),
      );
    }

    await card(null);
    expect(find.text('AN'), findsOneWidget);
    expect(find.text('LU'), findsNothing);
    final alone = tester.getSize(find.byType(PayersAvatar));
    await card({'anna': 30000, 'luca': 60000});
    expect(find.text('AN'), findsOneWidget);
    expect(find.text('LU'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Anna and Luca')), findsOneWidget);
    // Same room as one, so the rows stay aligned.
    expect(tester.getSize(find.byType(PayersAvatar)), alone);
    await card({'anna': 20000, 'luca': 60000, 'sofia': 10000});
    expect(find.text('LU'), findsOneWidget, reason: 'paid the most');
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('AN'), findsNothing);
  });
}
