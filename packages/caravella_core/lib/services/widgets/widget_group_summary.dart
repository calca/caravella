/// What the Android home widget shows for a group (#863, canvas board
/// Widget27A): how much the group has spent in all, big, and today, as the
/// group's card in Home. Worked out by the app (which knows the language,
/// the currency and the group's colors) and saved for the widget, which only
/// draws it.
class WidgetGroupSummary {
  final String groupId;
  final String title;

  /// The total, split for drawing the decimals smaller: "1354" and
  /// ",80 €" (the whole amount is [totalWhole] followed by [totalFraction]).
  final String totalWhole;
  final String totalFraction;

  /// The total rounded to the unit, for the 1×1 widget: "1355 €".
  final String totalShort;

  /// What was spent today, "140,50 €"; empty when nothing was spent on
  /// [todayDate].
  final String today;

  /// "Today": the faint word before [today] in the line under the total
  /// (canvas WidgetTodayB).
  final String todayCaption;

  /// The day [today] is for, "2026-12-15": after midnight the widget shows
  /// [nothing] without waiting for the app.
  final String todayDate;

  /// Shown after [todayCaption] when nothing was spent today.
  static const String nothing = '—';

  /// Background and text colors (ARGB) for the light and the dark theme,
  /// used when there's no [photoPath].
  final int tintLight;
  final int tintDark;
  final int textLight;
  final int textDark;

  /// A copy of the group's photo sized for the widget, or null.
  final String? photoPath;

  /// The latest expenses, newest first (at most [recentCount]), for the
  /// widgets tall and wide enough to list them.
  final List<WidgetRecentExpense> recent;

  static const int recentCount = 4;

  const WidgetGroupSummary({
    required this.groupId,
    required this.title,
    required this.totalWhole,
    required this.totalFraction,
    required this.totalShort,
    required this.today,
    required this.todayCaption,
    required this.todayDate,
    required this.tintLight,
    required this.tintDark,
    required this.textLight,
    required this.textDark,
    this.photoPath,
    this.recent = const [],
  });

  /// The whole total, "1354,80 €".
  String get total => '$totalWhole$totalFraction';

  /// The value after [todayCaption] on [now]'s day: [today], or [nothing]
  /// when nothing was spent or [todayDate] is another day.
  String todayValue(DateTime now) {
    final date =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    return today.isNotEmpty && date == todayDate ? today : nothing;
  }

  /// The key the widget reads it from.
  static String keyFor(String groupId) => 'group_$groupId';

  Map<String, dynamic> toJson() => {
    'title': title,
    'totalWhole': totalWhole,
    'totalFraction': totalFraction,
    'totalShort': totalShort,
    'today': today,
    'todayCaption': todayCaption,
    'todayDate': todayDate,
    'tintLight': tintLight,
    'tintDark': tintDark,
    'textLight': textLight,
    'textDark': textDark,
    if (photoPath != null) 'photo': photoPath,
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
