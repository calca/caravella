import 'dart:convert';

import 'package:caravella_core/caravella_core.dart';

/// [expense] as text, to tell whether two copies of it differ (a sync
/// brought another one): its JSON without the `createdAt` of its payer and
/// category, which are new on every read from storage, so comparing the
/// whole JSON found every expense changed.
String expenseFingerprint(ExpenseDetails expense) {
  Object? strip(Object? value) => switch (value) {
    Map() => {
      for (final entry in value.entries)
        if (entry.key != 'createdAt') entry.key: strip(entry.value),
    },
    List() => [for (final item in value) strip(item)],
    _ => value,
  };
  return jsonEncode(strip(expense.toJson()));
}
