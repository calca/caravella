import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/export/csv_exporter.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_row.dart';
import 'package:material_ui/material_ui.dart';

/// #733: the expense form's "Split among everyone ›" row and its sheet,
/// and who an expense is for in the list and the CSV.
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sara = ExpenseParticipant(name: 'Sara', id: 'sara');
  final food = ExpenseCategory(name: 'Food', id: 'food');
  final people = [anna, luca, marco, sara];

  Widget wrap(Widget child) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  Future<List<List<String>?>> row(
    WidgetTester tester, {
    List<String>? sharedWith,
  }) async {
    final changes = <List<String>?>[];
    await tester.pumpWidget(
      wrap(
        SplitRow(
          participants: people,
          sharedWith: sharedWith,
          amount: 12,
          currency: '€',
          onChanged: changes.add,
        ),
      ),
    );
    return changes;
  }

  testWidgets('says who it is for', (tester) async {
    await row(tester);
    expect(find.text('Split among everyone'), findsOneWidget);
    await row(tester, sharedWith: ['luca']);
    expect(find.text('For Luca'), findsOneWidget);
    await row(tester, sharedWith: ['luca', 'marco', 'sara']);
    expect(find.text('For Luca, Marco and Sara'), findsOneWidget);
  });

  testWidgets('the sheet: only Luca, with his share', (tester) async {
    final changes = await row(tester);
    await tester.tap(find.text('Split among everyone'));
    await tester.pumpAndSettle();
    expect(find.text('For whom'), findsOneWidget);

    // Untick everyone, then tick Luca.
    await tester.tap(find.text('Everyone'));
    await tester.pump();
    final done = find.widgetWithText(FilledButton, 'Done');
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.tap(find.text('Luca'));
    await tester.pump();
    expect(find.textContaining('12.00'), findsOneWidget);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(changes, [
      ['luca'],
    ]);
  });

  testWidgets('everyone ticked: nothing stored', (tester) async {
    final changes = await row(tester, sharedWith: ['luca']);
    await tester.tap(find.text('For Luca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Everyone'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Done'));
    await tester.pumpAndSettle();
    expect(changes, [null]);
  });

  ExpenseDetails pizza({List<String>? sharedWith}) => ExpenseDetails(
    id: 'pizza',
    name: 'Pizza',
    category: food,
    amount: 12,
    paidBy: anna,
    date: DateTime(2026, 12, 6),
    sharedWith: sharedWith,
  );

  testWidgets('the list says who it is for', (tester) async {
    await tester.pumpWidget(
      wrap(
        ExpenseDayRow(
          expense: pizza(sharedWith: ['luca']),
          currency: '€',
          participants: people,
        ),
      ),
    );
    expect(find.text('Anna · Food · for Luca'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        ExpenseDayRow(expense: pizza(), currency: '€', participants: people),
      ),
    );
    expect(find.text('Anna · Food'), findsOneWidget);
  });

  testWidgets('the CSV gets a column only when needed', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox()));
    final loc = AppLocalizations.of(tester.element(find.byType(SizedBox)));
    ExpenseGroup g(List<ExpenseDetails> expenses) => ExpenseGroup(
      title: 'Trip',
      currency: '€',
      participants: people,
      categories: [food],
      expenses: expenses,
    );
    expect(
      CsvExporter.generate(g([pizza()]), loc),
      isNot(contains('Split among')),
    );
    final csv = CsvExporter.generate(
      g([
        pizza(sharedWith: ['luca', 'marco']),
        pizza().copyWith(id: 'b'),
      ]),
      loc,
    ).split('\n');
    expect(csv.first, endsWith(',Split among'));
    expect(csv[1], endsWith(',Luca; Marco'));
    expect(csv[2], endsWith(',Everyone'));
  });
}
