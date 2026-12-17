import 'dart:async';
import 'dart:math' as math;
import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../home/services/widget_summaries.dart';
import '../quick_add/quick_add_app.dart';
import 'widget_preview.dart';

/// What the setup sheet saves for a widget.
typedef WidgetConfigChoice = ({
  String groupId,
  String groupTitle,
  String groupCurrency,
  int opacity,
});

/// The channel to `HomeWidgetConfigureActivity`, which saves the choice,
/// redraws the widget and closes.
abstract final class WidgetConfigChannel {
  static const _channel = MethodChannel('io.caravella.egm/widget_config');

  static Future<void> save(WidgetConfigChoice c) =>
      _channel.invokeMethod('save', {
        'groupId': c.groupId,
        'groupTitle': c.groupTitle,
        'groupCurrency': c.groupCurrency,
        'opacity': c.opacity,
      });

  static Future<void> cancel() => _channel.invokeMethod('cancel');
}

/// The `widgetConfigMain` entrypoint (#863, canvas WidgetConfA): the setup
/// sheet over the launcher. [args]: the widget's group id (empty for a new
/// widget), its background opacity (0–100), its size in dp and "dark" when
/// the wallpaper wants dark text.
Future<void> runWidgetConfig(List<String> args) async {
  await initOverlay();
  String arg(int i) => i < args.length ? args[i] : '';
  await runOverlay(
    WidgetConfigPage(
      groupId: arg(0).isEmpty ? null : arg(0),
      opacity: int.tryParse(arg(1)) ?? 100,
      size: Size(
        double.tryParse(arg(2)) ?? WidgetConfigPage.defaultSize.width,
        double.tryParse(arg(3)) ?? WidgetConfigPage.defaultSize.height,
      ),
      darkWallpaperText: arg(4) == 'dark',
      accent: switch ((int.tryParse(arg(5)), int.tryParse(arg(6)))) {
        (final fill?, final text?) => (Color(fill), Color(text)),
        _ => null,
      },
    ),
  );
}

/// The setup sheet: the groups as in Home (photo or color, my balance), a
/// background slider from transparent to solid, and above the sheet the
/// widget as it will look, changing as you choose.
class WidgetConfigPage extends StatefulWidget {
  /// A 2×2 widget on a common launcher grid.
  static const Size defaultSize = Size(170, 186);

  /// The most of the screen's height the preview takes.
  static const double maxPreviewShare = .25;

  final String? groupId;
  final int opacity;
  final Size size;
  final bool darkWallpaperText;

  /// The "+" button's fill and text as the widget draws them (the system
  /// palette, Android 12+); null keeps the app's colors.
  final (Color, Color)? accent;

  /// The active groups and what the widget would show for each; the app's
  /// storage by default, replaced in tests.
  final Future<List<(ExpenseGroup, WidgetGroupSummary)>> Function() load;

  final Future<void> Function(WidgetConfigChoice) onSave;
  final Future<void> Function() onCancel;

  /// Stores what the widgets show, so a widget added before the app has run
  /// since an update draws its group right away.
  final Future<void> Function(List<WidgetGroupSummary>) saveSummaries;

  const WidgetConfigPage({
    super.key,
    this.groupId,
    this.opacity = 100,
    this.size = defaultSize,
    this.darkWallpaperText = false,
    this.accent,
    this.load = loadGroups,
    this.onSave = WidgetConfigChannel.save,
    this.onCancel = WidgetConfigChannel.cancel,
    this.saveSummaries = AppHomeWidgetService.saveSummaries,
  });

  static Future<List<(ExpenseGroup, WidgetGroupSummary)>> loadGroups() async {
    final groups = await ExpenseGroupStorageV2.getActiveGroups();
    final summaries = {
      for (final s in await WidgetSummaries.build()) s.groupId: s,
    };
    return [
      for (final g in groups)
        if (summaries[g.id] case final s?) (g, s),
    ];
  }

  @override
  State<WidgetConfigPage> createState() => _WidgetConfigPageState();
}

class _WidgetConfigPageState extends State<WidgetConfigPage> {
  List<(ExpenseGroup, WidgetGroupSummary)>? _groups;
  String? _selected;
  late int _opacity = widget.opacity.clamp(0, 100);
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final groups = await widget.load();
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _selected = groups.any((g) => g.$1.id == widget.groupId)
          ? widget.groupId
          : groups.firstOrNull?.$1.id;
    });
  }

  (ExpenseGroup, WidgetGroupSummary)? get _current =>
      _groups?.where((g) => g.$1.id == _selected).firstOrNull;

  Future<void> _cancel() async {
    if (_closing) return;
    _closing = true;
    await widget.onCancel();
  }

  Future<void> _save() async {
    final current = _current;
    if (current == null || _closing) return;
    _closing = true;
    final (group, _) = current;
    try {
      await widget.saveSummaries([for (final g in _groups!) g.$2]);
    } catch (e, st) {
      LoggerService.error(
        'Widget summaries not saved',
        name: 'widget',
        error: e,
        stackTrace: st,
      );
    }
    await widget.onSave((
      groupId: group.id,
      groupTitle: group.title,
      groupCurrency: group.currency,
      opacity: _opacity,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final current = _current;
    final previewTop = media.padding.top + AppSpacing.md;
    // A big widget (4×3 and up) drawn at its real size would leave the sheet
    // room for one group: past this share of the screen it is shown smaller,
    // laid out at its real size so it still wraps as the widget does.
    final previewScale = math.min(
      1.0,
      math.min(
        media.size.height *
            WidgetConfigPage.maxPreviewShare /
            widget.size.height,
        (media.size.width - AppSpacing.lg * 2) / widget.size.width,
      ),
    );
    final previewSize = widget.size * previewScale;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_cancel());
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // The launcher, dimmed; a tap on it closes without saving.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _cancel,
                child: const ColoredBox(color: Color(0x59000000)),
              ),
            ),
            if (current != null)
              Positioned(
                top: previewTop,
                left: AppSpacing.lg,
                child: Semantics(
                  label: gloc.widget_config_preview,
                  image: true,
                  child: ExcludeSemantics(
                    child: SizedBox.fromSize(
                      size: previewSize,
                      child: FittedBox(
                        child: WidgetPreview(
                          summary: current.$2,
                          opacity: _opacity,
                          size: widget.size,
                          darkWallpaperText: widget.darkWallpaperText,
                          accent: widget.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      media.size.height -
                      previewTop -
                      (current == null ? 0 : previewSize.height) -
                      AppSpacing.xl,
                ),
                child: _sheet(context, gloc, scheme),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheet(
    BuildContext context,
    gen.AppLocalizations gloc,
    ColorScheme scheme,
  ) {
    final text = Theme.of(context).textTheme;
    final groups = _groups;
    Widget label(String s, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.toUpperCase(),
              style: text.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: .8,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.dialog),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                gloc.widget_config_title,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.md),
              label(gloc.widget_config_group),
              if (groups == null)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (groups.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Text(
                    gloc.widget_config_empty,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    // Not the status bar's inset: the sheet is at the bottom.
                    padding: EdgeInsets.zero,
                    itemCount: groups.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, i) {
                      final (group, summary) = groups[i];
                      return _GroupTile(
                        summary: summary,
                        selected: group.id == _selected,
                        onTap: () => setState(() => _selected = group.id),
                      );
                    },
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              label(
                gloc.widget_config_background,
                trailing: Text('$_opacity %', style: text.labelLarge),
              ),
              Slider(
                value: _opacity.toDouble(),
                max: 100,
                divisions: 10,
                label: '$_opacity %',
                semanticFormatterCallback: (v) => '${v.round()} %',
                onChanged: (v) => setState(() => _opacity = v.round()),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(gloc.widget_config_transparent, style: text.bodySmall),
                  Text(gloc.widget_config_solid, style: text.bodySmall),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _current == null ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(gloc.widget_config_done),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A group as in Home: its photo or color, its name and my balance.
class _GroupTile extends StatelessWidget {
  final WidgetGroupSummary summary;
  final bool selected;
  final VoidCallback onTap;

  const _GroupTile({
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final photo = summary.photoPath;
    final subtitle =
        '${summary.total} · ${summary.todayCaption} '
        '${summary.todayValue(DateTime.now())}';

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? scheme.onSurface : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            child: Row(
              children: [
                Container(
                  // Outlined: a group without color has the sheet's own.
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: SizedBox.square(
                      dimension: 44,
                      child: photo != null
                          ? Image.file(
                              File(photo),
                              fit: BoxFit.cover,
                              cacheWidth: 132,
                            )
                          : ColoredBox(
                              color: Color(
                                dark ? summary.tintDark : summary.tintLight,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle, color: scheme.onSurface, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
