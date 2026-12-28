import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'expense_day_row.dart';

/// Expenses of a group as a sliver: one card per calendar week (Monday to
/// Sunday, newest first) with the week and, when it has more than one
/// expense, its total above it; each row
/// ([ExpenseDayRow]) shows its day like a calendar. Rows open
/// [onExpenseTap].
class WeekGroupedExpenseSliver extends StatelessWidget {
  final List<ExpenseDetails> expenses;
  final String currency;
  final void Function(ExpenseDetails) onExpenseTap;

  /// An expense just added: its row fades and slides in.
  final String? highlightedExpenseId;

  /// Expenses a sync just brought from another phone: they light up for a
  /// moment ([_Arrived]).
  final Set<String> arrivedExpenseIds;

  /// The group's people, to say who an expense is for (#733).
  final List<ExpenseParticipant> participants;

  /// How the group usually splits (#878).
  final GroupSplit? usualSplit;

  /// The ids of the expenses that repeat (#602), marked in the list.
  final Set<String> repeatingIds;

  const WeekGroupedExpenseSliver({
    super.key,
    required this.expenses,
    required this.currency,
    required this.onExpenseTap,
    this.highlightedExpenseId,
    this.arrivedExpenseIds = const {},
    this.participants = const [],
    this.usualSplit,
    this.repeatingIds = const {},
  });

  /// Expenses grouped by calendar day, days and expenses newest first.
  static List<(DateTime, List<ExpenseDetails>)> groupByDay(
    List<ExpenseDetails> expenses,
  ) {
    final sorted = [...expenses]..sort((a, b) => b.date.compareTo(a.date));
    final days = <(DateTime, List<ExpenseDetails>)>[];
    for (final e in sorted) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (days.isEmpty || days.last.$1 != day) days.add((day, []));
      days.last.$2.add(e);
    }
    return days;
  }

  /// Expenses grouped by week (starting Monday), weeks and expenses newest
  /// first.
  static List<(DateTime, List<ExpenseDetails>)> groupByWeek(
    List<ExpenseDetails> expenses,
  ) {
    final weeks = <(DateTime, List<ExpenseDetails>)>[];
    for (final (day, list) in groupByDay(expenses)) {
      final monday = day.subtract(Duration(days: day.weekday - 1));
      if (weeks.isEmpty || weeks.last.$1 != monday) weeks.add((monday, []));
      weeks.last.$2.addAll(list);
    }
    return weeks;
  }

  @override
  Widget build(BuildContext context) {
    final weeks = groupByWeek(expenses);
    return SliverList.builder(
      itemCount: weeks.length,
      itemBuilder: (context, i) => _WeekSection(
        weekStart: weeks[i].$1,
        expenses: weeks[i].$2,
        currency: currency,
        onExpenseTap: onExpenseTap,
        highlightedExpenseId: highlightedExpenseId,
        arrivedExpenseIds: arrivedExpenseIds,
        participants: participants,
        usualSplit: usualSplit,
        repeatingIds: repeatingIds,
      ),
    );
  }
}

class _WeekSection extends StatelessWidget {
  final DateTime weekStart;
  final List<ExpenseDetails> expenses;
  final String currency;
  final void Function(ExpenseDetails) onExpenseTap;
  final String? highlightedExpenseId;
  final Set<String> arrivedExpenseIds;

  /// The group's people, to say who an expense is for (#733).
  final List<ExpenseParticipant> participants;
  final GroupSplit? usualSplit;
  final Set<String> repeatingIds;

  const _WeekSection({
    required this.weekStart,
    required this.expenses,
    required this.currency,
    required this.onExpenseTap,
    this.highlightedExpenseId,
    this.arrivedExpenseIds = const {},
    this.participants = const [],
    required this.usualSplit,
    required this.repeatingIds,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final weekEnd = weekStart.add(const Duration(days: 6));
    final fmt = DateFormat(
      weekStart.year == now.year && weekEnd.year == now.year
          ? 'd MMM'
          : 'd MMM y',
      locale,
    );
    final label = weekStart == thisMonday
        ? gloc.this_week
        : weekStart == thisMonday.subtract(const Duration(days: 7))
        ? gloc.last_week
        : '${fmt.format(weekStart)} – ${fmt.format(weekEnd)}';
    // What the week spent: money in (#877) is left out, as in the charts.
    final total = expenses
        .where((e) => !e.isIncome)
        .fold<double>(0, (sum, e) => sum + (e.amount ?? 0));
    final radius = BorderRadius.circular(20);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Row(
              children: [
                Expanded(
                  // Its own node: a heading, not the start of the first
                  // row's reading.
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      label.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: s.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
                // With one expense the total is that expense's amount,
                // already on its row.
                if (expenses.length > 1)
                  CurrencyDisplay(
                    value: total,
                    currency: currency,
                    valueFontSize: 13,
                    currencyFontSize: 11,
                    showDecimals: true,
                    color: s.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
              ],
            ),
          ),
          CardOutline(
            borderRadius: radius,
            child: Material(
              color: s.raisedSurface,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < expenses.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 62,
                        endIndent: 16,
                        color: s.outlineVariant.withValues(alpha: 0.5),
                      ),
                    _maybeAnimated(
                      expenses[i].id == highlightedExpenseId,
                      _Arrived(
                        key: ValueKey(expenses[i].id),
                        lit: arrivedExpenseIds.contains(expenses[i].id),
                        child: ExpenseDayRow(
                          expense: expenses[i],
                          currency: currency,
                          participants: participants,
                          usualSplit: usualSplit,
                          repeats: repeatingIds.contains(expenses[i].id),
                          onTap: () => onExpenseTap(expenses[i]),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades and slides in a just-added row; other rows as they are.
Widget _maybeAnimated(bool animate, Widget child) => !animate
    ? child
    : TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset((1 - t) * 40, 0),
            child: child,
          ),
        ),
        child: child,
      );

/// Lights a row up when [lit] turns on (an expense that came from another
/// phone), fading back over two seconds; nothing when the phone asks for
/// less motion.
class _Arrived extends StatefulWidget {
  final bool lit;
  final Widget child;

  const _Arrived({super.key, required this.lit, required this.child});

  @override
  State<_Arrived> createState() => _ArrivedState();
}

class _ArrivedState extends State<_Arrived>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.lit) _light();
  }

  @override
  void didUpdateWidget(_Arrived old) {
    super.didUpdateWidget(old);
    if (widget.lit && !old.lit) _light();
  }

  void _light() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      _fade.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = Theme.of(context).colorScheme.primaryContainer;
    return AnimatedBuilder(
      animation: _fade,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: _fade.value >= 1
              ? null
              : tint.withValues(
                  alpha: 0.6 * Curves.easeIn.transform(1 - _fade.value),
                ),
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}
