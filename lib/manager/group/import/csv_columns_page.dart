import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'import_preview_page.dart';

/// A generic CSV's columns (canvas board "File CSV", #818): which column
/// holds each field, found from the header and changeable one by one; the
/// first rows as they'll come in; without a "paid by" column, who paid
/// everything. Next opens the preview.
class CsvColumnsPage extends StatefulWidget {
  final CsvTable table;
  final String fileName;

  const CsvColumnsPage({
    super.key,
    required this.table,
    required this.fileName,
  });

  @override
  State<CsvColumnsPage> createState() => _CsvColumnsPageState();
}

class _CsvColumnsPageState extends State<CsvColumnsPage> {
  late final CsvColumns _columns = CsvImport.detect(widget.table.header);
  late final TextEditingController _payer = TextEditingController(
    text: PreferencesService.isInitialized
        ? PreferencesService.instance.user.getName() ?? ''
        : '',
  );

  @override
  void dispose() {
    _payer.dispose();
    super.dispose();
  }

  String _label(gen.AppLocalizations gloc, CsvField f) => switch (f) {
    CsvField.date => gloc.date,
    CsvField.name => gloc.csv_expense_name,
    CsvField.amount => gloc.amount,
    CsvField.paidBy => gloc.paid_by,
    CsvField.category => gloc.category,
    CsvField.note => gloc.note,
    CsvField.splitAmong => gloc.import_split_column,
  };

  Future<void> _choose(gen.AppLocalizations gloc, CsvField field) async {
    final header = widget.table.header;
    final picked = await showSelectionBottomSheet<int>(
      context: context,
      items: [-1, for (var i = 0; i < header.length; i++) i],
      selected: _columns[field] ?? -1,
      itemLabel: (i) => i < 0 ? gloc.import_column_none : header[i],
      sheetTitle: _label(gloc, field),
    );
    if (picked == null || !mounted) return;
    setState(() => _columns[field] = picked < 0 ? null : picked);
  }

  bool get _ready =>
      CsvImport.complete(_columns) &&
      (_columns[CsvField.paidBy] != null || _payer.text.trim().isNotEmpty);

  void _next(gen.AppLocalizations gloc) {
    final draft = CsvImport.read(
      widget.table,
      _columns,
      payer: _payer.text.trim().isEmpty ? '?' : _payer.text.trim(),
      otherCategory: gloc.import_other_category,
    );
    Navigator.of(context)
        .push<String>(
          MaterialPageRoute(
            builder: (_) => ImportPreviewPage(
              draft: draft,
              fileName: widget.fileName,
              title: gloc.import_csv_title,
              splitColumn: _columns[CsvField.splitAmong] != null,
            ),
          ),
        )
        .then((id) {
          if (id != null && mounted) Navigator.of(context).pop(id);
        });
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final header = widget.table.header;
    final locale = Localizations.localeOf(context).toString();
    // The first rows as they'll come in.
    final sample = CsvImport.read(
      CsvTable(header, widget.table.rows.take(5).toList(), ','),
      _columns,
      payer: _payer.text.trim().isEmpty ? '—' : _payer.text.trim(),
      otherCategory: gloc.import_other_category,
    ).expenses.take(3);
    final fields = [
      for (final f in CsvField.values)
        // "Split among" only when the file has such a column.
        if (f != CsvField.splitAmong || _columns[f] != null) f,
    ];
    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: gloc.import_csv_title,
        title: widget.fileName,
        description: gloc.import_file_info(
          widget.table.rows.length,
          widget.table.separator == '\t' ? 'tab' : widget.table.separator,
        ),
        bottomBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!CsvImport.complete(_columns))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    gloc.import_needs_columns,
                    style: AppTextStyles.subtle(context),
                  ),
                ),
              FilledButton(
                onPressed: _ready ? () => _next(gloc) : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(gloc.import_next),
              ),
            ],
          ),
        ),
        children: [
          SettingsGroup(
            label: gloc.import_columns_label,
            children: [
              for (final f in fields)
                SettingsTile(
                  icon: switch (f) {
                    CsvField.date => Icons.event_outlined,
                    CsvField.name => Icons.notes_outlined,
                    CsvField.amount => Icons.euro_outlined,
                    CsvField.paidBy => Icons.person_outline,
                    CsvField.category => Icons.category_outlined,
                    CsvField.note => Icons.sticky_note_2_outlined,
                    CsvField.splitAmong => Icons.groups_outlined,
                  },
                  title: _label(gloc, f),
                  subtitle: switch (_columns[f]) {
                    final i? => '«${header[i]}»',
                    null => gloc.import_column_none,
                  },
                  onTap: () => _choose(gloc, f),
                ),
            ],
          ),
          if (_columns[CsvField.paidBy] == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
              child: TextField(
                controller: _payer,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: gloc.import_payer),
              ),
            ),
          if (CsvImport.complete(_columns) && sample.isNotEmpty)
            SettingsGroup(
              label: gloc.import_first_rows,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in sample)
                        Text(
                          [
                            DateFormat.MMMd(locale).format(e.date),
                            e.name ?? '',
                            CurrencyDisplay.formatLocalizedText(
                              e.amount ?? 0,
                              '',
                              Localizations.maybeLocaleOf(context),
                            ).trim(),
                            e.paidBy.name,
                            e.category.name,
                          ].join(' · '),
                          style: theme.textTheme.bodyMedium,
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
