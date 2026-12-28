import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import '../themes/caravella_themes.dart';

/// Two-letter initials of a person's name, as the avatars show them: first
/// and last word ("John Doe" -> "JD"), else the first two letters ("Gigi" ->
/// "GI"), uppercase.
String nameInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r"\s+"))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final initials = parts.length >= 2
      ? '${parts.first.characters.first}${parts.last.characters.first}'
      : parts.first.characters.take(2).toString();
  return initials.toUpperCase();
}

/// Circular avatar showing a participant's initials.
class ParticipantAvatar extends StatelessWidget {
  final ExpenseParticipant participant;
  final double size;

  /// Set when the participant's name is already shown next to the avatar, so
  /// screen readers don't announce it twice.
  final bool decorative;
  const ParticipantAvatar({
    super.key,
    required this.participant,
    required this.size,
    this.decorative = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final initials = nameInitials(participant.name);

    // Screen readers announce the participant's name, not the initials.
    return Semantics(
      label: decorative ? null : participant.name,
      excludeSemantics: true,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: colorScheme.surfaceContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        child: Text(
          initials,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
            fontSize: size * 0.4,
          ),
        ),
      ),
    );
  }
}

/// Who paid an expense, in the room of one [ParticipantAvatar] of [size]
/// (canvas Split28Avatar): two people as two smaller overlapping avatars,
/// from three on the first and how many more ("+2").
class PayersAvatar extends StatelessWidget {
  /// Who paid the most first; at least one.
  final List<ExpenseParticipant> payers;
  final double size;

  /// What screen readers say: the names, in the app's language.
  final String? semanticLabel;

  const PayersAvatar({
    super.key,
    required this.payers,
    required this.size,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (payers.length == 1) {
      return ParticipantAvatar(participant: payers.first, size: size);
    }
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    // Small enough that the one in front leaves the other's letters free.
    final small = size * 0.6;
    // Parts it from the one behind.
    const ring = 1.5;
    final others = payers.length - 1;
    return Semantics(
      label: semanticLabel ?? payers.map((p) => p.name).join(', '),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ParticipantAvatar(participant: payers.first, size: small),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(ring),
                decoration: BoxDecoration(
                  color: s.raisedSurface,
                  shape: BoxShape.circle,
                ),
                child: others == 1
                    ? ParticipantAvatar(participant: payers.last, size: small)
                    : CircleAvatar(
                        radius: small / 2,
                        backgroundColor: s.onSurface,
                        child: Text(
                          '+$others',
                          textScaler: TextScaler.noScaling,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: s.raisedSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: small * 0.4,
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular avatar showing an expense group's initials, colored from its
/// palette index (or a legacy raw ARGB value).
class ExpenseGroupAvatar extends StatelessWidget {
  final ExpenseGroup trip;
  final double size;
  final Color? backgroundColor;
  const ExpenseGroupAvatar({
    super.key,
    required this.trip,
    required this.size,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Resolve color from palette index or use legacy color value
    Color bgColor;
    if (trip.color != null) {
      if (ExpenseGroupColorPalette.isLegacyColorValue(trip.color)) {
        // Legacy ARGB value - use as-is
        bgColor = Color(trip.color!);
      } else {
        // New palette index - resolve to theme-aware color
        bgColor =
            ExpenseGroupColorPalette.resolveColor(trip.color, colorScheme) ??
            (backgroundColor ?? colorScheme.raisedSurface);
      }
    } else {
      bgColor = backgroundColor ?? colorScheme.raisedSurface;
    }
    final initials = trip.title.length >= 2
        ? trip.title.substring(0, 2).toUpperCase()
        : trip.title.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: Border.all(
          color: colorScheme.outline.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      // Decorative: every caller shows the group title next to the avatar,
      // so the initials would only be read as stray letters.
      child: ExcludeSemantics(
        child: Center(
          child: Text(
            initials,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: size * 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
