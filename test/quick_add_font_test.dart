import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/quick_add/quick_add_app.dart';
import 'package:material_ui/material_ui.dart';

/// The quick-add sheet over the launcher (#863) is its own app: it follows
/// the font chosen in Settings › Appearance (#874), as the app does.
void main() {
  Future<ThemeData> themeOf(WidgetTester tester, AppFont? font) async {
    late ThemeData theme;
    await tester.pumpWidget(
      OverlayApp(
        locale: 'en',
        themeMode: ThemeMode.light,
        dynamicColor: false,
        font: font ?? AppFont.caravella,
        home: Builder(
          builder: (context) {
            theme = Theme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return theme;
  }

  testWidgets('Readable: the sheet is in Atkinson Hyperlegible', (
    tester,
  ) async {
    final theme = await themeOf(tester, AppFont.readable);
    expect(
      theme.textTheme.bodyLarge?.fontFamily,
      AppTypography.familyOf(AppFont.readable),
    );
  });

  testWidgets('Caravella (default): Montserrat, as before', (tester) async {
    final theme = await themeOf(tester, null);
    expect(
      theme.textTheme.bodyLarge?.fontFamily,
      AppTypography.familyOf(AppFont.caravella),
    );
  });
}
