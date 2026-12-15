import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:material_ui/material_ui.dart';

/// Which arrangement the home widget uses at a size (in dp), the same
/// breakpoints as `HomeWidgetProvider.kt` (#863, canvas WidgetResp).
enum WidgetLayout {
  /// 1×1: the total, rounded, and a short name.
  tiny,

  /// One cell tall, 2–4 wide: name and total, "+" at the end; from about
  /// three cells also the "today" pill.
  row,

  /// 2×2 to 3×3: name and "+" on top, the total big and the "today" pill
  /// at the bottom.
  square,

  /// 4×2 and larger: the square's content plus the latest expenses.
  large;

  /// One cell is 70–110 dp depending on the launcher and screen.
  static WidgetLayout of(Size size) {
    if (size.width < 120) return tiny;
    if (size.height < 130) return row;
    if (size.width >= 250) return large;
    return square;
  }
}

/// The steps the big amount's size goes down by when it doesn't fit: it is
/// never cut. The same steps and estimate as `HomeWidgetProvider.kt`.
const List<double> widgetAmountSteps = [30, 28, 24, 20, 17, 15];

/// The largest step, up to [max], at which [whole] then [fraction] (drawn
/// at 0.55 of it) fit in [width]: about 0.62 em per bold digit.
double widgetAmountSize(
  String whole,
  String fraction,
  double width,
  double max,
) {
  for (final step in widgetAmountSteps) {
    if (step > max) continue;
    if ((whole.length + fraction.length * 0.55) * 0.62 * step <= width) {
      return step;
    }
  }
  return widgetAmountSteps.last;
}

/// The Android system font, the one the home screen widget is drawn with.
const String widgetFontFamily = 'Roboto';

/// Width of the "today" pill's text, the same estimate (11 sp, bold).
double widgetPillWidth(String label) => label.length * 0.62 * 11 + 18;

/// Below this background opacity (percent) the wallpaper shows through:
/// the text is dark or white for the wallpaper, as Android says it is.
const int widgetReadableOpacity = 40;

/// The home widget as it will look, drawn in Flutter for the setup sheet's
/// live preview: the same content and breakpoints as the Glance widget.
class WidgetPreview extends StatelessWidget {
  final WidgetGroupSummary summary;

  /// Background opacity, 0–100.
  final int opacity;

  /// The widget's size on the launcher, in dp.
  final Size size;

  /// Whether the wallpaper wants dark text (Android's hint), for the text
  /// over a mostly see-through background.
  final bool darkWallpaperText;

  /// The "+" fill and text from the system palette, as the widget has them;
  /// null: the app's primary colors.
  final (Color, Color)? accent;

  const WidgetPreview({
    super.key,
    required this.summary,
    required this.opacity,
    required this.size,
    this.darkWallpaperText = false,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final alpha = opacity / 100;
    final readable = opacity >= widgetReadableOpacity;
    final photo = summary.photoPath;
    final onPhoto = photo != null && readable;
    final text = onPhoto
        ? Colors.white
        : !readable
        ? (darkWallpaperText ? const Color(0xFF1D1B20) : Colors.white)
        : Color(dark ? summary.textDark : summary.textLight);
    final plusBg = onPhoto
        ? Colors.white.withValues(alpha: .92)
        : accent?.$1 ?? scheme.primary;
    final plusFg = onPhoto
        ? const Color(0xFF1D1B20)
        : accent?.$2 ?? scheme.onPrimary;
    final layout = WidgetLayout.of(size);

    return SizedBox.fromSize(
      size: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photo != null)
              Opacity(
                opacity: alpha,
                child: Image.file(File(photo), fit: BoxFit.cover),
              )
            else
              ColoredBox(
                color: Color(
                  dark ? summary.tintDark : summary.tintLight,
                ).withValues(alpha: alpha),
              ),
            if (onPhoto)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x55000000),
                      Color(0x00000000),
                      Color(0x8C000000),
                    ],
                    stops: [0, .4, 1],
                  ),
                ),
              ),
            _content(layout, text, plusBg, plusFg),
          ],
        ),
      ),
    );
  }

  Widget _content(WidgetLayout layout, Color text, Color plusBg, Color plusFg) {
    // The widget draws with the system font (Glance), not the app's: the
    // preview uses it too, so names and the pill wrap where they really do.
    TextStyle style(double size, {bool bold = false}) => TextStyle(
      fontFamily: widgetFontFamily,
      color: text,
      fontSize: size,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      height: 1.15,
    );
    Widget plus(double d) => Container(
      width: d,
      height: d,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: plusBg, shape: BoxShape.circle),
      child: Text(
        '+',
        style: TextStyle(
          fontFamily: widgetFontFamily,
          color: plusFg,
          fontSize: d / 2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    // The total, its decimals and currency smaller, as in Home.
    Widget amount(double width, double max) {
      final size = widgetAmountSize(
        summary.totalWhole,
        summary.totalFraction,
        width,
        max,
      );
      // The step comes from an estimate; FittedBox also keeps it inside
      // the real room, never cut.
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: summary.totalWhole,
                style: style(size, bold: true),
              ),
              TextSpan(
                text: summary.totalFraction,
                style: style(size * .55, bold: true),
              ),
            ],
          ),
          maxLines: 1,
          softWrap: false,
        ),
      );
    }

    final todayText = summary.todayLabel(DateTime.now());
    final pillBg = text.withValues(alpha: .14);
    Widget pill() => Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        todayText,
        style: style(11, bold: true),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    switch (layout) {
      case WidgetLayout.tiny:
        return Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(summary.totalShort, style: style(15, bold: true)),
              ),
              Text(
                summary.title,
                style: style(10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      case WidgetLayout.row:
        // Name and total; the pill when about three cells leave room.
        final showPill = size.width >= 230;
        final room =
            size.width -
            26 -
            36 -
            8 -
            (showPill ? widgetPillWidth(todayText) + 8 : 0);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.title,
                      style: style(12, bold: true),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    amount(room, 22),
                  ],
                ),
              ),
              if (showPill) ...[pill(), const SizedBox(width: 8)],
              plus(36),
            ],
          ),
        );
      case WidgetLayout.square:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      summary.title,
                      style: style(14, bold: true),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  plus(36),
                ],
              ),
              const Spacer(),
              amount(size.width - 32, 30),
              const SizedBox(height: 8),
              pill(),
            ],
          ),
        );
      case WidgetLayout.large:
        // The square's top, then the latest expenses that fit, 26 dp each.
        final rows = ((size.height - 120) / 26).floor().clamp(
          0,
          summary.recent.length,
        );
        final room = size.width - 32 - 44 - 8 - widgetPillWidth(todayText) - 10;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.title,
                          style: style(14, bold: true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Flexible(child: amount(room, 28)),
                            const SizedBox(width: 10),
                            pill(),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  plus(44),
                ],
              ),
              const Spacer(),
              for (final r in summary.recent.take(rows))
                // No rules between the rows: the widget (Glance) has none.
                SizedBox(
                  height: 26,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.name,
                          style: style(12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(r.amount, style: style(12, bold: true)),
                    ],
                  ),
                ),
            ],
          ),
        );
    }
  }
}
