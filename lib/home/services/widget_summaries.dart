import 'dart:io';
import 'dart:ui' as ui;

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the home widget shows for each active group (#863, canvas board
/// Widget27A): the group's name, how much it has spent in all (big) and
/// today, as the group's card in Home; the group's tint, or its photo.
abstract final class WidgetSummaries {
  /// Every active group's summary, in the app's language.
  static Future<List<WidgetGroupSummary>> build() async {
    final groups = await ExpenseGroupStorageV2.getActiveGroups();
    final prefs = await SharedPreferences.getInstance();
    final code =
        prefs.getString('selected_locale') ?? LocalePreferences.deviceDefault();
    final locale = Locale(code);
    final gloc = gen.lookupAppLocalizations(locale);
    final light = CaravellaThemes.createLightTheme().colorScheme;
    final dark = CaravellaThemes.createDarkTheme().colorScheme;
    return [
      for (final group in groups)
        summaryOf(
          group,
          gloc: gloc,
          locale: locale,
          light: light,
          dark: dark,
          photoPath: await _photo(group),
        ),
    ];
  }

  @visibleForTesting
  static WidgetGroupSummary summaryOf(
    ExpenseGroup group, {
    required gen.AppLocalizations gloc,
    required Locale locale,
    required ColorScheme light,
    required ColorScheme dark,
    String? photoPath,
    DateTime? now,
  }) {
    String money(double v) =>
        CurrencyDisplay.formatLocalizedText(v, group.currency, locale);
    final day = now ?? DateTime.now();
    final total = group.getTotalExpenses();
    final today = group.getTodaySpendingSync(day);
    // "1354,80 €" → "1354" and ",80 €", "€1354.80" → "€1354" and ".80":
    // the decimals are drawn smaller.
    final full = money(total);
    final cut = RegExp(r'^[^0-9]*[0-9]+').firstMatch(full)?.end ?? -1;
    return WidgetGroupSummary(
      groupId: group.id,
      title: group.title,
      totalWhole: cut < 0 ? full : full.substring(0, cut),
      totalFraction: cut < 0 ? '' : full.substring(cut),
      totalShort: CurrencyDisplay.place(
        shortAmount(total),
        group.currency,
        locale,
      ),
      today: (today * 100).round() == 0 ? '' : money(today),
      todayCaption: gloc.widget_today_caption,
      todayDate:
          '${day.year.toString().padLeft(4, '0')}-'
          '${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}',
      tintLight: _tint(group, light, 0.28).toARGB32(),
      tintDark: _tint(group, dark, 0.38).toARGB32(),
      textLight: light.onSurface.toARGB32(),
      textDark: dark.onSurface.toARGB32(),
      photoPath: photoPath,
      recent: [
        for (final e
            in ([...group.expenses]..sort((a, b) => b.date.compareTo(a.date)))
                .take(WidgetGroupSummary.recentCount))
          WidgetRecentExpense(
            name: e.name ?? '',
            // Money in is stored negative: "+50 €", as in the app's lists.
            amount: e.isIncome ? '+${money(-e.amount!)}' : money(e.amount ?? 0),
          ),
      ],
    );
  }

  /// The group's color laid over the surface, as the card in Home; the
  /// raised surface without one.
  static Color _tint(ExpenseGroup group, ColorScheme scheme, double alpha) {
    final value = group.color;
    if (value == null) return scheme.raisedSurface;
    final color = ExpenseGroupColorPalette.isLegacyColorValue(value)
        ? Color(value)
        : ExpenseGroupColorPalette.resolveColor(value, scheme) ??
              scheme.primary;
    return Color.alphaBlend(color.withValues(alpha: alpha), scheme.surface);
  }

  /// Width of the photo copy: enough for a 2×2 widget on a dense screen,
  /// small enough for what a widget may hold.
  static const int photoWidth = 480;

  /// A copy of the group's photo sized for the widget, made again when the
  /// photo changes; null without a photo.
  static Future<String?> _photo(ExpenseGroup group) async {
    final source = group.file;
    if (source == null || source.isEmpty) return null;
    try {
      final file = File(source);
      if (!await file.exists()) return null;
      final dir = Directory(
        '${(await getApplicationSupportDirectory()).path}/widget',
      );
      final copy = File('${dir.path}/${group.id}.png');
      if (await copy.exists() &&
          (await copy.lastModified()).isAfter(await file.lastModified())) {
        return copy.path;
      }
      final codec = await ui.instantiateImageCodec(
        await file.readAsBytes(),
        targetWidth: photoWidth,
      );
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      if (png == null) return null;
      await dir.create(recursive: true);
      await copy.writeAsBytes(png.buffer.asUint8List(), flush: true);
      return copy.path;
    } catch (e) {
      LoggerService.warning('Widget photo not made: $e', name: 'widget');
      return null;
    }
  }
}

/// The total for a one-cell widget: rounded, and from 10,000 on in
/// thousands ("64835" → "65k") or millions ("1.2M"), so it fits about
/// 45 dp at 15 sp instead of being cut.
@visibleForTesting
String shortAmount(double total) {
  final n = total.round();
  final size = n.abs();
  if (size < 10000) return '$n';
  if (size < 999500) return '${(n / 1000).round()}k';
  final m = n / 1000000;
  final text = m.abs() < 10 ? m.toStringAsFixed(1) : '${m.round()}';
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}M';
}
