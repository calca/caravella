import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../../expense/widgets/split_row.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_report_map.dart';

/// One expense's line in the report.
typedef PdfExpenseLine = ({
  String date,
  String name,
  String category,
  String paidBy,
  String amount,

  /// The second currency's amount, "for whom" and the attachments, when
  /// there are any.
  String detail,

  /// Its number on the map, when the map is in and it has a place.
  int? pin,
});

/// One expense's attachments at the end of the report.
typedef PdfAttachmentBlock = ({
  String title,

  /// Files to show as pictures.
  List<String> images,

  /// Lines for the files only named (PDFs, missing files).
  List<String> listed,
});

/// Everything a group's PDF report says, as text already formatted in the
/// user's language: made on the UI isolate, laid out in another one by
/// [PdfReportExporter.render] (#870).
class PdfReportContent {
  final String title;
  final String subtitle;
  final String? photoPath;
  final int accent;
  final bool letter;
  final String footer;

  final List<(String, String)> tiles;

  final String peopleTitle;
  final List<String> peopleHeader;
  final List<List<String>> people;

  final String settleTitle;
  final List<(String, String)> settleUp;
  final String allEven;

  final String categoriesTitle;
  final List<(String, double, String)> categories;

  /// "Where": the map of the expenses' places, when asked for and made.
  final String whereTitle;
  final PdfMapImage? map;

  final String expensesTitle;
  final List<String> expensesHeader;
  final List<PdfExpenseLine> expenses;

  final String paymentsTitle;
  final List<(String, String, String)> payments;

  final String attachmentsTitle;
  final List<PdfAttachmentBlock> attachments;

  const PdfReportContent({
    required this.title,
    required this.subtitle,
    required this.photoPath,
    required this.accent,
    required this.letter,
    required this.footer,
    required this.tiles,
    required this.peopleTitle,
    required this.peopleHeader,
    required this.people,
    required this.settleTitle,
    required this.settleUp,
    required this.allEven,
    required this.categoriesTitle,
    required this.categories,
    this.whereTitle = '',
    this.map,
    required this.expensesTitle,
    required this.expensesHeader,
    required this.expenses,
    required this.paymentsTitle,
    required this.payments,
    required this.attachmentsTitle,
    required this.attachments,
  });
}

/// The group's PDF report (#870): A4 (Letter in the US and Canada), light,
/// printable in grayscale, the group's color only as an accent. Real text
/// in the app's font, so it can be selected and read aloud.
class PdfReportExporter {
  const PdfReportExporter._();

  /// Default accent when the group has no color.
  static const int defaultAccent = 0xFF2E7D6B;

  /// Pictures are shrunk to this many pixels on their long side.
  static const int attachmentPixels = 900;

  /// About what one shrunk picture adds to the file, for the estimate.
  static const int bytesPerPicture = 120 * 1024;

  static const _pictureExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.bmp',
  };

  static bool isPicture(String path) =>
      _pictureExtensions.contains(p.extension(path).toLowerCase());

  /// About how much heavier [report]'s file gets with its pictures.
  static int attachmentsBytes(GroupReport report) => report.expenses.fold(
    0,
    (n, e) => n + e.attachments.where(isPicture).length * bytesPerPicture,
  );

  /// The file's name: the group's title, and the period when it's not the
  /// whole group.
  static String buildFilename(GroupReport report) {
    final safe = report.group.title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final period = report.period;
    final suffix = period.isAll
        ? ''
        : period.isMonth
        ? '_${DateFormat('yyyy-MM').format(period.from!)}'
        : '_${DateFormat('yyyyMMdd').format(period.from!)}'
              '-${DateFormat('yyyyMMdd').format(period.to!)}';
    return '${safe.isEmpty ? 'caravella' : safe}$suffix.pdf';
  }

  /// Whether the report can be made in [languageCode]: the bundled font
  /// (Montserrat) has no Chinese glyphs.
  static bool supportsLocale(String languageCode) =>
      !languageCode.startsWith('zh');

  /// Whether the device's region uses US Letter paper.
  static bool usesLetter([String? countryCode]) => const {
    'US',
    'CA',
  }.contains(countryCode ?? PlatformDispatcher.instance.locale.countryCode);

  /// The report's text in [loc]'s language.
  static PdfReportContent content(
    GroupReport report,
    gen.AppLocalizations loc, {
    required bool withAttachments,
    PdfMapImage? map,
    DateTime? now,
    bool? letter,
  }) {
    final group = report.group;
    final locale = loc.localeName;
    String money(double v) =>
        CurrencyDisplay.formatLocalizedText(v, group.currency, Locale(locale));
    final day = DateFormat.yMMMd(locale);
    final short = DateFormat.MMMd(locale);

    final period = report.period;
    final String when;
    if (period.isMonth) {
      when = DateFormat.yMMMM(locale).format(period.from!);
    } else if (!period.isAll) {
      when = '${day.format(period.from!)} – ${day.format(period.to!)}';
    } else if (report.expenses.isNotEmpty) {
      final first = report.expenses.first.date;
      final last = report.expenses.last.date;
      when =
          first.year == last.year &&
              first.month == last.month &&
              first.day == last.day
          ? day.format(first)
          : '${day.format(first)} – ${day.format(last)}';
    } else {
      when = '';
    }
    final subtitle = [
      if (when.isNotEmpty) when,
      group.currency,
      loc.pdf_people(report.people.length),
    ].join(' · ');

    final people = report.group.participants;
    String cash(double v) =>
        CurrencyDisplay.formatLocalizedText(v, group.currency, Locale(locale));
    // With the map, the expenses that have a place get its number: one
    // per place, as on the map.
    final pins = map != null
        ? PdfReportMap.numbers(report)
        : const <int, int>{};
    final expenses = [
      for (final (i, e) in report.expenses.indexed)
        (
          pin: pins[i],
          date: short.format(e.date),
          name: e.name?.trim().isNotEmpty == true ? e.name!.trim() : '—',
          // Money in (#877) as in the list: "Money in", "+120,00 €".
          category: e.isIncome ? loc.kind_income : e.category.name,
          paidBy: e.payersAmong(people).map((p) => p.name).join(', '),
          amount: CurrencyDisplay.formatEntryText(
            e.amount ?? 0,
            group.currency,
            Locale(locale),
          ),
          detail: [
            if (e.original case final o?)
              CurrencyDisplay.formatEntryText(
                e.isIncome ? -o.amount.abs() : o.amount,
                o.symbol,
                Locale(locale),
              ),
            if (e.payers != null)
              '${e.isIncome ? loc.received_by : loc.paid_by} ${SplitText.payers(e, people, cash)}',
            if (e.split != null)
              loc.pdf_for_whom(SplitText.each(e, people, cash))
            else if (e.isSplitAmongSome(people))
              loc.pdf_for_whom(
                e.splitAmong(people).map((p) => p.name).join(', '),
              ),
            if (e.attachments.isNotEmpty)
              '${loc.attachments}: ${e.attachments.length}',
          ].join(' · '),
        ),
    ];

    final attachments = <PdfAttachmentBlock>[];
    if (withAttachments) {
      for (final e in report.expenses) {
        if (e.attachments.isEmpty) continue;
        final images = <String>[];
        final listed = <String>[];
        for (final path in e.attachments) {
          final name = p.basename(path);
          if (!File(path).existsSync()) {
            listed.add(loc.pdf_attachment_missing(name));
          } else if (isPicture(path)) {
            images.add(path);
          } else {
            listed.add(loc.pdf_attachment_listed(name));
          }
        }
        attachments.add((
          title: '${short.format(e.date)} · ${e.name ?? ''}'.trim(),
          images: images,
          listed: listed,
        ));
      }
    }

    final top = report.categories.isEmpty ? 0.0 : report.categories.first.total;
    final photo = group.file;
    return PdfReportContent(
      title: group.title,
      subtitle: subtitle,
      photoPath: photo != null && File(photo).existsSync() ? photo : null,
      accent: group.color ?? defaultAccent,
      letter: letter ?? usesLetter(),
      footer: loc.pdf_footer(day.format(now ?? DateTime.now())),
      tiles: [
        // Spending, and money in beside it when there is some (#877): the
        // categories below add up to the first.
        (loc.pdf_total_spent, money(report.spent)),
        if (report.moneyIn > 0)
          (
            loc.pdf_money_in,
            CurrencyDisplay.formatEntryText(
              -report.moneyIn,
              group.currency,
              Locale(locale),
            ),
          ),
        (loc.pdf_expenses, '${report.expenses.length}'),
        if (report.payments.isNotEmpty)
          (
            loc.pdf_payments,
            '${report.payments.length} · '
                '${money(report.payments.fold(0.0, (a, p) => a + p.amount))}',
          ),
      ],
      peopleTitle: loc.pdf_by_person,
      peopleHeader: [
        loc.pdf_person,
        loc.pdf_paid,
        loc.pdf_share,
        loc.pdf_balance,
      ],
      people: [
        for (final p in report.people)
          [
            p.name,
            money(p.paid),
            money(p.share),
            '${p.balance > 0 ? '+' : ''}${money(p.balance)}',
          ],
      ],
      settleTitle: loc.settle_up,
      settleUp: [
        for (final s in report.settleUp)
          (
            '${report.nameOf(s.fromId)} → ${report.nameOf(s.toId)}',
            money(s.amount),
          ),
      ],
      allEven: loc.pdf_all_even,
      categoriesTitle: loc.expenses_by_category,
      whereTitle: loc.pdf_where,
      map: map,
      categories: [
        for (final c in report.categories)
          (c.name, top == 0 ? 0.0 : c.total / top, money(c.total)),
      ],
      expensesTitle: loc.pdf_expenses,
      expensesHeader: [
        loc.date,
        loc.pdf_description,
        loc.category,
        loc.pdf_paid_by,
        loc.amount,
      ],
      expenses: expenses,
      paymentsTitle: loc.pdf_payments,
      payments: [
        for (final pay in report.payments)
          (
            short.format(pay.date),
            '${report.nameOf(pay.fromId)} → ${report.nameOf(pay.toId)}',
            money(pay.amount),
          ),
      ],
      attachmentsTitle: loc.pdf_attachments,
      attachments: attachments,
    );
  }

  /// Lays [content] out in another isolate (a big group with pictures
  /// takes a while) and returns the file's bytes.
  /// In the app's [font] (#874): Readable is Atkinson Hyperlegible; the
  /// system font can't be embedded, so System is Montserrat like Caravella.
  static Future<Uint8List> build(
    PdfReportContent content, {
    AppFont font = AppFont.caravella,
  }) async {
    final name = font == AppFont.readable
        ? 'AtkinsonHyperlegibleNext'
        : 'Montserrat';
    final regular = await _font('assets/fonts/$name-Regular.ttf');
    final bold = await _font('assets/fonts/$name-Bold.ttf');
    // Atkinson has no arrows ("Marco → Anna"): Montserrat fills in.
    final fallback = font == AppFont.readable
        ? await _font('assets/fonts/Montserrat-Regular.ttf')
        : null;
    return Isolate.run(
      () => render(content, regular, bold, fallback: fallback),
    );
  }

  static Future<Uint8List> _font(String asset) async {
    final data = await rootBundle.load(asset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// The PDF's bytes for [c], with the [regular] and [bold] TrueType
  /// fonts, and [fallback] for the characters they lack. Synchronous file
  /// reads: it runs in its own isolate.
  @visibleForTesting
  static Future<Uint8List> render(
    PdfReportContent c,
    Uint8List regular,
    Uint8List bold, {
    Uint8List? fallback,
  }) async {
    final theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(regular.buffer.asByteData()),
      bold: pw.Font.ttf(bold.buffer.asByteData()),
      fontFallback: [
        if (fallback != null) pw.Font.ttf(fallback.buffer.asByteData()),
      ],
    ).copyWith(defaultTextStyle: const pw.TextStyle(fontSize: 9.5));
    final accent = PdfColor.fromInt(c.accent);
    const ink = PdfColor.fromInt(0xFF1A1A1A);
    const muted = PdfColor.fromInt(0xFF6B6B6B);
    const rule = PdfColor.fromInt(0xFFDDDDDD);
    // [color] mixed with white, [amount] of it.
    PdfColor tint(PdfColor color, double amount) => PdfColor(
      1 - (1 - color.red) * amount,
      1 - (1 - color.green) * amount,
      1 - (1 - color.blue) * amount,
    );

    pw.Widget heading(String text) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 18, bottom: 6),
      padding: const pw.EdgeInsets.only(bottom: 4),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.5)),
      ),
      child: pw.Text(
        text.toUpperCase(),
        style: pw.TextStyle(
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: .4,
          color: ink,
        ),
      ),
    );

    pw.Widget cellText(
      String text,
      bool right,
      bool strong,
      bool header,
      String? below,
    ) => pw.Column(
      crossAxisAlignment: right
          ? pw.CrossAxisAlignment.end
          : pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          header ? text.toUpperCase() : text,
          textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
          style: header
              ? pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                  color: muted,
                  letterSpacing: .3,
                )
              : pw.TextStyle(
                  fontWeight: strong ? pw.FontWeight.bold : null,
                  color: ink,
                ),
        ),
        if (below != null && below.isNotEmpty)
          pw.Text(below, style: const pw.TextStyle(fontSize: 8, color: muted)),
      ],
    );

    // A numbered dot in the group's color: a place on the map.
    pw.Widget pinDot(int number, double size) => pw.Container(
      width: size,
      height: size,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: accent,
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: PdfColors.white, width: size / 10),
      ),
      child: pw.Text(
        '$number',
        style: pw.TextStyle(
          fontSize: size * .5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );

    pw.Widget cell(
      String text, {
      bool right = false,
      bool strong = false,
      bool header = false,
      String? below,
      int? pin,
    }) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: pin != null
          ? pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 4, top: 1),
                  child: pinDot(pin, 10),
                ),
                pw.Expanded(
                  child: cellText(text, right, strong, header, below),
                ),
              ],
            )
          : cellText(text, right, strong, header, below),
    );

    const rowLine = pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: rule, width: .5)),
    );

    final photo = c.photoPath == null ? null : _shrink(c.photoPath!, 300);

    final body = <pw.Widget>[
      // Header (canvas PdfHeadB): a rounded box in a light tint of the
      // group's color, name and period in dark ink, the group's photo large
      // on the right. Little ink, and it still reads in black and white.
      pw.Container(
        padding: pw.EdgeInsets.fromLTRB(16, 12, photo != null ? 12 : 16, 12),
        decoration: pw.BoxDecoration(
          color: tint(accent, 0.14),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    c.title,
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(c.subtitle, style: const pw.TextStyle(color: muted)),
                ],
              ),
            ),
            if (photo != null) ...[
              pw.SizedBox(width: 14),
              pw.ClipRRect(
                horizontalRadius: 8,
                verticalRadius: 8,
                child: pw.Image(
                  pw.MemoryImage(photo),
                  width: 96,
                  height: 72,
                  fit: pw.BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
      pw.SizedBox(height: 14),
      pw.Row(
        children: [
          for (final (i, (label, value)) in c.tiles.indexed) ...[
            if (i > 0) pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: rule),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      label.toUpperCase(),
                      style: const pw.TextStyle(fontSize: 7.5, color: muted),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      value,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      heading(c.peopleTitle),
      pw.Table(
        columnWidths: const {
          0: pw.FlexColumnWidth(2),
          1: pw.FlexColumnWidth(1.3),
          2: pw.FlexColumnWidth(1.3),
          3: pw.FlexColumnWidth(1.3),
        },
        children: [
          pw.TableRow(
            decoration: rowLine,
            children: [
              for (final (i, h) in c.peopleHeader.indexed)
                cell(h, header: true, right: i > 0),
            ],
          ),
          for (final row in c.people)
            pw.TableRow(
              decoration: rowLine,
              children: [
                for (final (i, v) in row.indexed)
                  cell(v, right: i > 0, strong: i == 3),
              ],
            ),
        ],
      ),
      heading(c.settleTitle),
      if (c.settleUp.isEmpty)
        pw.Text(c.allEven, style: const pw.TextStyle(color: muted))
      else
        for (final (who, amount) in c.settleUp)
          pw.Container(
            decoration: rowLine,
            padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 3),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text(
                    who,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Text(
                  amount,
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
      if (c.categories.isNotEmpty) ...[
        heading(c.categoriesTitle),
        for (final (name, share, amount) in c.categories)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 3),
            child: pw.Row(
              children: [
                pw.SizedBox(width: 120, child: pw.Text(name, maxLines: 1)),
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      if (share > 0)
                        pw.Expanded(
                          flex: (share * 1000).round().clamp(1, 1000),
                          child: pw.Container(
                            height: 7,
                            decoration: pw.BoxDecoration(
                              color: const PdfColor.fromInt(0xFF9AA9A5),
                              borderRadius: pw.BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      if (share < 1)
                        pw.Expanded(
                          flex: ((1 - share) * 1000).round().clamp(1, 1000),
                          child: pw.SizedBox(),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(
                  width: 90,
                  child: pw.Text(amount, textAlign: pw.TextAlign.right),
                ),
              ],
            ),
          ),
      ],
      // The title and the map together: when the map doesn't fit under the
      // categories, both go to the next page, not "Where" alone at the foot.
      if (c.map case final map?)
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              heading(c.whereTitle),
              _mapBlock(map, c.letter, accent, muted),
            ],
          ),
        ),
      if (c.expenses.isNotEmpty) ...[
        pw.NewPage(),
        heading(c.expensesTitle),
        pw.Table(
          columnWidths: const {
            0: pw.FixedColumnWidth(46),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(1.6),
            3: pw.FlexColumnWidth(1.4),
            4: pw.FlexColumnWidth(1.4),
          },
          children: [
            pw.TableRow(
              repeat: true,
              decoration: rowLine,
              children: [
                for (final (i, h) in c.expensesHeader.indexed)
                  cell(h, header: true, right: i == 4),
              ],
            ),
            for (final e in c.expenses)
              pw.TableRow(
                decoration: rowLine,
                children: [
                  cell(e.date),
                  cell(e.name, below: e.detail, pin: e.pin),
                  cell(e.category),
                  cell(e.paidBy),
                  cell(e.amount, right: true, strong: true),
                ],
              ),
          ],
        ),
      ],
      if (c.payments.isNotEmpty) ...[
        heading(c.paymentsTitle),
        for (final (date, who, amount) in c.payments)
          pw.Container(
            decoration: rowLine,
            padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 3),
            child: pw.Row(
              children: [
                pw.SizedBox(
                  width: 46,
                  child: pw.Text(date, style: const pw.TextStyle(color: muted)),
                ),
                pw.Expanded(child: pw.Text(who)),
                pw.Text(
                  amount,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
      if (c.attachments.isNotEmpty) ...[
        pw.NewPage(),
        heading(c.attachmentsTitle),
        for (final a in c.attachments) ..._attachmentBlock(a, muted),
      ],
    ];

    final doc = pw.Document(title: c.title, creator: 'Caravella');
    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: (c.letter ? PdfPageFormat.letter : PdfPageFormat.a4)
            .copyWith(
              marginLeft: 44,
              marginRight: 44,
              marginTop: 40,
              marginBottom: 36,
            ),
        maxPages: 500,
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: rule, width: .5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                c.footer,
                style: const pw.TextStyle(fontSize: 7.5, color: muted),
              ),
              pw.Text(
                '${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 7.5, color: muted),
              ),
            ],
          ),
        ),
        build: (_) => body,
      ),
    );
    return doc.save();
  }

  /// The map across the page, as tall as its picture: numbered dots where
  /// the places are (places on top of each other share one, "1·2"), and the
  /// tiles' credit in a corner.
  static pw.Widget _mapBlock(
    PdfMapImage map,
    bool letter,
    PdfColor accent,
    PdfColor muted,
  ) {
    // The page's width less the margins (44 each side).
    final width = (letter ? PdfPageFormat.letter : PdfPageFormat.a4).width - 88;
    final height = width * map.height / map.width;
    const dot = 13.0;
    final spots = <({double x, double y, List<int> numbers})>[];
    for (final pin in map.pins) {
      final x = pin.x * width;
      final y = pin.y * height;
      final near = spots.where(
        (s) => (s.x - x).abs() < dot && (s.y - y).abs() < dot,
      );
      if (near.firstOrNull case final spot?) {
        spot.numbers.add(pin.number);
      } else {
        spots.add((x: x, y: y, numbers: [pin.number]));
      }
    }
    return pw.SizedBox(
      width: width,
      height: height,
      child: pw.Stack(
        overflow: pw.Overflow.clip,
        children: [
          pw.ClipRRect(
            horizontalRadius: 6,
            verticalRadius: 6,
            child: pw.Image(
              pw.MemoryImage(map.bytes),
              width: width,
              height: height,
              fit: pw.BoxFit.fill,
            ),
          ),
          for (final spot in spots)
            () {
              final label = spot.numbers.join('·');
              // A dot for one number, a pill for more.
              final w = dot + (label.length - 1) * 4.2;
              return pw.Positioned(
                left: spot.x - w / 2,
                top: spot.y - dot / 2,
                child: pw.Container(
                  width: w,
                  height: dot,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: accent,
                    borderRadius: pw.BorderRadius.circular(dot / 2),
                    border: pw.Border.all(color: PdfColors.white, width: 1.3),
                  ),
                  child: pw.Text(
                    label,
                    style: pw.TextStyle(
                      fontSize: 6.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              );
            }(),
          pw.Positioned(
            right: 3,
            bottom: 2,
            child: pw.Container(
              color: const PdfColor(1, 1, 1, .75),
              padding: const pw.EdgeInsets.symmetric(horizontal: 3),
              child: pw.Text(
                PdfReportMap.credit,
                style: pw.TextStyle(fontSize: 5.5, color: muted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static List<pw.Widget> _attachmentBlock(
    PdfAttachmentBlock a,
    PdfColor muted,
  ) {
    final pictures = [
      for (final path in a.images) ?_shrink(path, attachmentPixels),
    ];
    return [
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10, bottom: 5),
        child: pw.Text(
          a.title,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
      ),
      if (pictures.isNotEmpty)
        pw.Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final bytes in pictures)
              pw.Image(
                pw.MemoryImage(bytes),
                width: 160,
                height: 160,
                fit: pw.BoxFit.contain,
              ),
          ],
        ),
      for (final line in a.listed)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(line, style: pw.TextStyle(color: muted)),
        ),
    ];
  }

  /// [path]'s picture as a JPEG at most [pixels] on its long side, turned
  /// the right way up; null when it can't be read.
  static Uint8List? _shrink(String path, int pixels) {
    try {
      final decoded = img.decodeImage(File(path).readAsBytesSync());
      if (decoded == null) return null;
      var image = img.bakeOrientation(decoded);
      if (image.width > pixels || image.height > pixels) {
        image = image.width >= image.height
            ? img.copyResize(image, width: pixels)
            : img.copyResize(image, height: pixels);
      }
      return PhotoMetadata.strip(img.encodeJpg(image, quality: 72));
    } catch (_) {
      return null;
    }
  }
}
