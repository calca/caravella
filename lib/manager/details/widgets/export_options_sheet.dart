import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:caravella_core_ui/caravella_core_ui.dart';

import '../export/pdf_report_exporter.dart';

class ExportOptionsSheet extends StatelessWidget {
  /// Opens the PDF report's options (#870).
  final VoidCallback onPdf;
  final VoidCallback onDownloadCsv;
  final VoidCallback onShareCsv;
  final VoidCallback onDownloadOfx;
  final VoidCallback onShareOfx;
  final VoidCallback onDownloadMarkdown;
  final VoidCallback onShareMarkdown;

  /// The group has no expenses: each format says so and its buttons are
  /// off (instead of a toast after tapping one).
  final bool empty;

  const ExportOptionsSheet({
    super.key,
    this.empty = false,
    required this.onPdf,
    required this.onDownloadCsv,
    required this.onShareCsv,
    required this.onDownloadOfx,
    required this.onShareOfx,
    required this.onDownloadMarkdown,
    required this.onShareMarkdown,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);

    Widget row(
      IconData icon,
      String format,
      String description,
      VoidCallback onShare,
      VoidCallback onDownload,
    ) => SettingsTile(
      icon: icon,
      title: format,
      subtitle: empty ? gloc.no_expenses_to_export : description,
      // The row itself shares, like its first button: a tap on the name
      // used to do nothing (found on the phones, 2026-12-09).
      onTap: empty ? null : onShare,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundAction(
            icon: Icons.share_outlined,
            tooltip: '${gloc.share_label} $format',
            onPressed: empty ? null : onShare,
          ),
          const SizedBox(width: 4),
          _RoundAction(
            icon: Icons.download_rounded,
            tooltip: '${gloc.save_label} $format',
            onPressed: empty ? null : onDownload,
          ),
        ],
      ),
    );

    return CaravellaBottomSheetScaffold(
      title: gloc.export_options,
      scrollable: true,
      child: SettingsGroup(
        topSpacing: 0,
        children: [
          // First: the format for people; the others are for apps. Not
          // in Chinese yet: the bundled font has no CJK glyphs (#870).
          if (PdfReportExporter.supportsLocale(gloc.localeName))
            SettingsTile(
              icon: Icons.picture_as_pdf_outlined,
              title: 'PDF',
              subtitle: empty
                  ? gloc.no_expenses_to_export
                  : gloc.export_pdf_description,
              enabled: !empty,
              onTap: empty ? null : onPdf,
            ),
          row(
            Icons.table_chart_outlined,
            'CSV',
            gloc.export_csv_description,
            onShareCsv,
            onDownloadCsv,
          ),
          row(
            Icons.account_balance_outlined,
            'OFX',
            gloc.export_ofx_description,
            onShareOfx,
            onDownloadOfx,
          ),
          row(
            Icons.description_outlined,
            'Markdown',
            gloc.export_markdown_description,
            onShareMarkdown,
            onDownloadMarkdown,
          ),
        ],
      ),
    );
  }
}

/// Round grey icon button (share, save) at the end of a format's row.
class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      color: s.onSurface,
      style: IconButton.styleFrom(
        backgroundColor: s.onSurface.withValues(alpha: 0.06),
      ),
    );
  }
}
