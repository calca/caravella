import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/widgets/expense_form_actions_widget.dart';
import 'package:io_caravella_egm/manager/expense/pages/expense_form_page.dart';
import 'package:io_caravella_egm/manager/expense/widgets/note_input_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Tapping the note on the expense page showed only its first line: the
/// page scrolled just enough for the cursor, and the rest of the field (four
/// lines at least) stayed under the Save bar, which rises with the keyboard.
/// The whole note now scrolls above the bar.
void main() {
  final anna = ExpenseParticipant(id: 'p1', name: 'Anna');
  final food = ExpenseCategory(id: 'c1', name: 'Food');
  final expense = ExpenseDetails(
    id: 'e1',
    name: 'Pizza',
    amount: 12.5,
    paidBy: anna,
    category: food,
    date: DateTime(2026, 9, 1),
    note: 'Dinner',
  );
  final group = ExpenseGroup(
    id: 'g1',
    title: 'Trip',
    expenses: [expense],
    participants: [anna],
    categories: [food],
    currency: '€',
  );

  testWidgets('the whole note shows above the keyboard and the Save bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          gen.AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        home: ExpenseFormPage(
          group: group,
          initialExpense: expense,
          onExpenseSaved: (_, _) {},
          onCategoryAdded: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final note = find.byType(NoteInputWidget);
    expect(note, findsOneWidget);
    await tester.ensureVisible(note);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: note, matching: find.byType(EditableText)),
    );
    // The keyboard comes up: 300 dp.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2.625);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    final bar = tester.getRect(find.byType(ExpenseFormActionsWidget));
    final field = tester.getRect(note);
    expect(field.bottom, lessThanOrEqualTo(bar.top));
    expect(tester.takeException(), isNull);
  });

  Future<void> openPage(WidgetTester tester, {VoidCallback? onSaved}) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          gen.AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        home: ExpenseFormPage(
          group: group,
          initialExpense: expense.copyWith(note: ''),
          onExpenseSaved: (_, _) => onSaved?.call(),
          onCategoryAdded: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The keyboard rises frame by frame, as on a phone.
  Future<void> raiseKeyboard(WidgetTester tester) async {
    for (var h = 30; h <= 300; h += 30) {
      tester.view.viewInsets = FakeViewPadding(bottom: h * 2.75);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
  }

  void expectAboveBar(WidgetTester tester) => expect(
    tester.getRect(find.byType(NoteInputWidget)).bottom,
    lessThanOrEqualTo(
      tester.getRect(find.byType(ExpenseFormActionsWidget)).top,
    ),
  );

  testWidgets('a new note shows whole, also when the keyboard is slow', (
    tester,
  ) async {
    await openPage(tester);
    final pill = find.text('Note');
    await tester.ensureVisible(pill);
    await tester.pumpAndSettle();
    await tester.tap(pill);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await raiseKeyboard(tester);

    expectAboveBar(tester);
    // Five lines to start with.
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(NoteInputWidget),
        matching: find.byType(TextField),
      ),
    );
    expect(field.minLines, 5);
    expect(field.maxLines, isNull);
  });

  testWidgets('Enter starts a new line, also when the expense can be saved', (
    tester,
  ) async {
    var saved = 0;
    await openPage(tester, onSaved: () => saved++);
    await tester.ensureVisible(find.text('Note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note'));
    await tester.pumpAndSettle();
    final note = find.descendant(
      of: find.byType(NoteInputWidget),
      matching: find.byType(EditableText),
    );
    // Something changed, so Save is on.
    await tester.enterText(note, 'first');
    await tester.pumpAndSettle();

    expect(
      tester.widget<EditableText>(note).textInputAction,
      TextInputAction.newline,
    );
    await tester.testTextInput.receiveAction(TextInputAction.newline);
    await tester.pumpAndSettle();
    expect(saved, 0);
    expect(find.byType(NoteInputWidget), findsOneWidget);
  });

  testWidgets('a note that grows stays above the bar', (tester) async {
    await openPage(tester);
    await tester.ensureVisible(find.text('Note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note'));
    await tester.pump(const Duration(milliseconds: 300));
    await raiseKeyboard(tester);
    await tester.pump(const Duration(seconds: 1));

    final note = find.descendant(
      of: find.byType(NoteInputWidget),
      matching: find.byType(EditableText),
    );
    final before = tester.getSize(note).height;
    for (final lines in [4, 6, 8]) {
      await tester.enterText(note, List.filled(lines, 'line').join('\n'));
      await tester.pumpAndSettle();
    }
    expect(tester.getSize(note).height, greaterThan(before));
    expectAboveBar(tester);
  });
}
