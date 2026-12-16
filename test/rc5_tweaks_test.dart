import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_balances_view.dart';
import 'package:io_caravella_egm/manager/details/widgets/record_payment_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Tweaks from testing 2.6 rc.5 (canvas row "2.6 · Ritocchi dalla rc.5").
final _food = ExpenseCategory(id: 'f', name: 'Food');

ExpenseDetails _expense(double amount, ExpenseParticipant by) => ExpenseDetails(
  name: 'Hotel',
  amount: amount,
  date: DateTime(2026, 12, 10),
  paidBy: by,
  category: _food,
);

ExpenseGroup _group(
  List<ExpenseParticipant> people,
  List<ExpenseDetails> expenses,
) => ExpenseGroup(
  title: 'Trip',
  expenses: expenses,
  participants: people,
  categories: [_food],
  currency: '€',
);

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('alone: what you paid, no bar, a hint and no Settle up', (
    tester,
  ) async {
    final me = ExpenseParticipant(id: 'g', name: 'Gianluigi');
    await tester.pumpWidget(
      _wrap(GroupBalancesView(group: _group([me], [_expense(240, me)]))),
    );
    expect(find.textContaining('240.00'), findsOneWidget);
    expect(find.text('In all'), findsOneWidget);
    expect(find.textContaining('only one in this group'), findsOneWidget);
    expect(find.text('All settled up'), findsNothing);
    expect(find.byType(LayoutBuilder), findsNothing, reason: 'no bar');
  });

  testWidgets('everyone even: no bars', (tester) async {
    final a = ExpenseParticipant(id: 'a', name: 'Anna');
    final b = ExpenseParticipant(id: 'b', name: 'Luca');
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(
          group: _group([a, b], [_expense(50, a), _expense(50, b)]),
        ),
      ),
    );
    expect(find.text('All settled up'), findsOneWidget);
    expect(find.byType(LayoutBuilder), findsNothing);
  });

  testWidgets('Settle up: long names and a big amount fit on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final a = ExpenseParticipant(id: 'a', name: 'Bartolomeo Alessandrini');
    final b = ExpenseParticipant(id: 'b', name: 'Massimiliano Bellavista');
    await tester.pumpWidget(
      _wrap(
        GroupBalancesView(
          group: _group([a, b], [_expense(246913.12, a)]),
          onPaymentsChanged: (_) async {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // Massimiliano pays Bartolomeo, who paid the hotel.
    final row = find.textContaining('Massimiliano Bellavista  →  Bartolomeo');
    expect(row, findsOneWidget);
    // P1: the amount at the right of the names, no buttons on the row.
    final amount = find.byType(CurrencyDisplay).last;
    expect(
      tester.getTopLeft(amount).dx,
      greaterThan(tester.getTopRight(row).dx - 1),
    );
    expect(find.byTooltip('Mark as paid'), findsNothing);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('Record a payment: When is a chip', (tester) async {
    final a = ExpenseParticipant(id: 'a', name: 'Anna');
    final b = ExpenseParticipant(id: 'b', name: 'Luca');
    await tester.pumpWidget(
      _wrap(RecordPaymentSheet(group: _group([a, b], [_expense(100, a)]))),
    );
    expect(find.text('When'), findsOneWidget);
    expect(
      find
              .widgetWithText(FormPill, 'Today', skipOffstage: false)
              .evaluate()
              .isNotEmpty ||
          find
              .byWidgetPredicate(
                (w) => w is FormPill && w.label.startsWith('Today'),
              )
              .evaluate()
              .isNotEmpty,
      isTrue,
    );
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('Record a payment from Settle up: who pays whom is fixed', (
    tester,
  ) async {
    final a = ExpenseParticipant(id: 'a', name: 'Anna');
    final b = ExpenseParticipant(id: 'b', name: 'Luca');
    final group = _group([a, b], [_expense(100, a)]);
    await tester.pumpWidget(
      _wrap(RecordPaymentSheet(group: group, from: 'b', to: 'a', amount: 50)),
    );
    expect(find.widgetWithText(FormPill, 'Luca'), findsOneWidget);
    expect(find.widgetWithText(FormPill, 'Anna'), findsOneWidget);
    expect(find.text('Who gives'), findsNothing);
    expect(find.text('Mark as paid'), findsOneWidget);
    expect(find.byType(ChipSelectorRow<ExpenseParticipant>), findsNothing);

    await tester.pumpWidget(_wrap(RecordPaymentSheet(group: group)));
    expect(find.byType(ChipSelectorRow<ExpenseParticipant>), findsNWidgets(2));
  });
}
