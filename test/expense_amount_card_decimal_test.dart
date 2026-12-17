import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';

/// Tests that ExpenseAmountCard correctly displays decimal places in amounts
void main() {
  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets('ExpenseAmountCard displays decimal places for amounts', (
    tester,
  ) async {
    final participant = ExpenseParticipant(name: 'John', id: 'p1');

    await tester.pumpWidget(
      app(
        ExpenseAmountCard(
          title: 'Test Expense',
          amount: 12.50,
          checked: true,
          paidBy: participant,
          category: 'Food',
          date: DateTime(2024, 1, 1),
          currency: '€',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The CurrencyDisplay should show both integer and decimal parts
    // When showDecimals is true, it splits the number into integer and decimal
    // with the decimal part in smaller font
    // Look for "12" and the decimal separator (. or ,) and "50"
    expect(find.textContaining('12', findRichText: true), findsOneWidget);
    expect(find.text('€'), findsOneWidget);

    // The amount should be visible in the widget tree
    // Note: The decimal separator may be locale-dependent (. or ,)
    // but the digits should always be present
    final amountText = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(CurrencyDisplay),
            matching: find.byType(RichText),
          )
          // English puts the symbol first: the figure is the last text.
          .last,
    );

    final textSpan = amountText.text as TextSpan;
    final fullText = textSpan.toPlainText();

    // Should contain decimal digits
    expect(
      fullText.contains('50'),
      isTrue,
      reason: 'Amount should display decimal places (50)',
    );
  });

  testWidgets('ExpenseAmountCard displays whole number with decimals', (
    tester,
  ) async {
    final participant = ExpenseParticipant(name: 'Jane', id: 'p2');

    await tester.pumpWidget(
      app(
        ExpenseAmountCard(
          title: 'Round Amount',
          amount: 25.00,
          checked: true,
          paidBy: participant,
          category: 'Transport',
          date: DateTime(2024, 1, 1),
          currency: '€',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Should show decimal places even for whole numbers (25.00)
    expect(find.textContaining('25', findRichText: true), findsOneWidget);

    final amountText = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(CurrencyDisplay),
            matching: find.byType(RichText),
          )
          // English puts the symbol first: the figure is the last text.
          .last,
    );

    final textSpan = amountText.text as TextSpan;
    final fullText = textSpan.toPlainText();

    // Should contain decimal separator and .00
    expect(
      fullText.contains('00'),
      isTrue,
      reason: 'Amount should display .00 for whole numbers',
    );
  });

  testWidgets('ExpenseAmountCard displays complex decimal amounts', (
    tester,
  ) async {
    final participant = ExpenseParticipant(name: 'Bob', id: 'p3');

    await tester.pumpWidget(
      app(
        ExpenseAmountCard(
          title: 'Complex Amount',
          amount: 123.45,
          checked: true,
          paidBy: participant,
          category: 'Other',
          date: DateTime(2024, 1, 1),
          currency: '€',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Should display both the integer and decimal parts
    expect(find.textContaining('123', findRichText: true), findsOneWidget);

    final amountText = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(CurrencyDisplay),
            matching: find.byType(RichText),
          )
          // English puts the symbol first: the figure is the last text.
          .last,
    );

    final textSpan = amountText.text as TextSpan;
    final fullText = textSpan.toPlainText();

    // Should contain the decimal part
    expect(
      fullText.contains('45'),
      isTrue,
      reason: 'Amount should display decimal places (45)',
    );
  });

  testWidgets('a long title stops short of the amount (Home recents)', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 360,
          child: ExpenseAmountCard(
            title: 'Michele ed Antonella - Cena di Natale al ristorante',
            amount: 50,
            checked: true,
            paidBy: ExpenseParticipant(name: 'Gigi', id: 'p1'),
            category: 'Famiglia',
            date: DateTime(2026, 12, 1),
            showDate: false,
            compact: true,
            fullWidth: true,
            currency: '€',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final title = tester.getRect(
      find.text('Michele ed Antonella - Cena di Natale al ristorante'),
    );
    final amount = tester.getRect(find.byType(CurrencyDisplay));
    expect(amount.left - title.right, greaterThanOrEqualTo(AppSpacing.sm));
  });
}
