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

/// The app's font, with its SharedPreferences key.
class TypographyPreferences {
  static const fontKey = 'app_font';

  final AppFont font;

  const TypographyPreferences({this.font = AppFont.caravella});

  factory TypographyPreferences.from(SharedPreferences prefs) =>
      TypographyPreferences(font: AppFont.parse(prefs.getString(fontKey)));

  static Future<TypographyPreferences> load() async =>
      TypographyPreferences.from(await SharedPreferences.getInstance());

  static Future<void> saveFont(AppFont font) async =>
      (await SharedPreferences.getInstance()).setString(fontKey, font.name);
}

/// Hands the font choice and its setter down the tree, like
/// [ThemeModeNotifier].
class TypographyNotifier extends InheritedWidget {
  final AppFont font;
  final void Function(AppFont) changeFont;

  const TypographyNotifier({
    super.key,
    required this.font,
    required this.changeFont,
    required super.child,
  });

  static TypographyNotifier? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TypographyNotifier>();

  @override
  bool updateShouldNotify(TypographyNotifier oldWidget) =>
      font != oldWidget.font;
}
