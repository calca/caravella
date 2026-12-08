import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// #874: the app's font and the amounts' figures.
void main() {
  test('Caravella by default: Montserrat for text and amounts', () {
    final theme = CaravellaThemes.createLightTheme();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Montserrat');
    expect(theme.textTheme.titleLarge?.fontFamily, 'Montserrat');
    expect(theme.textTheme.displayLarge?.fontFamily, 'Montserrat');
    expect(theme.textTheme.displaySmall?.fontFamily, 'Montserrat');
  });

  test('Readable: Atkinson Hyperlegible, amounts too', () {
    final theme = CaravellaThemes.createDarkTheme(font: AppFont.readable);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'AtkinsonHyperlegibleNext');
    expect(theme.textTheme.labelSmall?.fontFamily, 'AtkinsonHyperlegibleNext');
    expect(
      theme.textTheme.displayLarge?.fontFamily,
      'AtkinsonHyperlegibleNext',
    );
    expect(
      theme.dialogTheme.titleTextStyle?.fontFamily,
      'AtkinsonHyperlegibleNext',
    );
  });

  test('System: the platform\'s font, not Montserrat', () {
    final theme = CaravellaThemes.createLightTheme(font: AppFont.system);
    expect(theme.textTheme.bodyMedium?.fontFamily, isNot('Montserrat'));
    expect(theme.textTheme.displayLarge?.fontFamily, isNot('Montserrat'));
  });

  test('Receipt: only the amounts (display styles) in Space Mono', () {
    for (final font in AppFont.values) {
      final theme = CaravellaThemes.createLightTheme(
        font: font,
        figures: AmountFigures.receipt,
      );
      expect(theme.textTheme.displayLarge?.fontFamily, 'SpaceMono');
      expect(theme.textTheme.displayMedium?.fontFamily, 'SpaceMono');
      expect(theme.textTheme.displaySmall?.fontFamily, 'SpaceMono');
      expect(
        theme.textTheme.bodyMedium?.fontFamily,
        isNot('SpaceMono'),
        reason: '$font',
      );
    }
  });
}
