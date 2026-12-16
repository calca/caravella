import 'package:material_ui/material_ui.dart';

import '../themes/caravella_themes.dart';
import 'floating_nav_bar.dart';

/// One choice of [showFloatingActionMenu].
class FloatingActionMenuItem<T> {
  final IconData icon;
  final String label;
  final T value;

  const FloatingActionMenuItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}

/// Opens the round action button of a [FloatingNavBar] into [items]: they
/// rise above it, the page fades back, a tap outside closes them. Returns
/// the chosen value, or null. Instead of a sheet from the bottom when a
/// destination has two primary actions (Groups: new group, join one).
Future<T?> showFloatingActionMenu<T>({
  required BuildContext context,
  required List<FloatingActionMenuItem<T>> items,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Theme.of(
      context,
    ).colorScheme.surfaceContainer.withValues(alpha: 0.86),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (context, _, _) => _FloatingActionMenu<T>(items: items),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      ),
    ),
  );
}

class _FloatingActionMenu<T> extends StatelessWidget {
  final List<FloatingActionMenuItem<T>> items;

  const _FloatingActionMenu({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final bottom =
        MediaQuery.paddingOf(context).bottom + FloatingNavBar.reservedHeight;
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottom),
          // Every item as wide as the widest, icon and label at its start:
          // each one used to be as wide as its own label, three different
          // left edges (found on the phones, 2026-12-09).
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items) ...[
                  Material(
                    color: s.raisedSurface,
                    elevation: 3,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).pop(item.value),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 18, 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(item.icon, color: s.primary),
                              const SizedBox(width: 12),
                              Text(
                                item.label,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
