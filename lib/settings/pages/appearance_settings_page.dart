import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

/// "Appearance" settings subpage: theme, font and figures (#874), dynamic
/// color, language.
class AppearanceSettingsPage extends StatelessWidget {
  final void Function(String)? onLocaleChanged;

  const AppearanceSettingsPage({super.key, this.onLocaleChanged});

  @override
  Widget build(BuildContext context) {
    final loc = gen.AppLocalizations.of(context);
    final locale =
        LocaleNotifier.of(context)?.locale ?? LocalePreferences.deviceDefault();
    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: loc.settings,
        title: loc.settings_appearance,
        children: [
          SettingsGroup(
            label: loc.settings_theme,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: _buildThemeSelector(context, loc),
              ),
            ],
          ),
          SettingsGroup(
            label: loc.settings_font,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: _buildFontSelector(context, loc),
              ),
            ],
          ),
          SettingsGroup(
            label: loc.settings_numbers,
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: _buildFiguresSelector(context, loc),
              ),
            ],
          ),
          SettingsGroup(
            children: [
              _buildDynamicColorRow(context, loc),
              _buildLanguageRow(context, locale, loc),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageRow(
    BuildContext context,
    String locale,
    gen.AppLocalizations loc,
  ) {
    return SettingsTile(
      icon: Icons.language,
      title: loc.settings_language,
      subtitle: _getLanguageLabel(locale, loc),
      onTap: () => _showLanguagePicker(context, locale, loc),
    );
  }

  Widget _buildThemeSelector(BuildContext context, gen.AppLocalizations loc) {
    final currentMode =
        ThemeModeNotifier.of(context)?.themeMode ?? ThemeMode.system;
    final options = <(ThemeMode, String, IconData)>[
      (ThemeMode.system, loc.theme_automatic, Icons.smartphone_outlined),
      (ThemeMode.light, loc.theme_light, Icons.light_mode_outlined),
      (ThemeMode.dark, loc.theme_dark, Icons.dark_mode_outlined),
    ];
    return Row(
      children: [
        for (final option in options) ...[
          if (option != options.first) const SizedBox(width: 8),
          Expanded(
            child: _buildThemeOption(
              context,
              leading: Icon(
                option.$3,
                color: option.$1 == currentMode
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              label: option.$2,
              selected: option.$1 == currentMode,
              onTap: () =>
                  ThemeModeNotifier.of(context)?.changeTheme(option.$1),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required Widget leading,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Read once, as its name: not the sample ("Aa", "12.40") nor the
    // label twice. excludeSemantics drops the InkWell's tap: given here.
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: selected ? null : onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: selected ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            // Same tonal fill as the selected pill of the floating bar.
            color: selected ? FloatingNavBar.selectedColor(scheme) : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 28, child: Center(child: leading)),
              const SizedBox(height: 8),
              // Shrinks rather than breaking the word ("Automa / tic")
              // with large text.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Caravella, Readable, System: each "Aa" written in its own font.
  Widget _buildFontSelector(BuildContext context, gen.AppLocalizations loc) {
    final typography = TypographyNotifier.of(context);
    final current = typography?.font ?? AppFont.caravella;
    final theme = Theme.of(context);
    // The platform's own family, for the System sample.
    final platform = Typography.material2021(
      platform: theme.platform,
    ).black.bodyMedium?.fontFamily;
    final options = <(AppFont, String)>[
      (AppFont.caravella, loc.settings_font_caravella),
      (AppFont.readable, loc.settings_font_readable),
      (AppFont.system, loc.settings_font_system),
    ];
    return _optionRow([
      for (final (font, label) in options)
        _buildThemeOption(
          context,
          leading: Text(
            'Aa',
            style: TextStyle(
              fontFamily: AppTypography.familyOf(font) ?? platform,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1,
              color: theme.colorScheme.onSurface,
            ),
          ),
          label: label,
          selected: font == current,
          onTap: () => typography?.changeFont(font),
        ),
    ]);
  }

  /// Normal or Receipt: a sample amount in each.
  Widget _buildFiguresSelector(BuildContext context, gen.AppLocalizations loc) {
    final typography = TypographyNotifier.of(context);
    final font = typography?.font ?? AppFont.caravella;
    final current = typography?.figures ?? AmountFigures.normal;
    final theme = Theme.of(context);
    final sample = CurrencyDisplay.formatLocalizedText(
      12.4,
      '',
      Localizations.maybeLocaleOf(context),
    ).trim();
    final options = <(AmountFigures, String)>[
      (AmountFigures.normal, loc.settings_numbers_normal),
      (AmountFigures.receipt, loc.settings_numbers_receipt),
    ];
    return _optionRow([
      for (final (figures, label) in options)
        _buildThemeOption(
          context,
          leading: Text(
            sample,
            style: TextStyle(
              fontFamily:
                  AppTypography.amountFamilyOf(font, figures) ??
                  theme.textTheme.bodyMedium?.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1,
              color: theme.colorScheme.onSurface,
            ),
          ),
          label: label,
          selected: figures == current,
          onTap: () => typography?.changeFigures(figures),
        ),
    ]);
  }

  static Widget _optionRow(List<Widget> options) => Row(
    children: [
      for (final (i, option) in options.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: option),
      ],
    ],
  );

  Widget _buildDynamicColorRow(BuildContext context, gen.AppLocalizations loc) {
    final dynamicColorNotifier = DynamicColorNotifier.of(context);
    final enabled = dynamicColorNotifier?.dynamicColorEnabled ?? false;
    return SettingsTile(
      icon: Icons.palette_outlined,
      title: loc.settings_dynamic_color,
      subtitle: loc.settings_dynamic_color_desc,
      switchValue: enabled,
      onSwitch: (val) => dynamicColorNotifier?.changeDynamicColor(val),
    );
  }

  String _getLanguageLabel(String locale, gen.AppLocalizations genLoc) {
    switch (locale) {
      case 'it':
        return genLoc.settings_language_it;
      case 'pt':
        return genLoc.settings_language_pt;
      case 'es':
        return genLoc.settings_language_es;
      case 'zh':
        return genLoc.settings_language_zh;
      case 'en':
      default:
        return genLoc.settings_language_en;
    }
  }

  Future<void> _showLanguagePicker(
    BuildContext context,
    String currentLocale,
    gen.AppLocalizations loc,
  ) async {
    final names = {
      'it': loc.settings_language_it,
      'en': loc.settings_language_en,
      'es': loc.settings_language_es,
      'pt': loc.settings_language_pt,
      'zh': loc.settings_language_zh,
    };
    final picked = await showSelectionBottomSheet<String>(
      context: context,
      items: names.keys.toList(),
      selected: currentLocale,
      itemLabel: (code) => names[code]!,
      sheetTitle: loc.settings_select_language,
    );
    if (picked == null || picked == currentLocale || !context.mounted) return;
    LocaleNotifier.of(context)?.changeLocale(picked);
    onLocaleChanged?.call(picked);
  }
}
