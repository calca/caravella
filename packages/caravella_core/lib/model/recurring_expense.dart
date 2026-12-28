import 'dart:convert';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:uuid/uuid.dart';

import 'expense_details.dart';
import 'expense_group.dart';
import 'expense_split.dart';

/// How often an expense repeats (#602).
enum RepeatEvery { week, month, year }

/// What the expense form asks about repeating, saved with the expense (see
/// [RecurringExpense.applied]).
class RepeatEdit {
  /// Null to stop repeating.
  final RepeatEvery? every;

  /// The last day one can be added; null for no end.
  final DateTime? until;

  /// Whether the next ones are like the expense saved now, or stay as they
  /// were.
  final bool changeNext;

  const RepeatEdit(this.every, {this.until, this.changeNext = true});
}

/// An expense that repeats (#602, 2.8): rent, a subscription, a bill.
///
/// The rule lives in the group ([ExpenseGroup.recurring]), not in the
/// expenses it adds: those are ordinary ones, which any app can read. When
/// the app opens, [due] says which are missing. Their id comes from the rule
/// and the day ([idOn]), so two phones that both add the same rent add the
/// same expense, and [through] says up to which day it was done, so one the
/// user deleted doesn't come back.
class RecurringExpense {
  static const _uuid = Uuid();
  static const _namespace = '8d0f5c0e-6d0b-4c53-9a63-1f0f6c0f6020';

  final String id;

  /// The expense it was set on: the first of the series.
  final String firstId;
  final RepeatEvery every;

  /// The first one's date: its day is the day of the others (the last of the
  /// month when that month is shorter) and its time is theirs.
  final DateTime start;

  /// The last day one can be added; null for no end.
  final DateTime? until;

  /// The day up to which the expenses due were added.
  final DateTime through;

  /// What the next ones are like: name, amount, category, who paid and how
  /// it is split. No note, place nor attachments: those are of one expense.
  final ExpenseDetails template;

  /// When the rule was last changed by someone (ms): the newer copy wins in
  /// a sync. Adding the expenses due doesn't move it.
  final int changedAt;

  RecurringExpense({
    required this.id,
    required this.firstId,
    required this.every,
    required this.start,
    DateTime? until,
    required DateTime through,
    required ExpenseDetails template,
    required this.changedAt,
  }) : until = until == null ? null : dayOf(until),
       through = dayOf(through),
       template = _templateOf(template);

  /// The rule set on [expense] now: it adds nothing before [now].
  factory RecurringExpense.startingFrom(
    ExpenseDetails expense,
    RepeatEvery every, {
    DateTime? until,
    required DateTime now,
  }) => RecurringExpense(
    // The same choice on two phones is the same rule.
    id: _uuid.v5(_namespace, '${expense.id}/${every.name}'),
    firstId: expense.id,
    every: every,
    start: expense.date,
    until: until,
    through: _later(dayOf(expense.date), dayOf(now)),
    template: expense,
    changedAt: now.millisecondsSinceEpoch,
  );

  static ExpenseDetails _templateOf(ExpenseDetails e) => ExpenseDetails(
    id: '',
    category: e.category,
    amount: e.amount,
    paidBy: e.paidBy,
    // Not used, and always the same, so equal rules are written equal.
    date: DateTime(2000),
    name: e.name,
    createdBy: e.createdBy,
    original: e.original,
    sharedWith: e.sharedWith,
    split: e.split,
    payers: e.payers,
  );

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  /// The day of the [n]th one after the first (0).
  DateTime _day(int n) {
    // Always counted from the first: the 31st stays the 31st after a
    // shorter month.
    if (every == RepeatEvery.week) {
      return DateTime(start.year, start.month, start.day + 7 * n);
    }
    final month = DateTime(
      start.year,
      start.month + n * (every == RepeatEvery.year ? 12 : 1),
    );
    final last = DateTime(month.year, month.month + 1, 0).day;
    return DateTime(
      month.year,
      month.month,
      start.day > last ? last : start.day,
    );
  }

  /// The next day one is added after [through]; null when it has ended.
  late final DateTime? next = _firstAfter(through);

  bool get isActive => next != null;

  DateTime? _firstAfter(DateTime day) {
    final from = dayOf(start);
    var n = 1;
    if (day.isAfter(from)) {
      final days = day.difference(from).inDays;
      n = switch (every) {
        RepeatEvery.week => days ~/ 7,
        RepeatEvery.month =>
          (day.year - from.year) * 12 + day.month - from.month,
        RepeatEvery.year => day.year - from.year,
      };
      if (n < 1) n = 1;
    }
    while (!_day(n).isAfter(day)) {
      n++;
    }
    final next = _day(n);
    return until != null && next.isAfter(until!) ? null : next;
  }

  /// The id of the expense of [day].
  String idOn(DateTime day) =>
      _uuid.v5(_namespace, '$id/${day.year}-${day.month}-${day.day}');

  /// The ids of the expenses of this series, the first included, up to
  /// [through].
  late final Set<String> expenseIds = {
    firstId,
    for (var n = 1; !_day(n).isAfter(through); n++) idOn(_day(n)),
  };

  /// The expenses to add up to [now] (its day included), oldest first, with
  /// the names people and categories have in [group] now.
  List<ExpenseDetails> due(ExpenseGroup group, DateTime now) {
    final today = dayOf(now);
    final expenses = <ExpenseDetails>[];
    for (
      var day = next;
      day != null && !day.isAfter(today);
      day = _firstAfter(day)
    ) {
      expenses.add(
        ExpenseDetails(
          id: idOn(day),
          category:
              group.categories
                  .where((c) => c.id == template.category.id)
                  .firstOrNull ??
              template.category,
          amount: template.amount,
          paidBy:
              group.participants
                  .where((p) => p.id == template.paidBy.id)
                  .firstOrNull ??
              template.paidBy,
          date: DateTime(
            day.year,
            day.month,
            day.day,
            start.hour,
            start.minute,
          ),
          name: template.name,
          createdBy: template.createdBy,
          original: template.original,
          sharedWith: template.sharedWith,
          split: template.split,
          payers: template.payers,
        ),
      );
    }
    return expenses;
  }

  /// The time an expense of [day] counts as last changed: never after the
  /// day itself or the rule's own change. A phone that adds it late must not
  /// win over what another one already did to it, and two phones adding it
  /// from different copies of the rule agree on the newer.
  int stampFor(DateTime day) {
    final ms = dayOf(day).millisecondsSinceEpoch;
    return ms > changedAt ? ms : changedAt;
  }

  RecurringExpense copyWith({
    DateTime? start,
    Object? until = _notProvided,
    DateTime? through,
    ExpenseDetails? template,
    int? changedAt,
  }) => RecurringExpense(
    id: id,
    firstId: firstId,
    every: every,
    start: start ?? this.start,
    until: until == _notProvided ? this.until : until as DateTime?,
    through: through ?? this.through,
    template: template ?? this.template,
    changedAt: changedAt ?? this.changedAt,
  );

  static const Object _notProvided = Object();

  /// Null when [json] holds no usable rule (a newer app's frequency).
  static RecurringExpense? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final every = RepeatEvery.values.asNameMap()[json['every']];
    final start = DateTime.tryParse('${json['start']}');
    final through = DateTime.tryParse('${json['through']}');
    if (every == null ||
        start == null ||
        through == null ||
        json['id'] is! String ||
        json['firstId'] is! String ||
        json['template'] is! Map<String, dynamic>) {
      return null;
    }
    return RecurringExpense(
      id: json['id'] as String,
      firstId: json['firstId'] as String,
      every: every,
      start: start,
      until: DateTime.tryParse('${json['until']}'),
      through: through,
      template: ExpenseDetails.fromJson(
        json['template'] as Map<String, dynamic>,
      ),
      changedAt: json['changedAt'] as int? ?? 0,
    );
  }

  static List<RecurringExpense> listFromJson(Object? json) => [
    if (json is List)
      for (final e in json) ?fromJson(e),
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'firstId': firstId,
    'every': every.name,
    'start': start.toIso8601String(),
    if (until != null) 'until': until!.toIso8601String(),
    'through': through.toIso8601String(),
    'template': template.toJson(),
    'changedAt': changedAt,
  };

  /// Two phones' rules together: every one of both, the newer copy of each,
  /// and the later of the days they got to. Both phones get the same.
  static List<RecurringExpense> merged(
    List<RecurringExpense> mine,
    List<RecurringExpense> theirs,
  ) {
    final all = {for (final r in mine) r.id: r};
    for (final their in theirs) {
      final my = all[their.id];
      all[their.id] = my == null ? their : _newer(my, their);
    }
    return all.values.toList();
  }

  static RecurringExpense _newer(RecurringExpense a, RecurringExpense b) {
    final order = a.changedAt != b.changedAt
        ? a.changedAt.compareTo(b.changedAt)
        : jsonEncode(a.toJson()).compareTo(jsonEncode(b.toJson()));
    final (winner, other) = order >= 0 ? (a, b) : (b, a);
    // Moved to other days: the days the old one got to say nothing.
    return winner.start == other.start && other.through.isAfter(winner.through)
        ? winner.copyWith(through: other.through)
        : winner;
  }

  static bool sameList(List<RecurringExpense> a, List<RecurringExpense> b) {
    Map<String, String> byId(List<RecurringExpense> list) => {
      for (final r in list) r.id: jsonEncode(r.toJson()),
    };
    final (x, y) = (byId(a), byId(b));
    return x.length == y.length && x.entries.every((e) => y[e.key] == e.value);
  }

  /// The rules of [group] once [expense] is saved with [edit]. [group] is
  /// as it was before.
  static List<RecurringExpense> applied(
    ExpenseGroup group,
    ExpenseDetails expense,
    RepeatEdit edit, {
    required DateTime now,
  }) {
    final rule = group.recurringOf(expense.id);
    final at = now.millisecondsSinceEpoch;
    final every = edit.every;
    if (rule == null) {
      if (every == null) return group.recurring;
      return _with(
        group.recurring,
        RecurringExpense.startingFrom(
          expense,
          every,
          until: edit.until,
          now: now,
        ),
      );
    }
    if (every == null) return _with(group.recurring, rule.stopped(at));
    if (every != rule.every) {
      return _with(
        // Before the new one: of two set on one expense the newer counts.
        _with(group.recurring, rule.stopped(at - 1)),
        RecurringExpense.startingFrom(
          expense,
          every,
          until: edit.until,
          now: now,
        ),
      );
    }
    // The day of the first one, before any other: the day of them all.
    final moved =
        rule.firstId == expense.id &&
        rule.start != expense.date &&
        !group.expenses.any(
          (e) => e.id != rule.firstId && rule.expenseIds.contains(e.id),
        );
    return _with(
      group.recurring,
      rule.copyWith(
        start: moved ? expense.date : null,
        through: moved ? _later(dayOf(expense.date), dayOf(now)) : null,
        until: edit.until,
        template: edit.changeNext ? expense : null,
        changedAt: at,
      ),
    );
  }

  /// No more after the ones already added.
  RecurringExpense stopped(int at) => copyWith(until: through, changedAt: at);

  static List<RecurringExpense> _with(
    List<RecurringExpense> rules,
    RecurringExpense rule,
  ) => [
    for (final r in rules)
      if (r.id != rule.id) r,
    rule,
  ];

  /// Whether what repeats (see [template]) differs between [a] and [b].
  static bool differs(ExpenseDetails a, ExpenseDetails b) =>
      a.name != b.name ||
      a.amount != b.amount ||
      a.category.id != b.category.id ||
      a.paidBy.id != b.paidBy.id ||
      a.original != b.original ||
      a.split?.mode != b.split?.mode ||
      !ExpenseSplit.sameParts(a.split?.parts, b.split?.parts) ||
      !ExpenseSplit.sameParts(a.payers, b.payers) ||
      !setEquals(a.sharedWith?.toSet(), b.sharedWith?.toSet());
}
