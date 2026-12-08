import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/home/services/widget_summaries.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// #863: what the home widget shows for a group.
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final food = ExpenseCategory(name: 'Food', id: 'food');
  final light = CaravellaThemes.createLightTheme().colorScheme;
  final dark = CaravellaThemes.createDarkTheme().colorScheme;
  final it = lookupAppLocalizations(const Locale('it'));

  ExpenseDetails spent(ExpenseParticipant by, double amount, String id) =>
      ExpenseDetails(
        id: id,
        name: id,
        amount: amount,
        paidBy: by,
        category: food,
        date: DateTime(2026, 12, 1),
      );

  ExpenseGroup trip(List<ExpenseDetails> expenses, {int? color}) =>
      ExpenseGroup(
        id: 'trip',
        title: 'Norway',
        currency: '€',
        participants: [anna, luca],
        categories: [food],
        expenses: expenses,
        color: color,
      );

  WidgetGroupSummary of(ExpenseGroup g, String user) =>
      WidgetSummaries.summaryOf(
        g,
        userName: user,
        gloc: it,
        locale: const Locale('it'),
        light: light,
        dark: dark,
      );

  test('my balance: they owe me, I owe, settled', () {
    final g = trip([spent(anna, 80, 'a')]);
    final mine = of(g, 'anna');
    expect(mine.headline, '+40,00 €');
    expect(mine.caption, 'ti devono');
    final his = of(g, 'Luca ');
    expect(his.headline, '−40,00 €');
    expect(his.caption, 'devi');
    final even = of(trip([spent(anna, 40, 'a'), spent(luca, 40, 'b')]), 'Anna');
    expect(even.headline, 'In pari');
    expect(even.caption, isEmpty);
  });

  test('with one person to settle with, they are named', () {
    final g = trip([spent(anna, 80, 'a')]);
    expect(of(g, 'Anna').detail, 'Luca ti deve');
    expect(of(g, 'Luca').detail, 'devi a Anna');
    // Settled, or not in the group: nobody to name.
    expect(
      of(trip([spent(anna, 40, 'a'), spent(luca, 40, 'b')]), 'Anna').detail,
      isEmpty,
    );
    expect(of(g, 'Marco').detail, isEmpty);
  });

  test('with more people to settle with, nobody is named', () {
    final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
    final g = trip([
      spent(anna, 90, 'a'),
    ]).copyWith(participants: [anna, luca, marco]);
    expect(of(g, 'Anna').headline, '+60,00 €');
    expect(of(g, 'Anna').detail, isEmpty);
  });

  test('the latest expenses, newest first, at most four', () {
    final g = trip([
      for (var day = 1; day <= 6; day++)
        spent(anna, day * 10, 'd$day').copyWith(date: DateTime(2026, 12, day)),
    ]);
    final recent = of(g, 'Anna').recent;
    expect(recent.map((r) => r.name), ['d6', 'd5', 'd4', 'd3']);
    expect(recent.first.amount, '60,00 €');
  });

  test('payments made count', () {
    final g = trip([spent(anna, 80, 'a')]).copyWith(
      payments: [
        SettlePayment(
          fromId: 'luca',
          toId: 'anna',
          amount: 30,
          date: DateTime(2026, 12, 2),
        ),
      ],
    );
    expect(of(g, 'Anna').headline, '+10,00 €');
  });

  test('not in the group, or alone: the total', () {
    final g = trip([spent(anna, 80, 'a'), spent(luca, 12.5, 'b')]);
    final s = of(g, 'Sara');
    expect(s.headline, '92,50 €');
    expect(s.caption, 'in tutto');
    final alone = g.copyWith(participants: [anna]);
    expect(of(alone, 'Anna').caption, 'in tutto');
    expect(of(g, '').caption, 'in tutto');
  });

  test('the tint follows the group color, a plain surface without', () {
    final plain = of(trip([]), 'Anna');
    expect(plain.tintLight, light.raisedSurface.toARGB32());
    final colored = of(trip([], color: 2), 'Anna');
    expect(colored.tintLight, isNot(light.raisedSurface.toARGB32()));
    expect(colored.tintDark, isNot(colored.tintLight));
    expect(colored.textLight, light.onSurface.toARGB32());
    expect(colored.toJson().containsKey('photo'), isFalse);
  });
}
