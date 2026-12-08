import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's font, chosen in Settings › Appearance (#874).
enum AppFont {
  /// Montserrat, Caravella's own (default).
  caravella,

  /// Atkinson Hyperlegible Next: letters and digits that never look alike.
  readable,

  /// The platform's font (Roboto on Android).
  system;

  static AppFont parse(String? name) => AppFont.values.firstWhere(
    (f) => f.name == name,
    orElse: () => AppFont.caravella,
  );
}

/// How the large amounts look (#874).
enum AmountFigures {
  /// In the app's font (default).
  normal,

  /// Space Mono: digits of equal width, like a receipt.
  receipt;

  static AmountFigures parse(String? name) => AmountFigures.values.firstWhere(
    (f) => f.name == name,
    orElse: () => AmountFigures.normal,
  );
}

/// The font and the amounts' figures, with their SharedPreferences keys.
class TypographyPreferences {
  static const fontKey = 'app_font';
  static const figuresKey = 'amount_figures';

  final AppFont font;
  final AmountFigures figures;

  const TypographyPreferences({
    this.font = AppFont.caravella,
    this.figures = AmountFigures.normal,
  });

  factory TypographyPreferences.from(SharedPreferences prefs) =>
      TypographyPreferences(
        font: AppFont.parse(prefs.getString(fontKey)),
        figures: AmountFigures.parse(prefs.getString(figuresKey)),
      );

  static Future<TypographyPreferences> load() async =>
      TypographyPreferences.from(await SharedPreferences.getInstance());

  static Future<void> saveFont(AppFont font) async =>
      (await SharedPreferences.getInstance()).setString(fontKey, font.name);

  static Future<void> saveFigures(AmountFigures figures) async =>
      (await SharedPreferences.getInstance()).setString(
        figuresKey,
        figures.name,
      );
}

/// Hands the font and figures choice and their setters down the tree, like
/// [ThemeModeNotifier].
class TypographyNotifier extends InheritedWidget {
  final AppFont font;
  final AmountFigures figures;
  final void Function(AppFont) changeFont;
  final void Function(AmountFigures) changeFigures;

  const TypographyNotifier({
    super.key,
    required this.font,
    required this.figures,
    required this.changeFont,
    required this.changeFigures,
    required super.child,
  });

  static TypographyNotifier? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TypographyNotifier>();

  @override
  bool updateShouldNotify(TypographyNotifier oldWidget) =>
      font != oldWidget.font || figures != oldWidget.figures;
}
