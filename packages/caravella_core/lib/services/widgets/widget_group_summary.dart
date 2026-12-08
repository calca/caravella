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

  /// The caption naming the other person when there's only one to settle
  /// with ("you owe Marco", "Marco owes you"), for the wider widgets; empty
  /// otherwise.
  final String detail;

  /// The latest expenses, newest first (at most [recentCount]), for the
  /// widgets tall and wide enough to list them.
  final List<WidgetRecentExpense> recent;

  static const int recentCount = 4;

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
    this.detail = '',
    this.recent = const [],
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
    if (detail.isNotEmpty) 'detail': detail,
    'recent': [for (final r in recent) r.toJson()],
  };
}

/// One line of the widget's list: the expense's name and its amount,
/// formatted by the app.
class WidgetRecentExpense {
  final String name;
  final String amount;

  const WidgetRecentExpense({required this.name, required this.amount});

  Map<String, dynamic> toJson() => {'name': name, 'amount': amount};
}
