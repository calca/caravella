import 'package:caravella_core/caravella_core.dart';

/// An unequal split while it is typed (#878): it may not add up yet.
/// [parts] are hundredths by person id, as in [ExpenseSplit]; amounts are in
/// the currency the expense is typed in.
class SplitEntry {
  final SplitMode mode;
  final Map<String, int> parts;

  /// Percent and amounts: who has no typed part and gets the rest, shared
  /// among them by these weights, while the others' are typed.
  final Map<String, int> auto;

  const SplitEntry(this.mode, [this.parts = const {}, this.auto = const {}]);

  /// [split] as typed again for an expense of [totalCents]. Exact amounts
  /// are brought to that total: another phone may have changed only it.
  factory SplitEntry.of(ExpenseSplit split, int totalCents) => SplitEntry(
    split.mode,
    split.mode == SplitMode.amounts && totalCents > 0
        ? allocateCents(totalCents, split.parts)
        : split.parts,
  );

  /// Everyone it is for, also with nothing (yet) to share.
  Set<String> get ids => {...parts.keys, ...auto.keys};

  /// Nobody's part was typed and they are all the same: equal shares, bar
  /// the odd cent.
  bool get isEven =>
      auto.isNotEmpty &&
      auto.length == ids.length &&
      auto.values.toSet().length == 1;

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

  /// [id]'s part as typed; empty or zero, they get the rest again. The
  /// others without a typed part follow.
  SplitEntry typed(String id, int? part, int totalCents) {
    final set = part != null && part > 0;
    return SplitEntry(
      mode,
      {
        for (final e in parts.entries)
          if (e.key != id) e.key: e.value,
        if (set) id: part,
      },
      {
        for (final e in auto.entries)
          if (e.key != id) e.key: e.value,
        if (!set) id: auto[id] ?? _weight,
      },
    ).balanced(totalCents);
  }

  /// With [id] in the split, or out of it; never empty.
  SplitEntry toggled(String id, int totalCents) {
    if (ids.contains(id)) {
      if (ids.length == 1) return this;
      return SplitEntry(
        mode,
        {
          for (final e in parts.entries)
            if (e.key != id) e.key: e.value,
        },
        {
          for (final e in auto.entries)
            if (e.key != id) e.key: e.value,
        },
      ).balanced(totalCents);
    }
    if (mode == SplitMode.shares) return withPart(id, 100);
    return SplitEntry(mode, parts, {...auto, id: _weight}).balanced(totalCents);
  }

  /// As much of the rest as the others who get it, on average.
  int get _weight => auto.isEmpty
      ? 1
      : (auto.values.fold<int>(0, (a, b) => a + b) / auto.length).round().clamp(
          1,
          1 << 30,
        );

  /// The rest of [totalCents] given to who has no typed part.
  SplitEntry balanced(int totalCents) {
    if (auto.isEmpty || mode == SplitMode.shares) return this;
    final typed = {
      for (final e in parts.entries)
        if (!auto.containsKey(e.key)) e.key: e.value,
    };
    final rest = SplitEntry(mode, typed).missing(totalCents);
    return SplitEntry(mode, {
      ...typed,
      if (rest > 0)
        for (final e in allocateCents(rest, auto).entries)
          if (e.value > 0) e.key: e.value,
    }, auto);
  }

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
  /// was there, once it adds up, and who had no typed part still gets the
  /// rest; shares restart from one each.
  SplitEntry inMode(SplitMode to, int totalCents) {
    if (to == mode) return this;
    if (to == SplitMode.shares) {
      return SplitEntry(to, {for (final id in ids) id: 100});
    }
    if (!isComplete(totalCents)) {
      return SplitEntry(to, const {}, {
        for (final id in ids) id: 1,
      }).balanced(totalCents);
    }
    final target = to == SplitMode.percent ? 10000 : totalCents;
    return SplitEntry(to, {
      for (final e in allocateCents(target, parts).entries)
        if (e.value > 0) e.key: e.value,
    }, mode == SplitMode.shares ? parts : auto);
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
