import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/pdf_report_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// #870, canvas Pdf870A: the PDF report's options.
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final food = ExpenseCategory(name: 'Food', id: 'food');

  ExpenseDetails expense(String name, double amount, DateTime date) =>
      ExpenseDetails(
        name: name,
        category: food,
        amount: amount,
        paidBy: anna,
        date: date,
        attachments: name == 'Hotel' ? ['/r/hotel.jpg'] : null,
      );

  final group = ExpenseGroup(
    id: 'g',
    title: 'Flat',
    currency: '€',
    participants: [anna, luca],
    categories: [food],
    timestamp: DateTime(2026, 7, 1),
    expenses: [
      expense('Hotel', 300, DateTime(2026, 8, 2)),
      expense('Dinner', 40, DateTime(2026, 8, 3)),
      expense('Rent', 800, DateTime(2026, 10, 1)),
    ],
  );

  Future<({List<PdfReportChoice> saved, List<PdfReportChoice> shared})> pump(
    WidgetTester tester,
    ExpenseGroup group,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final saved = <PdfReportChoice>[];
    final shared = <PdfReportChoice>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CaravellaThemes.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PdfReportSheet(
              group: group,
              onSave: (c) async => saved.add(c),
              onShare: (c) async => shared.add(c),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (saved: saved, shared: shared);
  }

  testWidgets('the whole group by default, no receipts', (tester) async {
    final r = await pump(tester, group);
    expect(find.text('PDF report'), findsOneWidget);
    expect(find.text('3 expenses · 1140.00 €'), findsOneWidget);
    expect(find.text('Receipts and photos'), findsOneWidget);
    expect(
      find.text('At the end, small · a heavier file (about < 1 MB)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(r.shared.single.report.period.isAll, isTrue);
    expect(r.shared.single.withAttachments, isFalse);
    expect(r.shared.single.withMap, isFalse);
    expect(r.saved, isEmpty);
    // No expense has a place: no map to offer.
    expect(find.text('Map of the expenses'), findsNothing);
  });

  testWidgets('places: the map can be added, off at first', (tester) async {
    final placed = group.copyWith(
      expenses: [
        ...group.expenses,
        ExpenseDetails(
          name: 'Ferry',
          category: food,
          amount: 20,
          paidBy: luca,
          date: DateTime(2026, 8, 4),
          location: ExpenseLocation(latitude: 60.39, longitude: 5.32),
        ),
      ],
    );
    final r = await pump(tester, placed);
    expect(find.text('Map of the expenses'), findsOneWidget);
    expect(
      find.text('1 expense with a place · the map comes from OpenStreetMap'),
      findsOneWidget,
    );
    await tester.tap(find.text('Map of the expenses'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(r.saved.single.withMap, isTrue);
  });

  testWidgets('one month: starts on the last one, steps back', (tester) async {
    final r = await pump(tester, group);
    await tester.tap(find.text('One month'));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('1 expense · 800.00 €'), findsOneWidget);
    // No receipts in October: no switch.
    expect(find.text('Receipts and photos'), findsNothing);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('August 2026'), findsOneWidget);
    expect(find.text('2 expenses · 340.00 €'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_left),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    final choice = r.saved.single;
    expect(choice.report.period, ReportPeriod.month(2026, 8));
    expect(choice.report.expenses.map((e) => e.name), ['Hotel', 'Dinner']);
    expect(choice.withAttachments, isTrue);
  });

  testWidgets('a period with nothing in it can\'t be exported', (tester) async {
    final r = await pump(tester, group.copyWith(expenses: []));
    expect(find.text('No expenses in this period'), findsOneWidget);
    expect(find.text('One month'), findsNothing);
    await tester.tap(find.text('Share'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(r.shared, isEmpty);
    expect(r.saved, isEmpty);
  });
}
