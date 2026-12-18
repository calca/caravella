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

  WidgetGroupSummary of(ExpenseGroup g, {DateTime? now}) =>
      WidgetSummaries.summaryOf(
        g,
        gloc: it,
        locale: const Locale('it'),
        light: light,
        dark: dark,
        now: now ?? DateTime(2026, 12, 1, 18),
      );

  test('the total, split to draw the decimals smaller, and rounded', () {
    final g = trip([spent(anna, 80, 'a'), spent(luca, 12.5, 'b')]);
    final s = of(g);
    expect(s.totalWhole, '92');
    expect(s.totalFraction, ',50 €');
    expect(s.total, '92,50 €');
    expect(s.totalShort, '93 €');
  });

  test('one cell: big totals in thousands or millions, not cut', () {
    expect(shortAmount(9999.4), '9999');
    expect(shortAmount(64835), '65k');
    expect(shortAmount(999499), '999k');
    expect(shortAmount(999500), '1M');
    expect(shortAmount(1234567), '1.2M');
    expect(shortAmount(12345678), '12M');
    expect(shortAmount(-64835), '-65k');
  });

  test('today: what was spent on the day, with the day', () {
    final g = trip([
      spent(anna, 80, 'a'),
      spent(luca, 12.5, 'b').copyWith(date: DateTime(2026, 11, 30)),
    ]);
    final s = of(g);
    expect(s.today, '80,00 €');
    expect(s.todayCaption, 'Oggi');
    expect(s.todayDate, '2026-12-01');
    expect(s.todayValue(DateTime(2026, 12, 1, 23)), '80,00 €');
    // After midnight, before the app writes again.
    expect(s.todayValue(DateTime(2026, 12, 2, 0, 5)), '—');
  });

  test('nothing spent today: a dash after Oggi', () {
    final s = of(trip([spent(anna, 80, 'a')]), now: DateTime(2026, 12, 5));
    expect(s.today, isEmpty);
    expect(s.todayValue(DateTime(2026, 12, 5)), '—');
    expect(s.totalWhole, '80');
  });

  test('no balances any more: the same for everyone', () {
    final g = trip([spent(anna, 80, 'a')]);
    final json = of(g).toJson();
    expect(json.keys, isNot(contains('headline')));
    expect(json['totalWhole'], '80');
    expect(json['today'], '80,00 €');
    expect(json['todayCaption'], 'Oggi');
  });

  test('the latest expenses, newest first, at most four', () {
    final g = trip([
      for (var day = 1; day <= 6; day++)
        spent(anna, day * 10, 'd$day').copyWith(date: DateTime(2026, 12, day)),
    ]);
    final recent = of(g).recent;
    expect(recent.map((r) => r.name), ['d6', 'd5', 'd4', 'd3']);
    expect(recent.first.amount, '60,00 €');
  });

  test('money in, in the latest expenses: "+150,00 €", not a minus', () {
    final g = trip([
      spent(anna, 54.5, 'soup'),
      spent(luca, -150, 'deposit').copyWith(date: DateTime(2026, 12, 2)),
    ]);
    expect(of(g).recent.map((r) => r.amount), ['+150,00 €', '54,50 €']);
  });

  test('the tint follows the group color, a plain surface without', () {
    final plain = of(trip([]));
    expect(plain.tintLight, light.raisedSurface.toARGB32());
    final colored = of(trip([], color: 2));
    expect(colored.tintLight, isNot(light.raisedSurface.toARGB32()));
    expect(colored.tintDark, isNot(colored.tintLight));
    expect(colored.textLight, light.onSurface.toARGB32());
    expect(colored.toJson().containsKey('photo'), isFalse);
  });
}
