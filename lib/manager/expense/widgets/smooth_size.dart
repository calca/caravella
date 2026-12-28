import 'package:material_ui/material_ui.dart';

/// Grows and shrinks with its content instead of jumping (at once where the
/// system turns animations off).
class SmoothSize extends StatelessWidget {
  final Widget child;

  const SmoothSize({super.key, required this.child});

  static const _duration = Duration(milliseconds: 240);

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: _duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}
