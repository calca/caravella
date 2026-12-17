import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class CurrencyDisplay extends StatelessWidget {
  final double value;
  final String currency;
  final double valueFontSize;
  final double currencyFontSize;
  final MainAxisAlignment alignment;
  final bool showDecimals;
  final Color? color;
  final FontWeight? fontWeight;

  /// Before the figure: "+" for money in (#877).
  final String prefix;

  const CurrencyDisplay({
    super.key,
    required this.value,
    required this.currency,
    this.valueFontSize = 54.0,
    this.currencyFontSize = 22.0,
    this.alignment = MainAxisAlignment.end,
    this.showDecimals = false,
    this.color,
    this.fontWeight,
    this.prefix = '',
  });

  /// An expense's amount as text: money in (#877), stored negative, as
  /// "+120,00 €" ("+€120.00" in English) — what came back — instead of
  /// "-120,00 €".
  static String formatEntryText(
    double value,
    String currency,
    Locale? locale,
  ) => value < 0
      ? place('+${_localizedFigure(-value, locale)}', currency, locale)
      : formatLocalizedText(value, currency, locale);

  /// Whether [locale] writes the currency symbol before the amount: "€42.50"
  /// in English and Chinese, "€ 42,50" in Brazilian Portuguese, but
  /// "42,50 €" in Italian, Spanish and European Portuguese. The language
  /// decides, not the currency ("$42.50", "42,50 $"), as in CLDR. No
  /// locale: after.
  static bool symbolFirst(Locale? locale) => _pattern(locale).startsWith('¤');

  /// [amount], already written (its sign, if any, first), with [currency]
  /// where [locale] puts it: "42,50 €", "€42.50", "-€42.50", "+€50".
  static String place(String amount, String currency, Locale? locale) {
    final pattern = _pattern(locale);
    if (!pattern.startsWith('¤')) return '$amount $currency';
    final gap = pattern.length > 1 && _isSpace(pattern[1]) ? ' ' : '';
    final signed = amount.isNotEmpty && '+-\u2212'.contains(amount[0]);
    final sign = signed ? amount[0] : '';
    return '$sign$currency$gap${signed ? amount.substring(1) : amount}';
  }

  static bool _isSpace(String c) => c == ' ' || c == '\u00A0' || c == '\u202F';

  static String _pattern(Locale? locale) {
    if (locale == null) return '#';
    try {
      return NumberFormat.currency(
        locale: locale.toString(),
      ).symbols.CURRENCY_PATTERN;
    } catch (_) {
      return '#';
    }
  }

  static String _localizedFigure(double value, Locale? locale) =>
      value.toStringAsFixed(2).replaceAll('.', _decimalSeparator(locale));

  /// Formats a currency value as plain text for use in semantic labels,
  /// exports, or other text-only contexts.
  ///
  /// Example: `CurrencyDisplay.formatCurrencyText(123.45, 'EUR')` returns "123.45 EUR"
  static String formatCurrencyText(
    double value,
    String currency, {
    bool showDecimals = true,
  }) {
    final formattedValue = showDecimals
        ? value.toStringAsFixed(2)
        : value.truncate().toString();
    return '$formattedValue $currency';
  }

  /// Like [formatCurrencyText], in [locale]'s way: for amounts written in
  /// text on screen ("22,33 €" in Italian, "€22.33" in English). Exports
  /// keep [formatCurrencyText], whose format doesn't depend on the language.
  static String formatLocalizedText(
    double value,
    String currency,
    Locale? locale,
  ) => place(_localizedFigure(value, locale), currency, locale);

  /// An exchange rate as text: up to four decimals, no trailing zeros
  /// ("11,63", "0,0865", "10"), with the decimal separator of [locale].
  static String formatRate(double rate, Locale? locale) {
    var text = rate.toStringAsFixed(4);
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return text.replaceAll('.', _decimalSeparator(locale));
  }

  /// "1 € = 11,63 kr" ("€1 = kr11.63" in English): one unit of [from] in
  /// [to], at [rate].
  static String formatRateLine(
    String from,
    double rate,
    String to,
    Locale? locale,
  ) =>
      '${place('1', from, locale)} = '
      '${place(formatRate(rate, locale), to, locale)}';

  static String _decimalSeparator(Locale? locale) {
    if (locale == null) return '.';
    try {
      return NumberFormat.decimalPattern(locale.toString()).symbols.DECIMAL_SEP;
    } catch (_) {
      // Fallback to dot if locale detection fails
      return '.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final decimalSeparator = _decimalSeparator(locale);
    final first = symbolFirst(locale);
    final ink = color ?? Theme.of(context).colorScheme.onSurface;

    final String figure = showDecimals
        ? value.toStringAsFixed(2).replaceAll('.', decimalSeparator)
        : value.truncate().toString();
    // The sign goes before the symbol too: "+€50", "+50 €".
    final String formattedValue = first ? figure : prefix + figure;

    final symbol = Text(
      currency,
      style: Theme.of(context).textTheme.displaySmall?.copyWith(
        color: ink,
        fontSize: currencyFontSize,
      ),
    );

    // Read as one amount ("42.00 €"), not the figure and the currency
    // as two stops.
    return Semantics(
      label: place(prefix + figure, currency, locale),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: alignment,
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (first) ...[
            // "+€" small together, then the figure: a big "+" with a
            // small "€" between it and the digits read oddly.
            Text(
              '$prefix$currency',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: ink,
                fontSize: currencyFontSize,
              ),
            ),
            const SizedBox(width: 2),
          ],
          Flexible(
            child: showDecimals
                ? _buildValueWithSeparateDecimals(
                    context,
                    formattedValue,
                    decimalSeparator,
                  )
                : Text(
                    formattedValue,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: ink,
                      fontSize: valueFontSize,
                      fontWeight: fontWeight,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
          ),
          if (!first) ...[const SizedBox(width: 4), symbol],
        ],
      ),
    );
  }

  Widget _buildValueWithSeparateDecimals(
    BuildContext context,
    String formattedValue,
    String decimalSeparator,
  ) {
    final parts = formattedValue.split(decimalSeparator);
    final integerPart = parts[0];
    final decimalPart = parts.length > 1 ? '$decimalSeparator${parts[1]}' : '';

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: integerPart,
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              color: color ?? Theme.of(context).colorScheme.onSurface,
              fontSize: valueFontSize,
              fontWeight: fontWeight,
            ),
          ),
          if (decimalPart.isNotEmpty)
            TextSpan(
              text: decimalPart,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: color ?? Theme.of(context).colorScheme.onSurface,
                fontSize: currencyFontSize,
              ),
            ),
        ],
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }
}
