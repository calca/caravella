import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_balances_view.dart';
import 'package:io_caravella_egm/manager/details/widgets/record_payment_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

/// #876, canvas Pay27F1–F3: "How to pay Anna" in the payment sheet that a
/// payment still to make opens, with adding a way right in the box.
void main() {
  final anna = ExpenseParticipant(id: 'anna', name: 'Anna');
  final marco = ExpenseParticipant(id: 'marco', name: 'Marco');
  final food = ExpenseCategory(id: 'f', name: 'Food');
  final paypal = Payout.parse(PayoutKind.paypal, 'AnnaRossi')!;
  final iban = Payout.parse(PayoutKind.iban, 'GB82WEST12345698765432')!;

  ExpenseGroup trip({Map<String, List<Payout>> payouts = const {}}) =>
      ExpenseGroup(
        id: 'g',
        title: 'Norway',
        currency: '€',
        currencyCode: 'EUR',
        participants: [anna, marco],
        categories: [food],
        expenses: [
          ExpenseDetails(
            name: 'Hotel',
            category: food,
            amount: 84,
            paidBy: anna,
            date: DateTime(2026, 8, 2),
          ),
        ],
        payouts: payouts,
      );

  Widget app(Widget body) => ToastProvider.create(
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      theme: CaravellaThemes.light,
      home: Scaffold(body: body),
    ),
  );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
  }

  Future<({List<String> shared, List<(String, List<Payout>)> saved})> pump(
    WidgetTester tester,
    ExpenseGroup group,
  ) async {
    phone(tester);
    final shared = <String>[];
    final saved = <(String, List<Payout>)>[];
    await tester.pumpWidget(
      app(
        SingleChildScrollView(
          child: GroupBalancesView(
            group: group,
            share: (t) async => shared.add(t),
            onPaymentsChanged: (_) async {},
            onPayoutsChanged: (id, ways) async => saved.add((id, ways)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Marco pays Anna')));
    await tester.pumpAndSettle();
    return (shared: shared, saved: saved);
  }

  testWidgets('no ways yet: added right in the sheet', (tester) async {
    final r = await pump(tester, trip());
    expect(find.text('How to pay Anna'), findsOneWidget);
    expect(find.text('How does Anna get paid?'), findsOneWidget);
    expect(find.text('Mark as paid'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    // The box is the form now: no other sheet.
    expect(find.byType(ChoiceChip), findsNWidgets(4));
    await tester.tap(find.widgetWithText(ChoiceChip, 'IBAN'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'GB82 WEST 1234 5698 7654 33',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This doesn’t look right'), findsOneWidget);
    expect(r.saved, isEmpty);

    await tester.enterText(
      find.byType(TextField).last,
      'gb82 west 1234 5698 7654 32',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(r.saved.single.$1, 'anna');
    expect(r.saved.single.$2, [iban]);
    // Saved: shown in the box, which offers another one.
    expect(find.text('GB82 WEST 1234 5698 7654 32'), findsOneWidget);
    expect(find.text('Add another way'), findsOneWidget);
    expect(find.text('Mark as paid'), findsOneWidget);
  });

  testWidgets('with ways: in the box and in the reminder', (tester) async {
    final r = await pump(
      tester,
      trip(
        payouts: {
          'anna': [paypal, iban],
        },
      ),
    );
    expect(find.text('Open'), findsOneWidget);
    expect(find.byTooltip('Copy IBAN'), findsOneWidget);
    expect(find.text('GB82 WEST 1234 5698 7654 32'), findsOneWidget);

    await tester.tap(find.text('Remind Marco'));
    await tester.pump();
    expect(
      r.shared.single,
      'Hi Marco! For “Norway” you owe 42.00 € to Anna.\n'
      '\n'
      'PayPal: paypal.me/AnnaRossi/42.00EUR\n'
      'IBAN: GB82 WEST 1234 5698 7654 32 (Anna)',
    );
  });

  testWidgets('a long press edits a way, or removes it', (tester) async {
    final r = await pump(
      tester,
      trip(
        payouts: {
          'anna': [paypal, iban],
        },
      ),
    );
    await tester.longPress(find.text('GB82 WEST 1234 5698 7654 32'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(find.byTooltip('Remove IBAN'));
    await tester.pumpAndSettle();
    expect(r.saved.single.$1, 'anna');
    expect(r.saved.single.$2, [paypal]);
    expect(find.text('GB82 WEST 1234 5698 7654 32'), findsNothing);
  });

  testWidgets('Open: PayPal with the amount; the IBAN copied', (tester) async {
    phone(tester);
    final opened = <Uri>[];
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await tester.pumpWidget(
      app(
        RecordPaymentSheet(
          group: trip(),
          from: 'marco',
          to: 'anna',
          amount: 42,
          payouts: [paypal, iban],
          openLink: (link) async {
            opened.add(link);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(opened, [Uri.parse('https://paypal.me/AnnaRossi/42.00EUR')]);

    await tester.tap(find.byTooltip('Copy IBAN'));
    await tester.pump();
    expect(copied, 'GB82WEST12345698765432');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Record a payment opened empty: no box', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(RecordPaymentSheet(group: trip())));
    await tester.pumpAndSettle();
    expect(find.textContaining('How to pay'), findsNothing);
  });
}
