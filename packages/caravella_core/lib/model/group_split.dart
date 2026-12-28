import 'expense_details.dart';
import 'expense_participant.dart';
import 'expense_split.dart';

/// How a group usually splits its expenses (#878): new ones start from it
/// and can be changed one by one; those already there stay as they are.
///
/// [mode] is shares or percent, never exact amounts: those only make sense
/// for one expense. Unlike in [ExpenseSplit], a part of zero is kept: that
/// person was left out on purpose, while someone without a part joined the
/// group later — one share, or no percent, so the others still make 100.
class GroupSplit {
  final SplitMode mode;
  final Map<String, int> parts;

  GroupSplit(this.mode, Map<String, int> parts)
    : assert(mode != SplitMode.amounts),
      parts = Map.unmodifiable(parts);

  /// Null when [json] holds no usable split.
  static GroupSplit? fromJson(Object? json) {
    if (json is! Map || json['parts'] is! Map) return null;
    final mode = SplitMode.values.asNameMap()[json['mode']];
    if (mode == null || mode == SplitMode.amounts) return null;
    final parts = {
      for (final e in (json['parts'] as Map).entries)
        if (e.key is String && e.value is num && (e.value as num) >= 0)
          e.key as String: (e.value as num).round(),
    };
    return parts.values.any((v) => v > 0) ? GroupSplit(mode, parts) : null;
  }

  Map<String, dynamic> toJson() => {'mode': mode.name, 'parts': parts};

  int partOf(String id) => parts[id] ?? (mode == SplitMode.shares ? 100 : 0);

  /// The parts of an expense among [people]; null when none of them has
  /// one. Percentages are brought back to 100 when someone who had one is
  /// not among them.
  ExpenseSplit? among(List<ExpenseParticipant> people) {
    final weights = {
      for (final p in people)
        if (partOf(p.id) > 0) p.id: partOf(p.id),
    };
    if (weights.isEmpty) return null;
    return ExpenseSplit(
      mode,
      mode == SplitMode.percent ? allocateCents(10000, weights) : weights,
    );
  }

  /// How a new expense of a group of [participants] is saved: parts that
  /// are all the same are equal shares, which any app can read.
  static ({List<String>? sharedWith, ExpenseSplit? split}) forNewExpense(
    GroupSplit? rule,
    List<ExpenseParticipant> participants,
  ) {
    final split = rule?.among(participants);
    if (split == null) return (sharedWith: null, split: null);
    if (split.parts.values.toSet().length > 1) {
      return (sharedWith: null, split: split);
    }
    return (
      sharedWith: split.parts.length == participants.length
          ? null
          : [
              for (final p in participants)
                if (split.parts.containsKey(p.id)) p.id,
            ],
      split: null,
    );
  }

  /// Whether everyone of [participants] has the same part: no rule needed.
  bool isEqual(List<ExpenseParticipant> participants) =>
      participants.map((p) => partOf(p.id)).toSet().length <= 1;

  /// Whether [expense] is split this way, whatever it was typed as. Someone
  /// who joined the group after both is not counted.
  bool isFollowedBy(
    ExpenseDetails expense,
    List<ExpenseParticipant> participants,
  ) {
    final own =
        expense.split?.parts ??
        {for (final p in expense.splitAmong(participants)) p.id: 1};
    final people = [
      for (final p in participants)
        if (parts.containsKey(p.id) || own.containsKey(p.id)) p,
    ];
    final theirs = [for (final p in people) own[p.id] ?? 0];
    final typed = [for (final p in people) partOf(p.id)];
    final rounded = among(people)?.parts ?? const {};
    return _sameRatio(theirs, typed) ||
        _sameRatio(theirs, [for (final p in people) rounded[p.id] ?? 0]);
  }

  static bool _sameRatio(List<int> a, List<int> b) {
    final sumA = a.fold<int>(0, (x, y) => x + y);
    final sumB = b.fold<int>(0, (x, y) => x + y);
    if (sumA == 0 || sumB == 0) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] * sumB != b[i] * sumA) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is GroupSplit &&
      other.mode == mode &&
      ExpenseSplit.sameParts(other.parts, parts);

  @override
  int get hashCode => Object.hash(
    mode,
    Object.hashAllUnordered([
      for (final e in parts.entries) Object.hash(e.key, e.value),
    ]),
  );
}
