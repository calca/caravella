import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The white card of the expense's details and of their sheets: rows
/// divided by thin lines, which grows smoothly.
class DetailsCard extends StatelessWidget {
  final List<Widget> children;

  const DetailsCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(24);
    return CardOutline(
      borderRadius: radius,
      child: Material(
        color: theme.colorScheme.raisedSurface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in children.indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: CardOutline.colorFor(theme.brightness),
                  ),
                row,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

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

  /// An arrow at the end: a tap opens a sheet.
  final bool chevron;

  const DetailRow({
    super.key,
    required this.icon,
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.alignTop = false,
    this.chevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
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
            if (chevron)
              Icon(Icons.chevron_right_rounded, color: s.onSurfaceVariant),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    final tappable = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: row,
    );
    // One button for screen readers, read as its texts or [semanticsLabel].
    return semanticsLabel == null
        ? MergeSemantics(child: Semantics(button: true, child: tappable))
        : Semantics(
            button: true,
            label: semanticsLabel,
            onTap: onTap,
            excludeSemantics: true,
            child: tappable,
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
