import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One entry of [showAnchoredMenu].
typedef MenuChoice = ({
  String label,
  IconData? icon,
  bool selected,
  VoidCallback onTap,
});

/// A small menu under [anchor], over the page: nothing in it moves. It is a
/// route, unlike a [MenuAnchor]'s, so Back closes it and not the page.
Future<void> showAnchoredMenu(
  BuildContext anchor,
  List<MenuChoice> choices, {
  bool atEnd = false,
}) async {
  final box = anchor.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(anchor).overlay!.context.findRenderObject()! as RenderBox;
  final at = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  final color = Theme.of(anchor).colorScheme.primary;
  final chosen = await showMenu<int>(
    context: anchor,
    position: RelativeRect.fromLTRB(
      atEnd ? at.right : at.left,
      at.bottom,
      atEnd ? overlay.size.width - at.right : overlay.size.width - at.left,
      0,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    items: [
      for (final (i, c) in choices.indexed)
        PopupMenuItem(
          value: i,
          height: 52,
          child: Semantics(
            selected: c.selected,
            child: Row(
              children: [
                if (c.icon case final icon?) ...[
                  Icon(icon, size: 22),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(child: Text(c.label)),
                if (c.selected) Icon(Icons.check_rounded, color: color),
              ],
            ),
          ),
        ),
    ],
  );
  if (chosen != null) choices[chosen].onTap();
}
