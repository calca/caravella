import 'package:caravella_core/caravella_core.dart';

/// An unequal split while it is typed (#878): it may not add up yet.
/// [parts] are hundredths by person id, as in [ExpenseSplit]; amounts are in
/// the currency the expense is typed in.
class SplitEntry {
  final SplitMode mode;
  final Map<String, int> parts;

  const SplitEntry(this.mode, [this.parts = const {}]);

  /// [split] as typed again for an expense of [totalCents]. Exact amounts
  /// are brought to that total: another phone may have changed only it.
  factory SplitEntry.of(ExpenseSplit split, int totalCents) => SplitEntry(
    split.mode,
    split.mode == SplitMode.amounts && totalCents > 0
        ? allocateCents(totalCents, split.parts)
        : split.parts,
  );

  int get sum => parts.values.fold<int>(0, (a, b) => a + b);

  /// What is left to give out (negative: too much), for an expense of
  /// [totalCents]. Shares always add up.
  int missing(int totalCents) => switch (mode) {
    SplitMode.shares => 0,
    SplitMode.percent => 10000 - sum,
    SplitMode.amounts => totalCents - sum,
  };

  bool isComplete(int totalCents) => sum > 0 && missing(totalCents) == 0;

  SplitEntry withPart(String id, int part) => SplitEntry(mode, {
    for (final e in parts.entries)
      if (e.key != id) e.key: e.value,
    if (part > 0) id: part,
  });

  /// Who "Give the rest to …" offers: the first person still without a
  /// part after the last one with it, or else the first without. Null when
  /// nobody has a part yet, or nothing is left.
  ExpenseParticipant? restTo(
    List<ExpenseParticipant> participants,
    int totalCents,
  ) {
    if (parts.isEmpty || missing(totalCents) <= 0) return null;
    final last = participants.lastIndexWhere((p) => parts.containsKey(p.id));
    bool empty(ExpenseParticipant p) => !parts.containsKey(p.id);
    return participants.skip(last + 1).where(empty).firstOrNull ??
        participants.where(empty).firstOrNull;
  }

  /// The same split in another [to] mode: percent and amounts follow what
  /// was there, once it adds up; shares restart from one each.
  SplitEntry inMode(SplitMode to, int totalCents) {
    if (to == mode) return this;
    if (to == SplitMode.shares) {
      return SplitEntry(to, {for (final id in parts.keys) id: 100});
    }
    if (!isComplete(totalCents)) return SplitEntry(to);
    final target = to == SplitMode.percent ? 10000 : totalCents;
    return SplitEntry(to, {
      for (final e in allocateCents(target, parts).entries)
        if (e.value > 0) e.key: e.value,
    });
  }

  /// The next step of − and + on a share: 0, ½, 1, 2, 3…
  static int stepShare(int part, {required bool up}) {
    if (up) {
      if (part < 50) return 50;
      return part < 9900 ? (part ~/ 100 + 1) * 100 : part;
    }
    if (part <= 50) return 0;
    if (part <= 100) return 50;
    return ((part - 1) ~/ 100) * 100;
  }
}

/// Several people paying one expense while it is typed (#879): what each
/// one paid in cents, null for those who get the rest, shared equally among
/// them, until their amount is typed.
class PayersEntry {
  final Map<String, int?> typed;

  const PayersEntry(this.typed);

  /// What each one paid, the untyped ones with their part of the rest.
  Map<String, int> amounts(int totalCents) {
    final rest = totalCents - typed.values.fold<int>(0, (a, b) => a + (b ?? 0));
    final auto = rest <= 0
        ? const <String, int>{}
        : allocateCents(rest, {
            for (final e in typed.entries)
              if (e.value == null) e.key: 1,
          });
    return {for (final e in typed.entries) e.key: e.value ?? auto[e.key] ?? 0};
  }

  int missing(int totalCents) =>
      totalCents - amounts(totalCents).values.fold<int>(0, (a, b) => a + b);

  /// Whether it can be saved: one person, or everyone paid something and it
  /// adds up.
  bool isComplete(int totalCents) =>
      typed.length == 1 ||
      (typed.isNotEmpty &&
          missing(totalCents) == 0 &&
          amounts(totalCents).values.every((v) => v > 0));

  /// With [id] added (paying the rest) or taken off; never empty.
  PayersEntry toggled(String id) {
    if (!typed.containsKey(id)) return PayersEntry({...typed, id: null});
    if (typed.length == 1) return this;
    return PayersEntry({
      for (final e in typed.entries)
        if (e.key != id) e.key: e.value,
    });
  }

  PayersEntry withAmount(String id, int? cents) =>
      PayersEntry({...typed, id: cents});
}
