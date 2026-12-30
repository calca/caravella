import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/components/expense_form_component.dart';
import 'package:io_caravella_egm/manager/expense/components/expense_form_config.dart';
import 'package:io_caravella_egm/manager/expense/state/expense_form_controller.dart';
import 'package:io_caravella_egm/manager/expense/widgets/detail_row.dart';
import 'package:io_caravella_egm/manager/expense/widgets/note_input_widget.dart';
import 'package:io_caravella_egm/manager/expense/widgets/paid_by_sheet.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_sheet.dart';

/// The full expense form (canvas Det29A): everything but the amount and the
/// name is a row alike, set or not.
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

  testWidgets('who paid and category are rows that open their list', (
    tester,
  ) async {
    final l10n = await pumpForm(
      tester,
      participants: [
        ExpenseParticipant(id: 'p1', name: 'Anna'),
        ExpenseParticipant(id: 'p2', name: 'Luca'),
      ],
    );
    expect(find.byType(FormPill), findsNothing);
    expect(find.text('Food'), findsOneWidget);

    await tester.tap(find.text(l10n.paid_by));
    await tester.pumpAndSettle();
    expect(find.byType(PaidBySheet), findsOneWidget);
    await tester.tap(find.text('Luca'));
    await tester.pumpAndSettle();
    expect(find.byType(PaidBySheet), findsNothing);
    expect(find.text('Luca'), findsOneWidget);
    expect(find.text('Anna'), findsNothing);
  });

  testWidgets('a new expense: the rest are rows to add, in their place', (
    tester,
  ) async {
    final l10n = await pumpForm(tester);

    expect(find.textContaining('${l10n.today}, '), findsOneWidget);
    for (final name in [l10n.location, l10n.attachment_short, l10n.note]) {
      expect(find.widgetWithText(DetailAddRow, name), findsOneWidget);
    }
    expect(find.byType(NoteInputWidget), findsNothing);
  });

  testWidgets('tapping the note row opens the note field', (tester) async {
    final l10n = await pumpForm(tester);

    await tester.ensureVisible(find.text(l10n.note));
    await tester.tap(find.text(l10n.note));
    await tester.pumpAndSettle();

    expect(find.byType(NoteInputWidget), findsOneWidget);
    expect(find.widgetWithText(DetailAddRow, l10n.note), findsNothing);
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
      'the split row opens its sheet (canvas Full28A)', (tester) async {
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
    expect(find.byType(SplitSheet), findsNothing);

    await tester.tap(find.text('For Luca'));
    await tester.pumpAndSettle();
    expect(find.byType(SplitSheet), findsOneWidget);
  });
}
