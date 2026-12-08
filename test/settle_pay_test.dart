import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/group_balances_view.dart';
import 'package:io_caravella_egm/manager/details/widgets/settle_pay_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

/// #876, canvas Pay876C2: how the receiver gets paid, in Settle up.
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

  Future<
    ({
      List<String> shared,
      List<(String, List<Payout>)> saved,
      List<Uri> opened,
    })
  >
  pump(WidgetTester tester, ExpenseGroup group) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final shared = <String>[];
    final saved = <(String, List<Payout>)>[];
    await tester.pumpWidget(
      ToastProvider.create(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GroupBalancesView(
                group: group,
                share: (t) async => shared.add(t),
                onPaymentsChanged: (_) async {},
                onPayoutsChanged: (id, ways) async => saved.add((id, ways)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (shared: shared, saved: saved, opened: <Uri>[]);
  }

  testWidgets('no ways yet: the sheet offers to add them', (tester) async {
    final r = await pump(tester, trip());
    await tester.tap(find.text('Marco  →  Anna', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('Marco gives 42.00 € to Anna'), findsOneWidget);
    expect(find.text('How does Anna get paid?'), findsOneWidget);
    expect(find.text('Mark as paid'), findsOneWidget);

    await tester.tap(find.text('Add a way'));
    await tester.pumpAndSettle();
    // The ways sheet: a wrong IBAN is refused, a right one saved.
    await tester.tap(find.text('IBAN').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'GB82 WEST 1234 5698 7654 33',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This doesn’t look right'), findsOneWidget);
    expect(r.saved, isEmpty);

    await tester.enterText(
      find.byType(TextField),
      'gb82 west 1234 5698 7654 32',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(r.saved.single.$1, 'anna');
    expect(r.saved.single.$2, [iban]);
  });

  testWidgets('with ways: shown in the row, in the sheet, in the reminder', (
    tester,
  ) async {
    final r = await pump(
      tester,
      trip(
        payouts: {
          'anna': [paypal, iban],
        },
      ),
    );
    expect(find.text('PayPal · IBAN'), findsOneWidget);

    await tester.tap(find.byTooltip('Send reminder: Marco'));
    await tester.pump();
    expect(
      r.shared.single,
      'Hi Marco! For “Norway” you owe 42.00 € to Anna.\n'
      '\n'
      'PayPal: paypal.me/AnnaRossi/42.00EUR\n'
      'IBAN: GB82 WEST 1234 5698 7654 32 (Anna)',
    );

    await tester.tap(find.text('PayPal · IBAN'));
    await tester.pumpAndSettle();
    expect(find.text('Pay with PayPal'), findsOneWidget);
    expect(find.text('GB82 WEST 1234 5698 7654 32'), findsOneWidget);
    expect(find.text('Edit how Anna gets paid'), findsOneWidget);
  });

  testWidgets('Pay with PayPal opens the link with the amount', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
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
      ToastProvider.create(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          home: Scaffold(
            body: SettlePaySheet(
              group: trip(
                payouts: {
                  'anna': [paypal, iban],
                },
              ),
              from: marco,
              to: anna,
              amount: 42,
              money: '42.00 €',
              open: (link) async {
                opened.add(link);
                return true;
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pay with PayPal'));
    await tester.pump();
    expect(opened, [Uri.parse('https://paypal.me/AnnaRossi/42.00EUR')]);

    await tester.tap(find.byTooltip('Copy IBAN'));
    await tester.pump();
    expect(copied, 'GB82WEST12345698765432');
    await tester.pump(const Duration(seconds: 5));
  });
}
