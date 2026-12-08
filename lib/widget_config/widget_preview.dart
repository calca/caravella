import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Which arrangement the home widget uses at a size (in dp), the same
/// breakpoints as `HomeWidgetProvider.kt` (#863, canvas WidgetResp).
enum WidgetLayout {
  /// 1×1: the balance and a short name.
  tiny,

  /// One cell tall, 2–4 wide: name and balance, "+" at the end.
  row,

  /// 2×2: name and "+" on top, the balance big at the bottom.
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

  const WidgetPreview({
    super.key,
    required this.summary,
    required this.opacity,
    required this.size,
    this.darkWallpaperText = false,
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
        : scheme.primary;
    final plusFg = onPhoto ? const Color(0xFF1D1B20) : scheme.onPrimary;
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
    TextStyle style(double size, {bool bold = false}) => TextStyle(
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
          color: plusFg,
          fontSize: d / 2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final headline = summary.headline.isEmpty
        ? summary.title
        : summary.headline;
    final caption = summary.caption;
    final detail = summary.detail.isNotEmpty ? summary.detail : caption;

    switch (layout) {
      case WidgetLayout.tiny:
        return Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(child: Text(headline, style: style(15, bold: true))),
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
        final wide = size.width >= 280;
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
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(headline, style: style(22, bold: true)),
                    ),
                  ],
                ),
              ),
              if (wide && detail.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    detail,
                    style: style(11),
                    textAlign: TextAlign.end,
                  ),
                ),
              plus(36),
            ],
          ),
        );
      case WidgetLayout.square:
      case WidgetLayout.large:
        final large = layout == WidgetLayout.large;
        final rows = large
            ? ((size.height - 120) / 26).floor().clamp(0, summary.recent.length)
            : 0;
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
                  plus(large ? 44 : 36),
                ],
              ),
              if (large) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(headline, style: style(28, bold: true)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        detail,
                        style: style(12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                for (final r in summary.recent.take(rows))
                  Container(
                    height: 26,
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: text.withValues(alpha: .15)),
                      ),
                    ),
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
              ] else ...[
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(headline, style: style(28, bold: true)),
                ),
                if (caption.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(caption, style: style(12)),
                  ),
              ],
            ],
          ),
        );
    }
  }
}
