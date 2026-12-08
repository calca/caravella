import 'dart:io';
import 'dart:ui' as ui;

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the home widget shows for each active group (#863, canvas board D,
/// C without a photo): the group's name, my balance in it ("+40,00 €, they
/// owe you", "−12,00 €, you owe", "Settled") or, when the group has no
/// balance for me, its total; the group's tint, or its photo.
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
    final userName = prefs.getString('user_name') ?? '';
    return [
      for (final group in groups)
        summaryOf(
          group,
          userName: userName,
          gloc: gloc,
          locale: locale,
          light: light,
          dark: dark,
          photoPath: await _photo(group),
        ),
    ];
  }

  /// The participant that is me: the one with my name (Settings), if the
  /// group has one.
  static ExpenseParticipant? me(ExpenseGroup group, String userName) {
    final name = userName.trim().toLowerCase();
    if (name.isEmpty) return null;
    for (final p in group.participants) {
      if (p.name.trim().toLowerCase() == name) return p;
    }
    return null;
  }

  @visibleForTesting
  static WidgetGroupSummary summaryOf(
    ExpenseGroup group, {
    required String userName,
    required gen.AppLocalizations gloc,
    required Locale locale,
    required ColorScheme light,
    required ColorScheme dark,
    String? photoPath,
  }) {
    String money(double v) =>
        CurrencyDisplay.formatLocalizedText(v, group.currency, locale);
    final self = me(group, userName);
    final String headline;
    final String caption;
    var detail = '';
    if (self != null && group.participants.length >= 2) {
      // What's still to settle, payments counted: positive, I get back.
      final cents = ((outstandingBalances(group)[self.id] ?? 0) * 100).round();
      if (cents == 0) {
        headline = gloc.widget_settled;
        caption = '';
      } else if (cents > 0) {
        headline = '+${money(cents / 100)}';
        caption = gloc.widget_owed;
      } else {
        headline = '−${money(-cents / 100)}';
        caption = gloc.widget_owe;
      }
      if (cents != 0) detail = _detail(group, self, cents > 0, gloc);
    } else {
      final total = group.expenses.fold(0.0, (s, e) => s + (e.amount ?? 0));
      headline = money(total);
      caption = gloc.widget_total;
    }
    return WidgetGroupSummary(
      groupId: group.id,
      title: group.title,
      headline: headline,
      caption: caption,
      tintLight: _tint(group, light, 0.28).toARGB32(),
      tintDark: _tint(group, dark, 0.38).toARGB32(),
      textLight: light.onSurface.toARGB32(),
      textDark: dark.onSurface.toARGB32(),
      photoPath: photoPath,
      detail: detail,
      recent: [
        for (final e
            in ([...group.expenses]..sort((a, b) => b.date.compareTo(a.date)))
                .take(WidgetGroupSummary.recentCount))
          WidgetRecentExpense(name: e.name ?? '', amount: money(e.amount ?? 0)),
      ],
    );
  }

  /// "you owe Marco" / "Marco owes you" when there's only one person to
  /// settle with; empty with more.
  static String _detail(
    ExpenseGroup group,
    ExpenseParticipant self,
    bool owed,
    gen.AppLocalizations gloc,
  ) {
    final others = {
      for (final s in computeSettlements(group))
        if (s.fromId == self.id) s.toId else if (s.toId == self.id) s.fromId,
    };
    if (others.length != 1) return '';
    final name = group.participants
        .where((p) => p.id == others.single)
        .firstOrNull
        ?.name;
    if (name == null) return '';
    return owed ? gloc.widget_owed_by(name) : gloc.widget_owe_to(name);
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
