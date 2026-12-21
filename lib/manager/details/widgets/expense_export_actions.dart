import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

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
        final filename = CsvExporter.buildFilename(trip);
        String? dirPath;
        try {
          // Path-based save; pickDirectory() (Uri) is a separate migration.
          // ignore: deprecated_member_use
          dirPath = await FilePicker.getDirectoryPath(
            dialogTitle: gloc.csv_select_directory_title,
          );
        } catch (_) {
          dirPath = null;
        }
        if (dirPath == null) return;
        try {
          final file = File('$dirPath/$filename');
          await file.writeAsString(csv);
          if (!rootContext.mounted) return;
          final msg = gloc.file_saved_in(
            filename,
            dirPath.split(Platform.pathSeparator).last,
          );
          AppToast.show(rootContext, msg, type: ToastType.success);
          nav.pop();
        } catch (e) {
          if (!rootContext.mounted) return;
          AppToast.show(
            rootContext,
            gloc.csv_save_error,
            type: ToastType.error,
          );
        }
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
        final filename = OfxExporter.buildFilename(trip);
        String? dirPath;
        try {
          // Path-based save; pickDirectory() (Uri) is a separate migration.
          // ignore: deprecated_member_use
          dirPath = await FilePicker.getDirectoryPath(
            dialogTitle: gloc.ofx_select_directory_title,
          );
        } catch (_) {
          dirPath = null;
        }
        if (dirPath == null) return;
        try {
          final file = File('$dirPath/$filename');
          await file.writeAsString(ofx);
          if (!rootContext.mounted) return;
          final msg = gloc.file_saved_in(
            filename,
            dirPath.split(Platform.pathSeparator).last,
          );
          AppToast.show(rootContext, msg, type: ToastType.success);
          nav.pop();
        } catch (e) {
          if (!rootContext.mounted) return;
          AppToast.show(
            rootContext,
            gloc.ofx_save_error,
            type: ToastType.error,
          );
        }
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
        final filename = MarkdownExporter.buildFilename(trip);
        String? dirPath;
        try {
          // Path-based save; pickDirectory() (Uri) is a separate migration.
          // ignore: deprecated_member_use
          dirPath = await FilePicker.getDirectoryPath(
            dialogTitle: gloc.markdown_select_directory_title,
          );
        } catch (_) {
          dirPath = null;
        }
        if (dirPath == null) return;
        try {
          final file = File('$dirPath/$filename');
          await file.writeAsString(markdown);
          if (!rootContext.mounted) return;
          final msg = gloc.file_saved_in(
            filename,
            dirPath.split(Platform.pathSeparator).last,
          );
          AppToast.show(rootContext, msg, type: ToastType.success);
          nav.pop();
        } catch (e) {
          if (!rootContext.mounted) return;
          AppToast.show(
            rootContext,
            gloc.markdown_save_error,
            type: ToastType.error,
          );
        }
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
        String? dirPath;
        try {
          // Path-based save; pickDirectory() (Uri) is a separate migration.
          // ignore: deprecated_member_use
          dirPath = await FilePicker.getDirectoryPath(
            dialogTitle: gloc.pdf_select_directory_title,
          );
        } catch (_) {
          dirPath = null;
        }
        if (dirPath == null || !context.mounted) return;
        final filename = PdfReportExporter.buildFilename(choice.report);
        try {
          final (bytes, mapMissing) = await _buildPdf(
            gloc,
            choice,
            TypographyNotifier.of(context)?.font ?? AppFont.caravella,
          );
          await File('$dirPath/$filename').writeAsBytes(bytes);
          if (!context.mounted) return;
          AppToast.show(
            context,
            gloc.file_saved_in(
              filename,
              dirPath.split(Platform.pathSeparator).last,
            ),
            type: ToastType.success,
          );
          if (mapMissing && context.mounted) {
            AppToast.show(
              context,
              gloc.pdf_map_unavailable,
              duration: AppToast.errorDuration,
            );
          }
          nav.pop();
        } catch (e, st) {
          LoggerService.error(
            'PDF report not saved',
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
