import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/components/expense_form_component.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_config.dart';
import 'package:io_caravella_egm/manager/expense/state/expense_form_controller.dart';
import 'package:io_caravella_egm/manager/expense/widgets/note_input_widget.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_row.dart';

/// Expense form, option C: who paid and category as pills under their
/// labels, then date / place / attachments / note as "Details" pills.
void main() {
  Future<gen.AppLocalizations> pumpForm(
    WidgetTester tester, {
    ExpenseDetails? initialExpense,
    List<ExpenseParticipant>? participants,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          gen.AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExpenseFormComponent(
              config: ExpenseFormConfig(
                initialExpense: initialExpense,
                participants:
                    participants ??
                    [ExpenseParticipant(id: 'p1', name: 'Anna')],
                categories: [ExpenseCategory(id: 'c1', name: 'Food')],
                onExpenseAdded: (_) {},
                onCategoryAdded: (_) {},
                groupId: 'g1',
                autoLocationEnabled: false,
                fullEdit: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return gen.AppLocalizations.of(
      tester.element(find.byType(ExpenseFormComponent)),
    );
  }

  FormPill pill(WidgetTester tester, String label) =>
      tester.widget<FormPill>(find.widgetWithText(FormPill, label));

  testWidgets('who paid and category are pills under their labels', (
    tester,
  ) async {
    final l10n = await pumpForm(tester);

    expect(find.text(l10n.paid_by.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.category.toUpperCase()), findsOneWidget);
    expect(pill(tester, 'Anna').style, FormPillStyle.selected);
    expect(pill(tester, 'Food').style, FormPillStyle.selected);
  });

  testWidgets('a new expense: the date row, the rest as pills to add', (
    tester,
  ) async {
    final l10n = await pumpForm(tester);

    expect(
      find.text(l10n.expense_details_section.toUpperCase()),
      findsOneWidget,
    );
    // The date is always set: a row of the card ("Today, Saturday 17
    // October"), not a pill (canvas D2-bis).
    expect(find.textContaining('${l10n.today}, '), findsOneWidget);
    expect(find.widgetWithText(FormPill, l10n.today), findsNothing);
    expect(pill(tester, l10n.location).style, FormPillStyle.add);
    expect(pill(tester, l10n.attachment_short).style, FormPillStyle.add);
    expect(pill(tester, l10n.note).style, FormPillStyle.add);
    expect(find.byType(NoteInputWidget), findsNothing);
  });

  testWidgets('tapping the note pill opens the note field', (tester) async {
    final l10n = await pumpForm(tester);

    await tester.tap(find.widgetWithText(FormPill, l10n.note));
    await tester.pumpAndSettle();

    expect(find.byType(NoteInputWidget), findsOneWidget);
    expect(find.widgetWithText(FormPill, l10n.note), findsNothing);
  });

  testWidgets('an existing note shows the field right away', (tester) async {
    await pumpForm(
      tester,
      initialExpense: ExpenseDetails(
        id: 'e1',
        name: 'Dinner',
        amount: 54.5,
        paidBy: ExpenseParticipant(id: 'p1', name: 'Anna'),
        category: ExpenseCategory(id: 'c1', name: 'Food'),
        date: DateTime(2026, 10, 17),
        note: 'Fish soup',
      ),
    );

    expect(find.byType(NoteInputWidget), findsOneWidget);
    expect(find.text('Fish soup'), findsOneWidget);
    expect(find.text('54.50'), findsOneWidget);
  });

  test('amounts show two decimals unless whole', () {
    expect(ExpenseFormController.formatAmountForInput(54.5), '54.50');
    expect(ExpenseFormController.formatAmountForInput(12), '12');
    expect(ExpenseFormController.formatAmountForInput(3.14159), '3.14');
  });

  testWidgets('a filled expense: one card, a row per detail, no titles; '
      'the split row opens in place (canvas D2-bis)', (tester) async {
    final anna = ExpenseParticipant(id: 'p1', name: 'Anna');
    final luca = ExpenseParticipant(id: 'p2', name: 'Luca');
    final l10n = await pumpForm(
      tester,
      participants: [anna, luca],
      initialExpense: ExpenseDetails(
        id: 'e1',
        name: 'Pizza',
        amount: 12,
        paidBy: anna,
        category: ExpenseCategory(id: 'c1', name: 'Food'),
        date: DateTime(2026, 12, 9),
        note: 'Margherita',
        sharedWith: ['p2'],
      ),
    );
    // Only the card's own title: no "NOTE" or "FOR WHOM" headings.
    expect(find.text(l10n.note.toUpperCase()), findsNothing);
    expect(find.text(l10n.split_title.toUpperCase()), findsNothing);
    expect(find.text('For Luca'), findsOneWidget);
    expect(find.text('Margherita'), findsOneWidget);
    expect(find.byType(SplitPicker), findsNothing);

    await tester.tap(find.text('For Luca'));
    await tester.pumpAndSettle();
    expect(find.byType(SplitPicker), findsOneWidget);
  });
}
