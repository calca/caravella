import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/export/pdf_report_exporter.dart';
import 'package:material_ui/material_ui.dart';

/// #870: the PDF report's text and file.
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final food = ExpenseCategory(name: 'Food', id: 'food');
  final stay = ExpenseCategory(name: 'Stay', id: 'stay');
  late Directory dir;
  late String photo;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('it');
    dir = Directory.systemTemp.createTempSync('pdf_report');
    photo = '${dir.path}/receipt.jpg';
    File(
      photo,
    ).writeAsBytesSync(img.encodeJpg(img.Image(width: 1600, height: 1200)));
    File('${dir.path}/invoice.pdf').writeAsStringSync('%PDF-1.4');
  });

  tearDownAll(() => dir.deleteSync(recursive: true));

  ExpenseGroup group() => ExpenseGroup(
    id: 'g',
    title: 'Norway Road Trip',
    currency: '€',
    participants: [anna, luca, marco],
    categories: [food, stay],
    timestamp: DateTime(2026, 7, 1),
    expenses: [
      ExpenseDetails(
        name: 'Hotel Bergen',
        category: stay,
        amount: 300,
        paidBy: anna,
        date: DateTime(2026, 8, 2),
        attachments: [photo, '${dir.path}/invoice.pdf', '/gone/ticket.jpg'],
      ),
      ExpenseDetails(
        name: 'Dinner',
        category: food,
        amount: 94.5,
        paidBy: marco,
        date: DateTime(2026, 8, 3),
        original: const OriginalAmount(
          amount: 1080,
          code: 'NOK',
          symbol: 'kr',
          rate: 11.43,
        ),
      ),
      ExpenseDetails(
        name: 'Kayak',
        category: food,
        amount: 60,
        paidBy: luca,
        date: DateTime(2026, 9, 5),
        sharedWith: ['anna', 'luca'],
      ),
    ],
    payments: [
      SettlePayment(
        fromId: 'marco',
        toId: 'anna',
        amount: 50,
        date: DateTime(2026, 8, 20),
      ),
    ],
  );

  final en = lookupAppLocalizations(const Locale('en'));

  test('the text: header, people, settle up, expenses, payments', () {
    final c = PdfReportExporter.content(
      GroupReport.build(group(), const ReportPeriod.all()),
      en,
      withAttachments: false,
      now: DateTime(2026, 12, 8),
      letter: false,
    );
    expect(c.title, 'Norway Road Trip');
    expect(c.subtitle, contains('Aug 2, 2026 – Sep 5, 2026'));
    expect(c.subtitle, endsWith('3 people'));
    expect(c.footer, 'Made with Caravella · Dec 8, 2026');
    expect(c.tiles.map((t) => t.$1), ['Total spent', 'Expenses', 'Payments']);
    expect(c.people.map((r) => r.first), ['Anna', 'Luca', 'Marco']);
    expect(c.settleUp, isNotEmpty);
    expect(c.settleUp.first.$1, contains('→'));
    expect(c.expenses.map((e) => e.name), ['Hotel Bergen', 'Dinner', 'Kayak']);
    // The receipt's own currency, "for whom", the attachments.
    expect(c.expenses[1].detail, contains('1080'));
    expect(c.expenses[2].detail, 'for Anna, Luca');
    expect(c.expenses[0].detail, 'Attachments: 3');
    expect(c.payments.single.$2, 'Marco → Anna');
    expect(c.attachments, isEmpty);
    expect(c.categories.first.$1, 'Stay');
    expect(c.categories.first.$2, 1.0);
  });

  test('money in (#877): "+", "Money in", not in the categories', () {
    final g = group();
    final withDeposit = g.copyWith(
      expenses: [
        ...g.expenses,
        ExpenseDetails(
          name: 'Deposit back',
          category: stay,
          amount: -120,
          paidBy: anna,
          date: DateTime(2026, 9, 6),
        ),
      ],
    );
    final report = GroupReport.build(withDeposit, const ReportPeriod.all());
    final c = PdfReportExporter.content(
      report,
      en,
      withAttachments: false,
      now: DateTime(2026, 12, 8),
      letter: false,
    );
    final deposit = c.expenses.last;
    expect(deposit.name, 'Deposit back');
    expect(deposit.category, 'Money in');
    expect(deposit.amount, startsWith('+'));
    expect(deposit.amount, contains('120.00'));
    // Stay is only the hotel: the deposit back isn't spending.
    expect(
      report.categories.firstWhere((cat) => cat.name == 'Stay').total,
      300,
    );
    // Spent and money in side by side; the categories add up to the first.
    expect(report.spent, 300 + 94.5 + 60);
    expect(report.moneyIn, 120);
    expect(report.total, 300 + 94.5 + 60 - 120);
    expect(c.tiles.map((t) => t.$1), [
      'Total spent',
      'Money in',
      'Expenses',
      'Payments',
    ]);
    expect(c.tiles[1].$2, startsWith('+'));
  });

  test('a month: its name as the period, and the month in the file name', () {
    final report = GroupReport.build(group(), ReportPeriod.month(2026, 8));
    final it = lookupAppLocalizations(const Locale('it'));
    final c = PdfReportExporter.content(report, it, withAttachments: false);
    expect(c.subtitle, startsWith('agosto 2026'));
    expect(c.expenses, hasLength(2));
    expect(c.peopleHeader, ['Persona', 'Ha pagato', 'Sua quota', 'Saldo']);
    expect(
      PdfReportExporter.buildFilename(report),
      'Norway Road Trip_2026-08.pdf',
    );
    expect(
      PdfReportExporter.buildFilename(
        GroupReport.build(group(), const ReportPeriod.all()),
      ),
      'Norway Road Trip.pdf',
    );
  });

  test('attachments: pictures shown, PDFs and missing files named', () {
    final report = GroupReport.build(group(), const ReportPeriod.all());
    expect(PdfReportExporter.attachmentsBytes(report), 2 * 120 * 1024);
    final c = PdfReportExporter.content(report, en, withAttachments: true);
    final block = c.attachments.single;
    expect(block.title, endsWith('Hotel Bergen'));
    expect(block.images, [photo]);
    expect(block.listed, [
      'invoice.pdf · not included',
      'ticket.jpg · not on this phone',
    ]);
  });

  test('not in Chinese yet: no CJK glyphs in the font', () {
    expect(PdfReportExporter.supportsLocale('zh'), isFalse);
    expect(PdfReportExporter.supportsLocale('it'), isTrue);
  });

  test('Letter in the US and Canada, A4 elsewhere', () {
    expect(PdfReportExporter.usesLetter('US'), isTrue);
    expect(PdfReportExporter.usesLetter('CA'), isTrue);
    expect(PdfReportExporter.usesLetter('IT'), isFalse);
  });

  test('the file: a PDF with the pages and the shrunk picture', () async {
    Uint8List font(String name) =>
        File('assets/fonts/Montserrat-$name.ttf').readAsBytesSync();
    final report = GroupReport.build(group(), const ReportPeriod.all());
    Future<Uint8List> render(bool attachments) => PdfReportExporter.render(
      PdfReportExporter.content(
        report,
        en,
        withAttachments: attachments,
        letter: false,
      ),
      font('Regular'),
      font('Bold'),
    );
    final plain = await render(false);
    final withPictures = await render(true);
    expect(String.fromCharCodes(plain.take(5)), '%PDF-');
    // Summary, expenses; then the receipts on a page of their own.
    final pages = RegExp(r'/Type\s*/Page\b');
    expect(pages.allMatches(String.fromCharCodes(plain)).length, 2);
    expect(pages.allMatches(String.fromCharCodes(withPictures)).length, 3);
    // The 1600 px picture went in at 900 px, not as it was.
    expect(withPictures.length - plain.length, lessThan(200 * 1024));
    // Readable: Atkinson, with Montserrat for the arrows it lacks.
    final readable = await PdfReportExporter.render(
      PdfReportExporter.content(report, en, withAttachments: false),
      File(
        'assets/fonts/AtkinsonHyperlegibleNext-Regular.ttf',
      ).readAsBytesSync(),
      File('assets/fonts/AtkinsonHyperlegibleNext-Bold.ttf').readAsBytesSync(),
      fallback: font('Regular'),
    );
    expect(
      String.fromCharCodes(readable),
      contains('AtkinsonHyperlegibleNext'),
    );
    final out = Platform.environment['PDF_REPORT_OUT'];
    if (out != null) {
      File(out).writeAsBytesSync(withPictures);
      File(out.replaceAll('.pdf', '-readable.pdf')).writeAsBytesSync(readable);
    }
  });
}
