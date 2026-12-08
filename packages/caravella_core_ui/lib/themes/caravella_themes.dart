import 'package:caravella_core/caravella_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app_radius.dart';
import 'app_text_styles.dart';
import 'form_theme.dart';

// https://rydmike.com/flexcolorscheme/themesplayground-latest/?config=H4sIAKZob2gA_3WRPWvDMBRF9_wKoTkY2cGk8VZKhw6BgEuHLkaNXlOBvpCe0piQ_15JtRNoqMZzLvcK3nlB0qNO8fHgbTRiEBw57Qh9_QINgeyuhmRD4OSsRxCkZhVbVw1rWsI2Xd12LaPLu7Yj-CCtyYUPVVNdI2Gf61-MgFNy65lKHRVH6x-dm1391z1Z7awBg-HfyJuE73drda5mbLKYF7dWQKLnggoW3OOAo8uYgol6KMFB5-TyljtyFUsmjAFB02Iuc7d1cl--82xEL8vG5s71mLYm20w2BthyBC-5WiX8yVWAm-rjx-8dZrW4_AALBabTsgEAAA==

/// Light [ColorScheme] made with FlexColorScheme v8.2.0.
/// Requires Flutter 3.22.0 or later.
const ColorScheme lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  // Deep teal: >=4.5:1 as text on every light surface and under white text
  // (the brand teal #009688 stays on the launcher icon and splash).
  primary: Color(0xFF00736A),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFB2DFDB),
  onPrimaryContainer: Color(0xFF000000),
  primaryFixed: Color(0xFFE0F2F1),
  primaryFixedDim: Color(0xFFB2DFDB),
  onPrimaryFixed: Color(0xFF004D40),
  onPrimaryFixedVariant: Color(0xFF00695C),
  secondary: Color(0xFFFF4F58),
  onSecondary: Color(0xFF000000),
  secondaryContainer: Color(0xFFFFDAD7),
  onSecondaryContainer: Color(0xFF000000),
  secondaryFixed: Color(0xFFF7DFE0),
  secondaryFixedDim: Color(0xFFEABCBF),
  onSecondaryFixed: Color(0xFFA60008),
  onSecondaryFixedVariant: Color(0xFFB3060E),
  tertiary: Color(0xFFBF4A50),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFFCBDBD),
  onTertiaryContainer: Color(0xFF000000),
  tertiaryFixed: Color(0xFFF0D8DA),
  tertiaryFixedDim: Color(0xFFE0B0B3),
  onTertiaryFixed: Color(0xFF571F22),
  onTertiaryFixedVariant: Color(0xFF642427),
  error: Color(0xFFB00020),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFCD9DF),
  onErrorContainer: Color(0xFF000000),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF000000),
  surfaceDim: Color(0xFFE0E0E0),
  surfaceBright: Color(0xFFFDFDFD),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF8F8F8),
  surfaceContainer: Color(0xFFF3F3F3),
  surfaceContainerHigh: Color(0xFFEDEDED),
  surfaceContainerHighest: Color(0xFFE7E7E7),
  onSurfaceVariant: Color(0xFF000000),
  outline: Color(
    0xFF666666,
  ), // Also used for secondary text: >=4.5:1 on every light surface (WCAG AA)
  outlineVariant: Color(0xFFD1D1D1),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFF121212),
  onInverseSurface: Color(0xFFFFFFFF),
  inversePrimary: Color(0xFFB2DFDB),
  surfaceTint: Color(0xFF00736A),
);

/// Soft Dark [ColorScheme] - A softer, more readable dark theme.
/// Requires Flutter 3.22.0 or later.
/// Follows WCAG AA contrast requirements for text and interactive elements.
const ColorScheme darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF80CBC4),
  onPrimary: Color(0xFF003D36),
  primaryContainer: Color(0xFF00695C),
  onPrimaryContainer: Color(0xFFFFFFFF),
  primaryFixed: Color(0xFFE0F2F1),
  primaryFixedDim: Color(0xFFB2DFDB),
  onPrimaryFixed: Color(0xFF004D40),
  onPrimaryFixedVariant: Color(0xFF00695C),
  secondary: Color(0xFFFC6E75),
  onSecondary: Color(0xFF000000),
  secondaryContainer: Color(0xFF92001A),
  onSecondaryContainer: Color(0xFFFFFFFF),
  secondaryFixed: Color(0xFFF7DFE0),
  secondaryFixedDim: Color(0xFFEABCBF),
  onSecondaryFixed: Color(0xFFA60008),
  onSecondaryFixedVariant: Color(0xFFB3060E),
  tertiary: Color(0xFFF75F67),
  onTertiary: Color(0xFF000000),
  tertiaryContainer: Color(0xFF580810),
  onTertiaryContainer: Color(0xFFFFFFFF),
  tertiaryFixed: Color(0xFFF0D8DA),
  tertiaryFixedDim: Color(0xFFE0B0B3),
  onTertiaryFixed: Color(0xFF571F22),
  onTertiaryFixedVariant: Color(0xFF642427),
  // Destructive text ("Delete group") sits on raised dark cards: #CF6679
  // read 3.5:1 there; this keeps the hue at >=4.7:1 on every dark surface.
  error: Color(0xFFE57F91),
  onError: Color(0xFF000000),
  errorContainer: Color(0xFFB1384E),
  onErrorContainer: Color(0xFFFFFFFF),
  // Soft dark base colors for improved readability
  surface: Color(0xFF181A1B), // Soft dark background
  onSurface: Color(0xFFEAEAEA), // Primary text - WCAG AA compliant
  surfaceDim: Color(0xFF131415), // Slightly darker than surface
  surfaceBright: Color(0xFF2F3132), // Brighter surface for elevated elements
  surfaceContainerLowest: Color(0xFF0E0F10), // Darkest container
  surfaceContainerLow: Color(0xFF1D1F20), // Low elevation container
  surfaceContainer: Color(0xFF242627), // Card/container background
  surfaceContainerHigh: Color(0xFF2A2C2D), // High elevation container
  surfaceContainerHighest: Color(0xFF313334), // Highest elevation container
  onSurfaceVariant: Color(0xFFA0A0A0), // Secondary text - WCAG AA compliant
  outline: Color(
    0xFFA0A0A0,
  ), // Also secondary text: >=4.5:1 on every dark surface/container (WCAG AA)
  outlineVariant: Color(0xFF5A5A5A), // Subtle outline variant
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFFFFFFFF),
  onInverseSurface: Color(0xFF121212),
  inversePrimary: Color(0xFF00736A),
  surfaceTint: Color(0xFF80CBC4),
);

/// Semantic status colors not covered by the generated Material 3
/// [ColorScheme]. Values are chosen for >=4.5:1 contrast against their
/// paired `onX` color, verified against both [lightColorScheme].surface and
/// [darkColorScheme].surface.
extension CaravellaSemanticColors on ColorScheme {
  Color get success => brightness == Brightness.dark
      ? const Color(0xFF81C995)
      : const Color(0xFF2E7D32);
  Color get onSuccess => brightness == Brightness.dark
      ? const Color(0xFF0B3818)
      : const Color(0xFFFFFFFF);
  Color get warning => brightness == Brightness.dark
      ? const Color(0xFFFFCC80)
      : const Color(0xFF9C6D00);
  Color get onWarning => brightness == Brightness.dark
      ? const Color(0xFF4A2F00)
      : const Color(0xFFFFFFFF);

  /// Fill for elements that should stand out *above* the page background
  /// (`surfaceContainer`): group avatars without a color, the group page's
  /// round action buttons, group cards without a photo or color.
  /// `surfaceContainerLowest` does that in the light theme (white on light
  /// grey) but is near-black in the dark theme, so those elements read as
  /// holes in the page; the dark theme lifts them one step lighter instead.
  Color get raisedSurface => brightness == Brightness.dark
      ? surfaceContainerHighest
      : surfaceContainerLowest;

  /// The budget ring and bars while within the budget: a calm grey, so
  /// colour only shows up when it matters ([budgetOver]). >=3:1 on
  /// [raisedSurface].
  Color get budgetFill => brightness == Brightness.dark
      ? const Color(0xFFA0A0A0)
      : const Color(0xFF666666);

  /// The empty part of the budget ring and bars.
  Color get budgetTrack => brightness == Brightness.dark
      ? const Color(0xFF4A4C4D)
      : const Color(0xFFE3E3E3);

  /// The budget ring and bars once over the budget: a muted amber, never
  /// red (going over isn't an error). >=3:1 on [raisedSurface]: the same
  /// hue, darker in the light theme.
  Color get budgetOver => brightness == Brightness.dark
      ? const Color(0xFFC8A06A)
      : const Color(0xFF9A7642);

  /// Text saying how much went over the budget. >=4.5:1 on [surface].
  Color get onBudgetOver => brightness == Brightness.dark
      ? const Color(0xFFC8A06A)
      : const Color(0xFF5E4A2C);
}

class CaravellaThemes {
  // TextTheme ottimizzato
  static TextTheme _createTextTheme(
    ColorScheme colorScheme, {
    String? family = AppTypography.fontFamily,
    String? amountFamily = AppTypography.fontFamily,
  }) {
    // Amounts (CurrencyDisplay, the amount field) use the display styles:
    // their family is the figures' one (#874).
    final amounts = TextStyle(fontFamily: amountFamily);
    return TextTheme(
          // Headlines
          headlineLarge: TextStyle(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
            fontSize: 32,
          ),
          headlineMedium: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
            fontSize: 28,
          ),
          headlineSmall: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
            fontSize: 24,
          ),

          // Titles
          titleLarge: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
            fontSize: 22,
          ),
          titleMedium: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
            fontSize: 16,
          ),
          titleSmall: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
            fontSize: 14,
          ),

          // Body
          bodyLarge: TextStyle(
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurface,
            fontSize: 16,
          ),
          bodyMedium: TextStyle(
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurface,
            fontSize: 14,
          ),
          bodySmall: TextStyle(
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),

          // Labels
          labelLarge: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
            fontSize: 14,
          ),
          labelMedium: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
          labelSmall: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        )
        .apply(fontFamily: family)
        .copyWith(
          displayLarge: amounts,
          displayMedium: amounts,
          displaySmall: amounts,
        );
  }

  // Helper method to create theme with dynamic or fallback color scheme
  static ThemeData _createThemeData({
    required ColorScheme colorScheme,
    required ColorScheme fallbackColorScheme,
    AppFont font = AppFont.caravella,
    AmountFigures figures = AmountFigures.normal,
  }) {
    final family = AppTypography.familyOf(font);
    TextTheme textTheme(ColorScheme scheme) => _createTextTheme(
      scheme,
      family: family,
      amountFamily: AppTypography.amountFamilyOf(font, figures),
    );
    // Ensure surface containers have distinct values
    // If dynamic color doesn't provide them, use fallback values
    final scheme = colorScheme.copyWith(
      surfaceContainerLowest:
          colorScheme.surfaceContainerLowest != colorScheme.surface
          ? colorScheme.surfaceContainerLowest
          : fallbackColorScheme.surfaceContainerLowest,
      surfaceContainerLow:
          colorScheme.surfaceContainerLow != colorScheme.surface
          ? colorScheme.surfaceContainerLow
          : fallbackColorScheme.surfaceContainerLow,
      surfaceContainer: colorScheme.surfaceContainer != colorScheme.surface
          ? colorScheme.surfaceContainer
          : fallbackColorScheme.surfaceContainer,
      surfaceContainerHigh:
          colorScheme.surfaceContainerHigh != colorScheme.surface
          ? colorScheme.surfaceContainerHigh
          : fallbackColorScheme.surfaceContainerHigh,
      surfaceContainerHighest:
          colorScheme.surfaceContainerHighest != colorScheme.surface
          ? colorScheme.surfaceContainerHighest
          : fallbackColorScheme.surfaceContainerHighest,
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: family,
      textTheme: textTheme(scheme),
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      // Round floating buttons everywhere, like the "+" beside the floating
      // navigation.
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: CircleBorder(),
      ),
      // Bottom sheets on the pages' grey, with white cards inside.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        modalBackgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: scheme.surfaceTint,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        titleTextStyle: textTheme(
          scheme,
        ).titleLarge?.copyWith(color: scheme.onSurface),
        contentTextStyle: textTheme(
          scheme,
        ).bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: false,
        // `outline`, not `outlineVariant`: the underline is what identifies
        // the field, so it needs >=3:1 non-text contrast (WCAG 1.4.11).
        border: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.outline, width: 1),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.outline, width: 1),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        disabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: scheme.outline.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        errorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.error, width: 0.5),
        ),
        focusedErrorBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: scheme.error, width: 1),
        ),
        hintStyle: TextStyle(
          color: scheme.outline,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: FormTheme.standardContentPadding,
      ),
    );
  }

  // Create light theme with optional dynamic colors
  static ThemeData createLightTheme({
    ColorScheme? dynamicColorScheme,
    AppFont font = AppFont.caravella,
    AmountFigures figures = AmountFigures.normal,
  }) {
    final colorScheme = dynamicColorScheme ?? lightColorScheme;
    return _createThemeData(
      colorScheme: colorScheme,
      fallbackColorScheme: lightColorScheme,
      font: font,
      figures: figures,
    );
  }

  // Create dark theme with optional dynamic colors
  static ThemeData createDarkTheme({
    ColorScheme? dynamicColorScheme,
    AppFont font = AppFont.caravella,
    AmountFigures figures = AmountFigures.normal,
  }) {
    final colorScheme = dynamicColorScheme ?? darkColorScheme;
    return _createThemeData(
      colorScheme: colorScheme,
      fallbackColorScheme: darkColorScheme,
      font: font,
      figures: figures,
    );
  }

  static final ThemeData light = createLightTheme();

  static final ThemeData dark = createDarkTheme();
}
