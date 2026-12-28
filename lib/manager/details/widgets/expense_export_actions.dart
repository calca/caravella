import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../../../services/export_file_saver.dart';
import 'export_options_sheet.dart';
import '../export/ofx_exporter.dart';
import '../export/csv_exporter.dart';
import '../export/markdown_exporter.dart';
import '../export/pdf_report_exporter.dart';
import '../export/pdf_report_map.dart';
import 'pdf_report_sheet.dart';

/// Opens the export-options bottom sheet for [trip] (CSV/OFX/Markdown,
/// each with a "download to a chosen directory" and a "share" action),
/// wiring each option to the matching exporter, file IO, and a result toast.
void showExpenseExportOptionsSheet(BuildContext context, ExpenseGroup? trip) {
  showAppBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) => ExportOptionsSheet(
      // No expenses: the formats say so and their buttons are off.
      empty: trip == null || trip.expenses.isEmpty,
      onPdf: () {
        Navigator.of(sheetCtx).pop();
        if (trip != null) showPdfReportSheet(context, trip);
      },
      onDownloadCsv: () async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        final rootContext = context; // capture for toasts
        final csv = CsvExporter.generate(trip, gloc);
        if (csv.isEmpty) return;
        final saved = await saveExportFile(
          rootContext,
          filename: CsvExporter.buildFilename(trip),
          bytes: utf8.encode(csv),
          mimeType: 'text/csv',
          errorText: gloc.csv_save_error,
        );
        if (saved && rootContext.mounted) nav.pop();
      },
      onShareCsv: () async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        final rootContext = context;
        final csv = CsvExporter.generate(trip, gloc);
        if (csv.isEmpty) return;
        final tempDir = await getTemporaryDirectory();
        final file = await File(
          '${tempDir.path}/${CsvExporter.buildFilename(trip)}',
        ).create();
        await file.writeAsString(csv);
        if (!rootContext.mounted) return; // ensure still alive before share
        await SharePlus.instance.share(
          ShareParams(text: '${trip!.title} - CSV', files: [XFile(file.path)]),
        );
        if (!rootContext.mounted) return;
        nav.pop();
      },
      onDownloadOfx: () async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        final rootContext = context; // capture for toasts
        final ofx = OfxExporter.generate(trip);
        if (ofx.isEmpty) return;
        final saved = await saveExportFile(
          rootContext,
          filename: OfxExporter.buildFilename(trip),
          bytes: utf8.encode(ofx),
          mimeType: 'application/x-ofx',
          errorText: gloc.ofx_save_error,
        );
        if (saved && rootContext.mounted) nav.pop();
      },
      onShareOfx: () async {
        final nav = Navigator.of(sheetCtx);
        final rootContext = context;
        final ofx = OfxExporter.generate(trip);
        if (ofx.isEmpty) return;
        final tempDir = await getTemporaryDirectory();
        final file = await File(
          '${tempDir.path}/${OfxExporter.buildFilename(trip)}',
        ).create();
        await file.writeAsString(ofx);
        if (!rootContext.mounted) return; // ensure still alive before share
        await SharePlus.instance.share(
          ShareParams(text: '${trip!.title} - OFX', files: [XFile(file.path)]),
        );
        if (!rootContext.mounted) return;
        nav.pop();
      },
      onDownloadMarkdown: () async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        final rootContext = context;
        final markdown = MarkdownExporter.generate(trip, gloc);
        if (markdown.isEmpty) return;
        final saved = await saveExportFile(
          rootContext,
          filename: MarkdownExporter.buildFilename(trip),
          bytes: utf8.encode(markdown),
          mimeType: 'text/markdown',
          errorText: gloc.markdown_save_error,
        );
        if (saved && rootContext.mounted) nav.pop();
      },
      onShareMarkdown: () async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        final rootContext = context;
        final markdown = MarkdownExporter.generate(trip, gloc);
        if (markdown.isEmpty) return;
        final tempDir = await getTemporaryDirectory();
        final file = await File(
          '${tempDir.path}/${MarkdownExporter.buildFilename(trip)}',
        ).create();
        await file.writeAsString(markdown);
        if (!rootContext.mounted) return;
        await SharePlus.instance.share(
          ShareParams(
            text: '${trip!.title} - Markdown',
            files: [XFile(file.path)],
          ),
        );
        if (!rootContext.mounted) return;
        nav.pop();
      },
    ),
  );
}

/// The PDF report's options (#870), then the file saved to a chosen folder
/// or shared.
void showPdfReportSheet(BuildContext context, ExpenseGroup group) {
  showAppBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) => PdfReportSheet(
      group: group,
      onSave: (choice) async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        try {
          final (bytes, mapMissing) = await _buildPdf(
            gloc,
            choice,
            TypographyNotifier.of(context)?.font ?? AppFont.caravella,
          );
          if (!context.mounted) return;
          final saved = await saveExportFile(
            context,
            filename: PdfReportExporter.buildFilename(choice.report),
            bytes: bytes,
            mimeType: 'application/pdf',
            errorText: gloc.pdf_error,
          );
          if (!saved || !context.mounted) return;
          if (mapMissing) {
            AppToast.show(
              context,
              gloc.pdf_map_unavailable,
              duration: AppToast.errorDuration,
            );
          }
          nav.pop();
        } catch (e, st) {
          LoggerService.error(
            'PDF report not made',
            name: 'manager.export',
            error: e,
            stackTrace: st,
          );
          if (context.mounted) {
            AppToast.show(context, gloc.pdf_error, type: ToastType.error);
          }
        }
      },
      onShare: (choice) async {
        final gloc = gen.AppLocalizations.of(context);
        final nav = Navigator.of(sheetCtx);
        try {
          final (bytes, mapMissing) = await _buildPdf(
            gloc,
            choice,
            TypographyNotifier.of(context)?.font ?? AppFont.caravella,
          );
          final tempDir = await getTemporaryDirectory();
          final file = File(
            '${tempDir.path}/${PdfReportExporter.buildFilename(choice.report)}',
          );
          await file.writeAsBytes(bytes);
          if (!context.mounted) return;
          await SharePlus.instance.share(
            ShareParams(
              text: '${group.title} - PDF',
              files: [XFile(file.path, mimeType: 'application/pdf')],
            ),
          );
          if (context.mounted) nav.pop();
          // Once the share sheet has gone, or it would cover the notice.
          if (mapMissing && context.mounted) {
            AppToast.show(
              context,
              gloc.pdf_map_unavailable,
              duration: AppToast.errorDuration,
            );
          }
        } catch (e, st) {
          LoggerService.error(
            'PDF report not shared',
            name: 'manager.export',
            error: e,
            stackTrace: st,
          );
          if (context.mounted) {
            AppToast.show(context, gloc.pdf_error, type: ToastType.error);
          }
        }
      },
    ),
  );
}

/// The report's bytes, and whether the map was asked for but couldn't be
/// had (no connection): the report then goes without it.
Future<(Uint8List, bool)> _buildPdf(
  gen.AppLocalizations gloc,
  PdfReportChoice choice,
  AppFont font,
) async {
  final watch = Stopwatch()..start();
  final map = choice.withMap
      ? await PdfReportMap.fetch(PdfReportMap.places(choice.report))
      : null;
  final bytes = await PdfReportExporter.build(
    PdfReportExporter.content(
      choice.report,
      gloc,
      withAttachments: choice.withAttachments,
      map: map,
    ),
    font: font,
  );
  LoggerService.info(
    'PDF report: ${choice.report.expenses.length} expenses, '
    '${bytes.length ~/ 1024} KB in ${watch.elapsedMilliseconds} ms',
    name: 'manager.export',
  );
  return (bytes, choice.withMap && map == null);
}
