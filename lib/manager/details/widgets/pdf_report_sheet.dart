import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../../group/widgets/period_selection_bottom_sheet.dart';
import '../export/pdf_report_exporter.dart';
import '../export/pdf_report_map.dart';

/// What the PDF report sheet hands back: the report for the chosen period,
/// whether the receipts and photos go in, and the map of the places.
typedef PdfReportChoice = ({
  GroupReport report,
  bool withAttachments,
  bool withMap,
});

enum _Mode { all, month, dates }

/// The PDF report's options (#870, canvas Pdf870A): the period (the whole
/// group, a month or dates), what it holds, the receipts and photos (off),
/// then Save or Share.
class PdfReportSheet extends StatefulWidget {
  final ExpenseGroup group;
  final Future<void> Function(PdfReportChoice choice) onSave;
  final Future<void> Function(PdfReportChoice choice) onShare;

  const PdfReportSheet({
    super.key,
    required this.group,
    required this.onSave,
    required this.onShare,
  });

  @override
  State<PdfReportSheet> createState() => _PdfReportSheetState();
}

class _PdfReportSheetState extends State<PdfReportSheet> {
  _Mode _mode = _Mode.all;
  late final List<DateTime> _months = ReportPeriod.monthsOf(widget.group);
  late int _month = _months.length - 1;
  DateTime? _from;
  DateTime? _to;
  bool _withAttachments = false;

  /// Off each time, as the receipts (canvas PdfMapSheet).
  bool _withMap = false;
  bool _busy = false;
  late GroupReport _report = _build();

  ReportPeriod get _period => switch (_mode) {
    _Mode.all => const ReportPeriod.all(),
    _Mode.month when _months.isNotEmpty => ReportPeriod.month(
      _months[_month].year,
      _months[_month].month,
    ),
    _Mode.dates when _from != null && _to != null => ReportPeriod.range(
      _from!,
      _to!,
    ),
    _ => const ReportPeriod.all(),
  };

  GroupReport _build() => GroupReport.build(widget.group, _period);

  void _update(VoidCallback change) => setState(() {
    change();
    _report = _build();
  });

  Future<void> _pickDates() async {
    final dates = [for (final e in widget.group.expenses) e.date]..sort();
    await showPeriodSelectionBottomSheet(
      context: context,
      initialStartDate: _from ?? dates.firstOrNull,
      initialEndDate: _to ?? dates.lastOrNull,
      onSelectionChanged: (start, end) {
        if (start == null) return;
        _update(() {
          _from = start;
          _to = end ?? start;
          _mode = _Mode.dates;
        });
      },
    );
  }

  Future<void> _run(Future<void> Function(PdfReportChoice) action) async {
    setState(() => _busy = true);
    try {
      await action((
        report: _report,
        withAttachments: _withAttachments,
        withMap: _withMap,
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = gloc.localeName;
    final report = _report;
    // What was spent, as the report's first tile (money in left out).
    final money = CurrencyDisplay.formatLocalizedText(
      report.spent,
      widget.group.currency,
      Locale(locale),
    );
    final pictures = PdfReportExporter.attachmentsBytes(report);
    final canExport = !report.isEmpty && !_busy;

    Widget pill(String label, _Mode mode, VoidCallback onTap) => Expanded(
      child: FormPill(
        label: label,
        style: _mode == mode ? FormPillStyle.selected : FormPillStyle.normal,
        onTap: onTap,
      ),
    );

    return CaravellaBottomSheetScaffold(
      title: gloc.pdf_report_title,
      scrollable: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(gloc.period, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Row(
              spacing: AppSpacing.xs,
              children: [
                pill(
                  gloc.pdf_period_all,
                  _Mode.all,
                  () => _update(() => _mode = _Mode.all),
                ),
                if (_months.isNotEmpty)
                  pill(
                    gloc.pdf_period_month,
                    _Mode.month,
                    () => _update(() => _mode = _Mode.month),
                  ),
                pill(gloc.pdf_period_dates, _Mode.dates, _pickDates),
              ],
            ),
            if (_mode == _Mode.month && _months.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              _MonthStepper(
                label: DateFormat.yMMMM(locale).format(_months[_month]),
                onPrevious: _month > 0 ? () => _update(() => _month--) : null,
                onNext: _month < _months.length - 1
                    ? () => _update(() => _month++)
                    : null,
              ),
            ],
            if (_mode == _Mode.dates && _from != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FormPill(
                icon: Icons.date_range_outlined,
                label:
                    '${DateFormat.yMMMd(locale).format(_from!)} – '
                    '${DateFormat.yMMMd(locale).format(_to ?? _from!)}',
                onTap: _pickDates,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              report.isEmpty
                  ? gloc.pdf_period_empty
                  : gloc.pdf_period_summary(report.expenses.length, money),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (PdfReportMap.places(report).length case final places
                when places > 0) ...[
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _withMap,
                onChanged: _busy ? null : (v) => setState(() => _withMap = v),
                title: Text(gloc.pdf_map),
                subtitle: Text(gloc.pdf_map_hint(places)),
              ),
            ],
            if (report.attachmentCount > 0) ...[
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _withAttachments,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _withAttachments = v),
                title: Text(gloc.pdf_attachments),
                subtitle: Text(gloc.pdf_attachments_hint(_megabytes(pictures))),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canExport ? () => _run(widget.onSave) : null,
                    icon: const Icon(Icons.download_rounded),
                    label: Text(gloc.save_label),
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canExport ? () => _run(widget.onShare) : null,
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_outlined),
                    label: Text(gloc.share_label),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _megabytes(int bytes) {
    final mb = bytes / (1024 * 1024);
    return mb < 1 ? '< 1 MB' : '${mb.round()} MB';
  }
}

/// "‹ August 2026 ›": the month shown, a step back or forward.
class _MonthStepper extends StatelessWidget {
  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const _MonthStepper({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: loc.previousMonthTooltip,
            onPressed: onPrevious,
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: loc.nextMonthTooltip,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
