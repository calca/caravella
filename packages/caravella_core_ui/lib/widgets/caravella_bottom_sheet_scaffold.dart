import 'package:material_ui/material_ui.dart';

/// The layout of every bottom sheet, in the app's style: a handle, a large
/// [title] with an optional [subtitle] line of context, then the content —
/// usually [SettingsGroup] cards of actions or a [showSelectionBottomSheet]
/// list — on the theme's sheet grey (`bottomSheetTheme`).
class CaravellaBottomSheetScaffold extends StatelessWidget {
  final String? title;

  /// A line of context under the title (e.g. a group's dates and people).
  final String? subtitle;
  final Widget child;
  final EdgeInsets padding;
  final double spacing;
  final bool scrollable;
  final bool showHandle;
  final ScrollController? scrollController;

  /// Beside the title, or under it where there is no room.
  final Widget? titleTrailing;

  /// Under the content and always in sight: with it the content scrolls by
  /// itself between the title and here, and the keyboard pushes both up.
  final Widget? footer;
  const CaravellaBottomSheetScaffold({
    super.key,
    this.title,
    this.subtitle,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 24),
    this.spacing = 12,
    this.scrollable = false,
    this.showHandle = true,
    this.scrollController,
    this.titleTrailing,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final heading = title == null
        ? null
        : Semantics(
            header: true,
            child: Text(
              title!,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHandle) ...[
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.outlineVariant.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
        // The grid of the pages: title at 20 (4 in), cards at 16.
        if (title != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titleTrailing == null)
                  heading!
                else
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [heading!, titleTrailing!],
                    ),
                  ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: spacing + 4),
        ],
        if (footer == null)
          child
        else ...[
          Flexible(
            child: SingleChildScrollView(
              controller: scrollController,
              child: child,
            ),
          ),
          const SizedBox(height: 14),
          footer!,
        ],
      ],
    );
    if (footer != null) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Padding(padding: padding, child: content),
        ),
      );
    }
    final padded = Padding(padding: padding, child: content);
    return SafeArea(
      top: false,
      child: scrollable
          ? SingleChildScrollView(controller: scrollController, child: padded)
          : padded,
    );
  }
}
