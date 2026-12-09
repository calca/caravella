import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/export/csv_exporter.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/expense/widgets/split_row.dart';
import 'package:material_ui/material_ui.dart';

/// #733: the expense form's "For whom" pills,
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

  Future<List<List<String>?>> picker(
    WidgetTester tester, {
    List<String>? sharedWith,
  }) async {
    final changes = <List<String>?>[];
    await tester.pumpWidget(
      wrap(
        SplitPicker(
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

  testWidgets('the row says who it is for', (tester) async {
    await tester.pumpWidget(wrap(const SizedBox()));
    final loc = AppLocalizations.of(tester.element(find.byType(SizedBox)));
    expect(SplitText.row(loc, people, people), 'Split among everyone');
    expect(SplitText.row(loc, [luca], people), 'For Luca');
    expect(
      SplitText.row(loc, [luca, marco, sara], people),
      'For Luca, Marco and Sara',
    );
  });

  testWidgets('for everyone: a tap makes it for that person', (tester) async {
    final changes = await picker(tester);
    expect(find.text('FOR WHOM'), findsOneWidget);
    expect(find.textContaining(RegExp(r'3\.00.* per person')), findsOneWidget);
    await tester.tap(find.text('Luca'));
    expect(changes, [
      ['luca'],
    ]);
  });

  testWidgets('for some: taps add and remove people', (tester) async {
    var changes = await picker(tester, sharedWith: ['luca']);
    expect(find.textContaining(RegExp(r'12\.00.* for Luca')), findsOneWidget);
    await tester.tap(find.text('Marco'));
    expect(changes, [
      ['luca', 'marco'],
    ]);

    // Removing the last one, or tapping Everyone: back to everyone.
    changes = await picker(tester, sharedWith: ['luca']);
    await tester.tap(find.text('Luca'));
    await tester.tap(find.text('Everyone'));
    expect(changes, [null, null]);

    // Everyone ticked one by one: nothing stored.
    changes = await picker(tester, sharedWith: ['anna', 'luca', 'marco']);
    await tester.tap(find.text('Sara'));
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
    // Everyone paid something and it is all for everyone: no column.
    expect(
      CsvExporter.generate(
        g([for (final p in people) pizza().copyWith(id: p.id, paidBy: p)]),
        loc,
      ),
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
    // By name, so importing the file again keeps who never paid.
    expect(csv[2], endsWith(',Anna; Luca; Marco; Sara'));
    final table = CsvTable.parse(csv.join('\n'));
    final draft = CsvImport.read(
      table,
      CsvImport.detect(table.header),
      payer: 'Anna',
    );
    expect(draft.participants.map((p) => p.name), [
      'Anna',
      'Luca',
      'Marco',
      'Sara',
    ]);
    expect(draft.expenses[1].sharedWith, isNull);

    // A name with a comma stays one person, alone or with others.
    final rossi = ExpenseParticipant(name: 'Rossi, Mario', id: 'rossi');
    final g2 = ExpenseGroup(
      title: 'Trip',
      currency: '€',
      participants: [anna, rossi, luca],
      categories: [food],
      expenses: [
        pizza(sharedWith: ['rossi']),
        pizza(sharedWith: ['rossi', 'luca']).copyWith(id: 'b'),
      ],
    );
    final t2 = CsvTable.parse(CsvExporter.generate(g2, loc));
    final d2 = CsvImport.read(t2, CsvImport.detect(t2.header), payer: 'Anna');
    expect(d2.participants.map((p) => p.name), [
      'Anna',
      'Rossi, Mario',
      'Luca',
    ]);
    expect(d2.expenses.map((e) => e.sharedWith?.length), [1, 2]);
  });
}
