/// How an unequal split was typed (#878).
enum SplitMode {
  /// So many shares each: 2, 1, ½.
  shares,

  /// A percentage each, adding up to 100.
  percent,

  /// An exact amount each, adding up to the expense.
  amounts,
}

/// An expense split in unequal parts (#878): each person's part, by id, in
/// hundredths of the [mode]'s unit — a share (½ is 50), a percent, or the
/// currency the expense was typed in.
///
/// Whatever the mode, someone owes `amount × part / all the parts`
/// ([allocateCents]): the mode only says how to show and edit it. People
/// without a part are not in the expense.
class ExpenseSplit {
  final SplitMode mode;
  final Map<String, int> parts;

  ExpenseSplit(this.mode, Map<String, int> parts)
    : parts = Map.unmodifiable({
        for (final e in parts.entries)
          if (e.value > 0) e.key: e.value,
      });

  /// Null when [json] holds no usable split.
  static ExpenseSplit? fromJson(Object? json) {
    if (json is! Map) return null;
    final parts = partsFromJson(json['parts']);
    if (parts == null) return null;
    return ExpenseSplit(
      SplitMode.values.asNameMap()[json['mode']] ?? SplitMode.shares,
      parts,
    );
  }

  /// Parts by id, without the empty ones; null when there are none.
  static Map<String, int>? partsFromJson(Object? json) {
    if (json is! Map) return null;
    final parts = {
      for (final e in json.entries)
        if (e.key is String && e.value is num && (e.value as num) > 0)
          e.key as String: (e.value as num).round(),
    };
    return parts.isEmpty ? null : parts;
  }

  Map<String, dynamic> toJson() => {'mode': mode.name, 'parts': parts};

  @override
  bool operator ==(Object other) =>
      other is ExpenseSplit &&
      other.mode == mode &&
      sameParts(other.parts, parts);

  @override
  int get hashCode => Object.hash(
    mode,
    Object.hashAllUnordered([
      for (final e in parts.entries) Object.hash(e.key, e.value),
    ]),
  );

  static bool sameParts(Map<String, int>? a, Map<String, int>? b) {
    if (a == null || b == null) return a == b;
    return a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
  }
}

/// [cents] divided in proportion to [weights], in whole cents adding up to
/// exactly [cents]: rounded down, then a cent each to those that lost the
/// most. On a tie the lower id goes first, so every phone gets the same.
/// Empty when no weight is positive. [cents] may be negative (money in).
Map<String, int> allocateCents(int cents, Map<String, int> weights) {
  final ids = [
    for (final e in weights.entries)
      if (e.value > 0) e.key,
  ];
  if (ids.isEmpty) return const {};
  final all = ids.fold<int>(0, (sum, id) => sum + weights[id]!);
  final total = cents.abs();
  final shares = <String, int>{};
  final lost = <String, int>{};
  for (final id in ids) {
    final exact = total * weights[id]!;
    shares[id] = exact ~/ all;
    lost[id] = exact % all;
  }
  final order = [...ids]
    ..sort((a, b) {
      final byLost = lost[b]!.compareTo(lost[a]!);
      return byLost != 0 ? byLost : a.compareTo(b);
    });
  final missing = total - shares.values.fold<int>(0, (a, b) => a + b);
  for (final id in order.take(missing)) {
    shares[id] = shares[id]! + 1;
  }
  return cents < 0 ? shares.map((id, v) => MapEntry(id, -v)) : shares;
}
