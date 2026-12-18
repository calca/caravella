import 'dart:convert';
import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'csv_columns_page.dart';
import 'csv_intro_page.dart';
import 'import_preview_page.dart';

/// Where a group can be imported from (#818). Each new one is a row of the
/// "Import from" sheet.
enum ImportSource { splitwise, csv }

/// "Import from…" in the Groups "+" (canvas board B, #818): the sheet of
/// sources, the file, then — for a CSV — which column holds what, and the
/// preview that creates the group. Returns the new group's id, or null.
Future<String?> openImport(BuildContext context) async {
  final gloc = gen.AppLocalizations.of(context);
  final source = await showAppBottomSheet<ImportSource>(
    context: context,
    builder: (sheet) => CaravellaBottomSheetScaffold(
      title: gloc.import_sources_title,
      child: SettingsGroup(
        topSpacing: 0,
        children: [
          SettingsTile(
            icon: Icons.call_split_rounded,
            title: 'Splitwise',
            subtitle: gloc.import_splitwise_subtitle,
            onTap: () => Navigator.of(sheet).pop(ImportSource.splitwise),
          ),
          SettingsTile(
            icon: Icons.table_chart_outlined,
            title: gloc.import_csv,
            subtitle: gloc.import_csv_subtitle,
            onTap: () => Navigator.of(sheet).pop(ImportSource.csv),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  // A CSV starts from what the file needs and an example (#908).
  if (source == ImportSource.csv) {
    final go = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CsvIntroPage()));
    if (go != true || !context.mounted) return null;
  }

  final picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['csv', 'txt'],
  );
  final path = picked?.path;
  if (path == null || !context.mounted) return null;
  final CsvTable table;
  try {
    table = CsvTable.parse(readText(await File(path).readAsBytes()));
  } catch (e) {
    LoggerService.warning('Import file not read: $e', name: 'import');
    if (context.mounted) {
      AppToast.show(context, gloc.import_unreadable, type: ToastType.error);
    }
    return null;
  }
  if (!context.mounted) return null;
  if (table.header.isEmpty || table.rows.isEmpty) {
    AppToast.show(context, gloc.import_unreadable, type: ToastType.error);
    return null;
  }
  final name = picked!.name;

  switch (source) {
    case ImportSource.splitwise:
      if (!SplitwiseImport.recognizes(table)) {
        AppToast.show(
          context,
          gloc.import_not_splitwise,
          type: ToastType.error,
        );
        return null;
      }
      final draft = SplitwiseImport.read(
        table,
        otherCategory: gloc.import_other_category,
      );
      return Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ImportPreviewPage(
            draft: draft,
            fileName: name,
            title: gloc.import_splitwise_title,
          ),
        ),
      );
    case ImportSource.csv:
      return Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => CsvColumnsPage(table: table, fileName: name),
        ),
      );
  }
}

/// A file's text: UTF-8, else Latin-1 (older spreadsheet exports).
String readText(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

/// A group name from a file name: "splitwise_lisbon_2026-11-30.csv" →
/// "Lisbon", and Caravella's own "20261206_lisbon_export.csv" → "Lisbon".
String groupNameFromFile(String fileName) {
  var name = fileName.replaceFirst(RegExp(r'\.[^.]+$'), '');
  name = name
      .replaceFirst(RegExp(r'^\d{4}[-_]?\d{2}[-_]?\d{2}[_-]'), '')
      .replaceAll(RegExp(r'[_-]?\d{4}[-_]?\d{2}[-_]?\d{2}.*$'), '')
      .replaceAll(RegExp(r'^splitwise', caseSensitive: false), '')
      .replaceAll(RegExp(r'[_-]?export$', caseSensitive: false), '')
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .trim();
  if (name.isEmpty) return fileName;
  return name[0].toUpperCase() + name.substring(1);
}
