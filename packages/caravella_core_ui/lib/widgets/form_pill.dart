import 'package:material_ui/material_ui.dart';

import 'settings_list.dart';

import '../themes/app_radius.dart';
import '../themes/caravella_themes.dart';

/// How a [FormPill] looks.
enum FormPillStyle {
  /// A value that can be picked (raised surface, hairline border).
  normal,

  /// The picked value (filled in the text color, inverse label).
  selected,

  /// Something not set yet, to add (dashed border, muted label).
  add,
}

/// Soft-cornered chip used in forms: choices (who paid, category), set values
/// (date, place) and things still to add (dashed). Monochrome: an optional
/// [icon] or [leading] widget, then [label].
class FormPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? leading;
  final FormPillStyle style;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Spoken label when it should differ from [label] (e.g. "Date: today").
  final String? semanticsLabel;
  final String? tooltip;

  /// Icon after the label (e.g. a small × on a removable pill).
  final IconData? trailingIcon;

  /// Makes [trailingIcon] a button of its own, separate from [onTap]:
  /// 48dp, inside the pill, read as [trailingLabel] by screen readers.
  final VoidCallback? onTrailingTap;
  final String? trailingLabel;

  /// A value shown as it is, with no action (e.g. "Anna (you)" among the
  /// people): full strength instead of greyed out like a choice that can't
  /// be picked right now.
  final bool inert;

  const FormPill({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    this.style = FormPillStyle.normal,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
    this.tooltip,
    this.trailingIcon,
    this.onTrailingTap,
    this.trailingLabel,
    this.inert = false,
  });

  /// Visual height; the touch target adds [touchMargin] above and below
  /// (48dp in all), so laid out with no run spacing the pills sit 8dp apart.
  static const double height = 40;
  static const double touchMargin = 4;
  static const double cornerRadius = AppRadius.md;
  static const double touchTarget = height + touchMargin * 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final enabled = onTap != null;
    final selected = style == FormPillStyle.selected;
    final dashed = style == FormPillStyle.add;

    final background = switch (style) {
      FormPillStyle.selected => s.onSurface,
      FormPillStyle.normal => s.raisedSurface,
      FormPillStyle.add => Colors.transparent,
    };
    var foreground = switch (style) {
      FormPillStyle.selected => s.surface,
      FormPillStyle.normal => s.onSurface,
      FormPillStyle.add => s.onSurfaceVariant,
    };
    if (!enabled && !selected && !inert) {
      foreground = foreground.withValues(alpha: 0.6);
    }
    final borderColor = switch (style) {
      FormPillStyle.selected => s.onSurface,
      FormPillStyle.normal => s.outlineVariant.withValues(alpha: 0.6),
      // >=3:1 (WCAG 1.4.11) on the page and the cards; 0.7 read 2.9:1.
      FormPillStyle.add => s.outline.withValues(alpha: 0.85),
    };

    final hasLeading = leading != null || icon != null;
    final trailingButton = trailingIcon != null && onTrailingTap != null;
    final content = Padding(
      padding: EdgeInsets.only(
        left: hasLeading ? 6 : 14,
        right: trailingButton ? 0 : (trailingIcon != null ? 10 : 14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            SizedBox.square(dimension: 28, child: Center(child: leading)),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            SizedBox.square(
              dimension: 28,
              child: Icon(icon, size: 18, color: foreground),
            ),
            const SizedBox(width: 2),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          if (trailingButton)
            SizedBox(
              width: touchTarget,
              child: Icon(trailingIcon, size: 18, color: foreground),
            )
          else if (trailingIcon != null) ...[
            const SizedBox(width: 4),
            Icon(trailingIcon, size: 18, color: foreground),
          ],
        ],
      ),
    );

    final radius = BorderRadius.circular(cornerRadius);
    Widget pill = Material(
      color: background,
      shape: dashed
          ? RoundedRectangleBorder(borderRadius: radius)
          : RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: borderColor),
            ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          // 48 dp wide at least: a short pill ("+1") was 42.
          constraints: const BoxConstraints(
            minHeight: height,
            minWidth: touchTarget,
          ),
          child: Align(widthFactor: 1, heightFactor: 1, child: content),
        ),
      ),
    );
    if (dashed) {
      pill = CustomPaint(
        foregroundPainter: _DashedOutlinePainter(borderColor),
        child: pill,
      );
    }
    if (tooltip != null) pill = Tooltip(message: tooltip!, child: pill);

    final tappable = Semantics(
      button: enabled,
      selected: selected,
      // An inert pill is plain text to TalkBack, not a disabled button.
      enabled: inert ? null : enabled,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      // The margin around the pill is tappable too (48dp target).
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: touchMargin),
          child: pill,
        ),
      ),
    );
    if (!trailingButton) return tappable;

    // Over the pill rather than in it, so it takes the whole 48dp and the
    // pill's own tap stops where it starts.
    return Stack(
      children: [
        tappable,
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          width: touchTarget,
          child: Semantics(
            button: true,
            label: trailingLabel,
            onTap: onTrailingTap,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTrailingTap,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedOutlinePainter extends CustomPainter {
  final Color color;

  _DashedOutlinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect.deflate(0.5),
          const Radius.circular(FormPill.cornerRadius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const dash = 4.0, gap = 3.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutlinePainter old) => old.color != color;
}

/// Small uppercase label above a group of form pills or fields, like the
/// labels above [SettingsGroup] cards.
class FormSectionLabel extends StatelessWidget {
  final String label;

  /// A quiet text button at the end of the line ("Several people").
  final String? actionLabel;
  final VoidCallback? onAction;

  const FormSectionLabel(
    this.label, {
    super.key,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Semantics(
      header: true,
      child: Text(label.toUpperCase(), style: SettingsLabel.styleOf(theme)),
    );
    if (actionLabel case final action?) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: text),
            const SizedBox(width: 8),
            Flexible(
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(left: 8),
                  minimumSize: const Size(48, 48),
                ),
                child: Text(action, textAlign: TextAlign.end),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      // On the same line as the pills and fields under it.
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: text,
    );
  }
}
