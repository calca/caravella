package io.caravella.egm

import android.app.WallpaperColors
import android.app.WallpaperManager
import android.content.Context
import android.os.Build
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.unit.ColorProvider
import androidx.glance.color.ColorProvider as GlanceDayNightColorProvider

// Design tokens (spacing, radii, text sizes) for the widget's Compose/Glance
// layouts, kept separate from HomeWidgetProvider.kt's rendering logic.

// 1x1's own inset — kept separate from the 2x2 cell's so enlarging one doesn't
// eat into the much smaller 1x1 cell's already-tight content area.
internal val WidgetCompactPadding = 6.dp
internal val WidgetOuterRadius = 24.dp

// The 2x2 layout's "+" (#863): round, top-end of the cell, next to the
// group's name. Close to Android's 48dp minimum touch target.
internal val WidgetCtaButtonSize = 44.dp
internal val WidgetCtaButtonTextSize = 22.sp

/**
 * Creates a [ColorProvider] that resolves to [day] in light mode and [night] in dark mode.
 *
 * Delegates to Glance's own `androidx.glance.color.ColorProvider(day, night)` rather than a
 * hand-rolled [ColorProvider] implementation: Glance's RemoteViews translator
 * (`ApplyModifiersKt`) only recognizes its own internal color-provider types when resolving
 * `background()`/text-color modifiers — anything else silently falls through with an
 * "Unexpected background/text color modifier" log line and the modifier is dropped entirely.
 * A previous hand-rolled `DayNightColorProvider` class here (same name, different type than
 * Glance's own) hit exactly that fallback, which is why the widget's background and every
 * themed text color rendered as if unset on every device, regardless of host/launcher.
 */
internal fun ColorProvider(day: Color, night: Color): ColorProvider {
    return GlanceDayNightColorProvider(day, night)
}

// Base widget container surface, matching the app's own brand surface tones
// (packages/caravella_core_ui/lib/themes/caravella_themes.dart).
// 10% transparent (0xE6 = 90% alpha) for a subtle frosted look over the
// wallpaper. Safe to do now that the widget actually renders its background at
// all — see the ColorProvider fix below; an earlier attempt at this same
// effect (same 0xE6 value) shipped back when the real bug was full
// transparency on every device, made it impossible to tell intended alpha
// from the bug, and was reverted to fully opaque as a debugging step.
internal val WidgetSurfaceLight = Color(0xE6FFFFFF)
internal val WidgetSurfaceDark = Color(0xE6181A1B)

internal val EmphasisTextColor = ColorProvider(
    Color(0xFF1D1A24), // Light mode
    Color(0xFFF4EEFF), // Dark mode
)

/** The "today" pill's fill on the plain surface: [EmphasisTextColor], faint. */
internal val EmphasisPillColor = ColorProvider(
    Color(0x241D1A24),
    Color(0x24F4EEFF),
)

// Static palette used when Material You dynamic color isn't available (API <31,
// or the system theme can't be resolved for some reason) — the app's own teal
// brand colors (packages/caravella_core_ui/lib/themes/caravella_themes.dart),
// so the widget matches the rest of the app instead of a generic Material purple.
private val FallbackCtaButtonSurface = ColorProvider(
    Color(0xFF009688), // Light mode (primary)
    Color(0xFF80CBC4), // Dark mode (primary)
)

private val FallbackCtaButtonTextColor = ColorProvider(
    Color(0xFFFFFFFF), // Light mode (onPrimary)
    Color(0xFF003D36), // Dark mode (onPrimary)
)

/** The widget's branded accent surfaces: the 2x2 layout's "+" button. */
internal data class WidgetAccentColors(
    val ctaSurface: ColorProvider,
    val ctaText: ColorProvider,
)

private val FallbackWidgetAccentColors = WidgetAccentColors(
    ctaSurface = FallbackCtaButtonSurface,
    ctaText = FallbackCtaButtonTextColor,
)

/**
 * Resolves the widget's accent colors from the device's Material You wallpaper
 * palette (Android 12+), so the "+" button follows the user's
 * chosen system theme instead of a fixed color — matching the rest of the app,
 * which already supports dynamic color. Falls back to the static teal palette
 * on older Android versions, or if the system palette can't be resolved.
 */
internal fun widgetAccentColors(context: Context): WidgetAccentColors {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return FallbackWidgetAccentColors
    return try {
        val light = dynamicLightColorScheme(context)
        val dark = dynamicDarkColorScheme(context)
        WidgetAccentColors(
            ctaSurface = ColorProvider(day = light.primary, night = dark.primary),
            ctaText = ColorProvider(day = light.onPrimary, night = dark.onPrimary),
        )
    } catch (_: Exception) {
        FallbackWidgetAccentColors
    }
}

/**
 * The "+" colors [widgetAccentColors] gives, for the current day/night mode,
 * as ARGB: the setup's Flutter preview draws its "+" with them. Null before
 * Android 12 or if the system palette can't be resolved (the preview then
 * keeps the app's teal, which is the widget's fallback too).
 */
internal fun widgetAccentArgb(context: Context): Pair<Int, Int>? {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
    return try {
        val night = (context.resources.configuration.uiMode and
            android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
            android.content.res.Configuration.UI_MODE_NIGHT_YES
        val scheme = if (night) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        scheme.primary.toArgb() to scheme.onPrimary.toArgb()
    } catch (_: Exception) {
        null
    }
}

/**
 * Whether the wallpaper is light enough for dark text, as Android tells
 * launchers (Android 12+; false before, or when it can't tell). A widget
 * whose background is mostly see-through takes its text color from this.
 */
internal fun wallpaperPrefersDarkText(context: Context): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return false
    return try {
        val colors = WallpaperManager.getInstance(context)
            .getWallpaperColors(WallpaperManager.FLAG_SYSTEM) ?: return false
        colors.colorHints and WallpaperColors.HINT_SUPPORTS_DARK_TEXT != 0
    } catch (_: Exception) {
        false
    }
}

/** Text over the wallpaper: dark on a light one, else white. */
internal fun onWallpaperTextColor(context: Context): ColorProvider {
    val color = if (wallpaperPrefersDarkText(context)) Color(0xFF1D1B20) else Color.White
    return ColorProvider(color, color)
}

/** The "today" pill's fill over the wallpaper: the text color, faint. */
internal fun onWallpaperPillColor(context: Context): ColorProvider {
    val color = if (wallpaperPrefersDarkText(context)) Color(0x241D1B20) else Color(0x38FFFFFF)
    return ColorProvider(color, color)
}
