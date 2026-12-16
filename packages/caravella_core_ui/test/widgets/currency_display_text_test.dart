import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('localized text: the separator and the symbol of the language', () {
    String format(Locale? locale) =>
        CurrencyDisplay.formatLocalizedText(22.333, '€', locale);

    expect(format(const Locale('it')), '22,33 €');
    expect(format(const Locale('es')), '22,33 €');
    expect(format(const Locale('pt', 'PT')), '22,33 €');
    expect(format(const Locale('en')), '€22.33');
    expect(format(const Locale('zh')), '€22.33');
    expect(format(const Locale('pt', 'BR')), '€ 22,33');
    expect(format(null), '22.33 €');
  });

  test('the language decides, not the currency', () {
    expect(
      CurrencyDisplay.formatLocalizedText(5, r'$', const Locale('it')),
      r'5,00 $',
    );
    expect(
      CurrencyDisplay.formatLocalizedText(5, r'$', const Locale('en')),
      r'$5.00',
    );
  });

  test('the sign goes before the symbol', () {
    expect(
      CurrencyDisplay.formatEntryText(-50, '€', const Locale('en')),
      '+€50.00',
    );
    expect(
      CurrencyDisplay.formatEntryText(-50, '€', const Locale('it')),
      '+50,00 €',
    );
    expect(CurrencyDisplay.place('−12', '€', const Locale('en')), '−€12');
    expect(CurrencyDisplay.place('-12', '€', const Locale('it')), '-12 €');
  });

  test('exchange rate line', () {
    expect(
      CurrencyDisplay.formatRateLine('€', 11.63, 'kr', const Locale('it')),
      '1 € = 11,63 kr',
    );
    expect(
      CurrencyDisplay.formatRateLine('€', 11.63, 'kr', const Locale('en')),
      '€1 = kr11.63',
    );
  });

  test('plain text keeps the dot and the symbol after, for exports', () {
    expect(CurrencyDisplay.formatCurrencyText(22.333, '€'), '22.33 €');
  });
}
