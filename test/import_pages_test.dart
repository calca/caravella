import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/group/import/csv_columns_page.dart';
import 'package:io_caravella_egm/manager/group/import/csv_intro_page.dart';
import 'package:io_caravella_egm/manager/group/import/import_flow.dart';
import 'package:io_caravella_egm/manager/group/import/import_preview_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

/// #818: the CSV columns page and the import preview.
void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1080, 3200);
    view.devicePixelRatio = 2.5;
  });
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  Widget app(Widget home) => ToastProvider.create(
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: home,
    ),
  );

  test('a group name from the file name', () {
    expect(
      groupNameFromFile('splitwise_lisbon_2026-11-30_export.csv'),
      'Lisbon',
    );
    expect(groupNameFromFile('spese-casa-2026.csv'), 'Spese casa 2026');
    expect(groupNameFromFile('trip.csv'), 'Trip');
    // Caravella's own export.
    expect(groupNameFromFile('20261206_lisbon_export.csv'), 'Lisbon');
  });

  test('the warnings say "1 row", not "1 rows"', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.import_warn_skipped(1), startsWith('1 row without'));
    expect(en.import_warn_skipped(2), startsWith('2 rows without'));
    expect(en.import_warn_currency(1), startsWith('1 expense in another'));
    final it = lookupAppLocalizations(const Locale('it'));
    expect(it.import_warn_several(1), startsWith('1 spesa pagata'));
    expect(it.import_warn_parts(3), startsWith('3 spese con'));
  });

  testWidgets('the columns found, and the first rows as they come in', (
    tester,
  ) async {
    final table = CsvTable.parse(
      'Data;Descrizione;Importo;Tipo\n'
      '03/11/2026;Spesa;64,20;Casa\n'
      '14/11/2026;Luce;88,00;Bollette\n',
    );
    await tester.pumpWidget(
      app(CsvColumnsPage(table: table, fileName: 'casa.csv')),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 rows · separator «;»'), findsOneWidget);
    expect(find.text('«Data»'), findsOneWidget);
    expect(find.text('«Importo»'), findsOneWidget);
    // No "paid by" column: who paid everything, needed for Next.
    expect(find.text('Who paid everything'), findsOneWidget);
    final next = find.widgetWithText(FilledButton, 'Next');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Anna');
    await tester.pump();
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
    expect(find.textContaining('Spesa · 64.20 · Anna · Casa'), findsOneWidget);

    // Without the amount column, nothing can come in.
    await tester.tap(find.text('Amount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('— none').last);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    expect(
      find.text('Choose at least date, description and amount'),
      findsOneWidget,
    );
  });

  testWidgets('the preview says what comes in, and creates the group', (
    tester,
  ) async {
    final repo = useTestDatabase();
    addTearDown(repo.close);
    final draft = SplitwiseImport.read(
      CsvTable.parse(
        'Date,Description,Category,Cost,Currency,Anna,Luca\n'
        '2026-11-12,Hotel,Stay,90,EUR,45,-45\n'
        '2026-11-13,Pizza,Food,12,EUR,12,-12\n'
        '2026-11-14,Shop,Food,100,EUR,70,-70\n'
        '2026-11-15,Souvenir,Shopping,10,USD,5,-5\n'
        '2026-11-20,Luca paid Anna,Payment,20,EUR,-20,20\n',
      ),
    );
    String? created;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                created = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => ImportPreviewPage(
                      draft: draft,
                      fileName: 'splitwise_lisbon_2026-11-30.csv',
                      title: 'Import from Splitwise',
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text('people'), findsOneWidget);
    expect(find.text('repayments'), findsOneWidget);
    expect(find.textContaining('EUR'), findsWidgets);
    expect(
      find.textContaining('1 expense in another currency'),
      findsOneWidget,
    );
    expect(find.textContaining('one expense per person'), findsOneWidget);

    await tester.tap(find.text('Create group'));
    // The group is saved to a real SQLite file: up to 5 s on a busy CI
    // runner (it took more than the 0.5 s once waited here).
    for (var i = 0; i < 50 && created == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
    }
    expect(created, isNotNull);
    final group = (await tester.runAsync(
      () async => (await repo.getGroupById(created!)).unwrap(),
    ))!;
    expect(group.title, 'Lisbon');
    expect(group.currency, '€');
    expect(group.currencyCode, 'EUR');
    expect(group.payments, hasLength(1));
    expect(group.expenses, hasLength(4));
  });

  testWidgets('the figures stay on one line on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3; // 360 × 800 dp
    addTearDown(tester.view.reset);
    final draft = SplitwiseImport.read(
      CsvTable.parse(
        'Date,Description,Category,Cost,Currency,Anna,Luca\n'
        '2026-11-12,Flights,Transport,1278,EUR,639,-639\n'
        '2026-11-13,Pizza,Food,100,EUR,50,-50\n'
        '2026-11-20,Luca paid Anna,Payment,20,EUR,-20,20\n',
      ),
    );
    await tester.pumpWidget(
      app(
        ImportPreviewPage(
          draft: draft,
          fileName: 'splitwise_lisbon_2026-11-28.csv',
          title: 'Import from Splitwise',
        ),
      ),
    );
    await tester.pumpAndSettle();
    // One line of 12–14 px text, not "repayment" / "s" on two.
    final style = tester.widget<Text>(find.text('repayments')).style;
    final line = (style?.fontSize ?? 14) * (style?.height ?? 1.5) + 1;
    expect(tester.getSize(find.text('repayments')).height, lessThan(line));
    expect(tester.getSize(find.textContaining('1378')).height, lessThan(40));
    expect(tester.takeException(), isNull);
  });

  test('the example file imports as it is, in every language (#908)', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final loc = lookupAppLocalizations(locale);
      final table = CsvTable.parse(csvImportExample(loc));
      final columns = CsvImport.detect(table.header);
      expect(CsvImport.complete(columns), isTrue, reason: '$locale');
      for (final f in [
        CsvField.paidBy,
        CsvField.category,
        CsvField.splitAmong,
      ]) {
        expect(columns[f], isNotNull, reason: '$locale $f');
      }
      final draft = CsvImport.read(
        table,
        columns,
        payer: '?',
        otherCategory: loc.import_other_category,
      );
      expect(draft.expenses.map((e) => e.amount), [42.5, 60, 96]);
      expect(draft.participants.map((p) => p.name).toSet(), {
        'Anna',
        'Luca',
        'Sara',
      });
      expect(draft.categories, hasLength(2), reason: '$locale');
      expect(draft.expenses[1].splitAmong(draft.participants), hasLength(2));
    }
  });

  test("Caravella's Spanish export header «Cantidad» is the amount", () {
    final columns = CsvImport.detect([
      'Descripción',
      'Cantidad',
      'Pagado por',
      'Fecha',
    ]);
    expect(columns[CsvField.amount], 1);
  });

  testWidgets('the intro page: columns, example, choose the file', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CsvIntroPage()),
                ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Import from CSV file'), findsOneWidget);
    expect(find.text('needed'), findsNWidgets(3));
    expect(find.text('optional'), findsNWidgets(4));
    expect(find.textContaining('Groceries,42.50,Anna'), findsOneWidget);
    expect(find.text('Download the example'), findsOneWidget);
    await tester.tap(find.text('Choose the file'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(tester.takeException(), isNull);
  });
}
