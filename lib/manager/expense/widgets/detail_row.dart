import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One row of the expense's Details (canvas D2-bis, 2026-12-09): the
/// detail's icon where a title used to be, then its content in full.
/// Tappable when [onTap] is set (the date, the place, a collapsed split).
class DetailRow extends StatelessWidget {
  final IconData icon;
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  /// Icon at the top, for content of several lines (the note, people).
  final bool alignTop;

  const DetailRow({
    super.key,
    required this.icon,
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.alignTop = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: alignTop
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.only(top: alignTop ? 2 : 0),
              child: ExcludeSemantics(
                child: Icon(icon, size: 22, color: s.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: child),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: semanticsLabel != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: row,
      ),
    );
  }
}

/// A row's main text and, under it, a quieter line.
class DetailText extends StatelessWidget {
  final String text;
  final String? sub;

  /// [sub] says what is wrong.
  final bool problem;

  const DetailText(this.text, {super.key, this.sub, this.problem = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (sub case final sub?)
          Text(
            sub,
            style: problem
                ? AppTextStyles.subtle(
                    context,
                  )?.copyWith(color: theme.colorScheme.error)
                : AppTextStyles.subtle(context),
          ),
      ],
    );
  }
}
