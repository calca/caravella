import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'csv_columns_page.dart';

/// The example file's name ("Download the example").
const csvExampleFileName = 'caravella_example.csv';

/// A small CSV in the app's language that the import reads as it is
/// (#908): three expenses, three people, two categories, who each one is
/// for. Dates as ISO, amounts with a dot, "," between columns.
String csvImportExample(gen.AppLocalizations loc) {
  final rows = [
    [
      loc.csv_date,
      loc.csv_expense_name,
      loc.csv_amount,
      loc.csv_paid_by,
      loc.csv_category,
      loc.csv_split_among,
    ],
    [
      '2026-07-01',
      loc.import_example_groceries,
      '42.50',
      'Anna',
      loc.import_example_food,
      'Anna; Luca; Sara',
    ],
    [
      '2026-07-02',
      loc.import_example_fuel,
      '60.00',
      'Luca',
      loc.import_example_travel,
      'Anna; Luca',
    ],
    [
      '2026-07-02',
      loc.import_example_dinner,
      '96.00',
      'Sara',
      loc.import_example_food,
      'Anna; Luca; Sara',
    ],
  ];
  return '${rows.map((r) => r.join(',')).join('\n')}\n';
}

/// "File CSV" in Import from (canvas board B, #908): what a file needs —
/// the columns, needed or not —, an example to see and to download, then
/// "Choose the file". Pops true when the file is to be chosen.
class CsvIntroPage extends StatelessWidget {
  const CsvIntroPage({super.key});

  static const _fields = [
    CsvField.date,
    CsvField.name,
    CsvField.amount,
    CsvField.paidBy,
    CsvField.category,
    CsvField.note,
    CsvField.splitAmong,
  ];

  static bool _needed(CsvField f) =>
      f == CsvField.date || f == CsvField.name || f == CsvField.amount;

  Future<void> _download(BuildContext context) async {
    final gloc = gen.AppLocalizations.of(context);
    String? dir;
    try {
      // Path-based save; pickDirectory() (Uri) is a separate migration.
      // ignore: deprecated_member_use
      dir = await FilePicker.getDirectoryPath(
        dialogTitle: gloc.csv_select_directory_title,
      );
    } catch (_) {
      dir = null;
    }
    if (dir == null || !context.mounted) return;
    try {
      await File(
        '$dir/$csvExampleFileName',
      ).writeAsString(csvImportExample(gloc));
      if (!context.mounted) return;
      AppToast.show(
        context,
        gloc.file_saved_in(
          csvExampleFileName,
          dir.split(Platform.pathSeparator).last,
        ),
        type: ToastType.success,
      );
    } catch (e) {
      LoggerService.warning('Example not saved: $e', name: 'import');
      if (context.mounted) {
        AppToast.show(context, gloc.csv_save_error, type: ToastType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final example = csvImportExample(gloc).trimRight();

    Widget tag(bool needed) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: needed ? s.primaryContainer : s.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        needed ? gloc.import_column_needed : gloc.import_column_optional,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: needed ? s.onPrimaryContainer : s.onSurfaceVariant,
        ),
      ),
    );

    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        title: gloc.import_csv_title,
        description: gloc.import_csv_intro,
        bottomBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(gloc.import_choose_file),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _download(context),
                icon: const Icon(Icons.download_rounded),
                label: Text(gloc.import_download_example),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
        children: [
          SettingsGroup(
            label: gloc.import_columns_title,
            children: [
              for (final f in _fields)
                SettingsTile(
                  icon: csvFieldIcon(f),
                  title: csvFieldLabel(gloc, f),
                  trailing: tag(_needed(f)),
                  chevron: false,
                ),
            ],
          ),
          SettingsGroup(
            label: gloc.import_example_title,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        example,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      gloc.import_own_export(gloc.export_share),
                      style: AppTextStyles.subtle(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
