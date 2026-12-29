import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';

/// Coordinator for form scrolling logic
/// Manages GlobalKeys and calculates scroll positions to make fields visible
class FormScrollCoordinator {
  final ScrollController? _scrollController;
  final BuildContext _context;

  FormScrollCoordinator({
    required ScrollController? scrollController,
    required BuildContext context,
  }) : _scrollController = scrollController,
       _context = context;

  /// Scrolls so the whole field is visible: above the keyboard and above
  /// whatever sits under the scrolling area (the expense page's Save bar,
  /// which rises with the keyboard), and below the top. A field taller than
  /// the room is left where it is: the cursor is kept in view by itself.
  ///
  /// While [focus] is on the field it is done again whenever the room gets
  /// smaller or the field taller: a keyboard can take a second to rise, and
  /// a note grows as it is written.
  void scrollToField(GlobalKey? fieldKey, {FocusNode? focus}) {
    if (fieldKey == null) return;
    _following = fieldKey;
    _room = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reveal(fieldKey);
      if (focus != null) _follow(fieldKey, focus);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  GlobalKey? _following;
  ({double bottom, double height, double extent})? _room;

  /// Looks after each frame that is drawn anyway (it asks for none).
  void _follow(GlobalKey fieldKey, FocusNode focus) {
    if (_following != fieldKey || !focus.hasFocus || !_context.mounted) return;
    final before = _room;
    final now = _measure(fieldKey);
    _room = now;
    if (before != null &&
        now != null &&
        (now.bottom < before.bottom ||
            now.height > before.height ||
            now.extent > before.extent)) {
      _reveal(fieldKey);
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _follow(fieldKey, focus),
    );
  }

  /// Where the visible part of the scrolling area ends, how tall the field
  /// is and how far the page can scroll.
  ({double bottom, double height, double extent})? _measure(GlobalKey key) {
    final controller = _scrollController;
    final ctx = key.currentContext;
    if (controller == null || !controller.hasClients || ctx == null) {
      return null;
    }
    final field = ctx.findRenderObject() as RenderBox?;
    final view = _visibleArea(ctx);
    if (field == null || !field.attached || view == null) return null;
    return (
      bottom: view.bottom,
      height: field.size.height,
      extent: controller.position.maxScrollExtent,
    );
  }

  /// The part of the scrolling area above the keyboard, on screen.
  ({double top, double bottom})? _visibleArea(BuildContext ctx) {
    final viewport =
        Scrollable.maybeOf(ctx)?.context.findRenderObject() as RenderBox?;
    if (viewport == null || !viewport.attached) return null;
    final top = viewport.localToGlobal(Offset.zero).dy;
    final keyboardTop =
        MediaQuery.sizeOf(_context).height -
        MediaQuery.viewInsetsOf(_context).bottom;
    return (
      top: top,
      bottom: math.min(top + viewport.size.height, keyboardTop),
    );
  }

  /// The form is gone: nothing to follow.
  void dispose() => _following = null;

  void _reveal(GlobalKey fieldKey) {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final ctx = fieldKey.currentContext;
    if (ctx == null || !_context.mounted) return;
    try {
      final field = ctx.findRenderObject() as RenderBox?;
      final view = _visibleArea(ctx);
      if (field == null || !field.attached || view == null) return;

      const margin = 12.0;
      final top = field.localToGlobal(Offset.zero).dy;
      final bottom = top + field.size.height;

      final highest = view.top + margin;
      final lowest = view.bottom - margin;
      if (field.size.height > lowest - highest) return;

      double delta = 0;
      if (bottom > lowest) delta = bottom - lowest;
      if (top < highest) delta = top - highest;
      if (delta.abs() < 2) return;

      final target = (controller.offset + delta).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      if ((target - controller.offset).abs() > 2) {
        controller.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      }
    } catch (e) {
      LoggerService.warning('Scroll adjust error: $e', name: 'ui.scroll');
    }
  }

  /// Determines which field currently has focus and scrolls to it
  void scrollToFocusedField(Map<FocusNode, GlobalKey> focusKeyMap) {
    GlobalKey? focusedKey;

    for (final entry in focusKeyMap.entries) {
      if (entry.key.hasFocus) {
        focusedKey = entry.value;
        break;
      }
    }

    if (focusedKey != null) {
      scrollToField(focusedKey);
    }
  }

  /// Checks if a context contains the given focus node
  static bool contextContainsFocus(BuildContext context, FocusNode focus) {
    try {
      void visitor(Element element) {
        final widget = element.widget;
        if (widget is Focus && widget.focusNode == focus) {
          throw true; // Found it, break traversal
        }
        element.visitChildren(visitor);
      }

      context.visitChildElements(visitor);
      return false;
    } catch (e) {
      return e == true;
    }
  }
}
