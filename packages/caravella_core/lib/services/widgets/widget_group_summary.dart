/// What the Android home widget shows for a group (#863), worked out by the
/// app (which knows the balances, the language and the group's colors) and
/// saved for the widget, which only draws it.
class WidgetGroupSummary {
  final String groupId;
  final String title;

  /// The big line: "+40,00 €", "−12,00 €", "Settled", or the group's total.
  final String headline;

  /// Under it: "they owe you", "you owe", "in total"; empty when settled.
  final String caption;

  /// Background and text colors (ARGB) for the light and the dark theme,
  /// used when there's no [photoPath].
  final int tintLight;
  final int tintDark;
  final int textLight;
  final int textDark;

  /// A copy of the group's photo sized for the widget, or null.
  final String? photoPath;

  const WidgetGroupSummary({
    required this.groupId,
    required this.title,
    required this.headline,
    required this.caption,
    required this.tintLight,
    required this.tintDark,
    required this.textLight,
    required this.textDark,
    this.photoPath,
  });

  /// The key the widget reads it from.
  static String keyFor(String groupId) => 'group_$groupId';

  Map<String, dynamic> toJson() => {
    'title': title,
    'headline': headline,
    'caption': caption,
    'tintLight': tintLight,
    'tintDark': tintDark,
    'textLight': textLight,
    'textDark': textDark,
    if (photoPath != null) 'photo': photoPath,
  };
}
