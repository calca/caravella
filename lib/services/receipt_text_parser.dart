/// Finds the amount and the name in the text of a receipt, one printed row
/// per line (see `receiptRows` in `caravella_core`).
///
/// The amount is the total paid, by the words around it, in the languages
/// the app reads receipts in (Italian, English, Spanish, Portuguese).
class ReceiptTextParser {
  const ReceiptTextParser._();

  /// A price with two decimals, "1.234,56" and "2, 15" too. Not a date, a
  /// percentage, a phone number or a discount ("-1,00").
  static final _price = RegExp(
    r'(?<![\d.,/:-])(\d{1,3}(?:[.,]\d{3})+|\d+)\s?[.,]\s?(\d{2})(?![\d/:-]|[.,]\d|\s?%)',
  );

  /// The total, said in full: wins over any other "total".
  static final _grandTotal = RegExp(
    r'totale\s+(complessivo|generale|documento|scontrino|da\s+pagare|a\s+pagare)'
    r'|\b(grand\s+total|total\s+due|amount\s+due|balance\s+due)\b'
    r'|\btotal\s+(a\s+pagar|general|geral)\b|\bimporte\s+total\b'
    r'|\bvalor\s+(total|a\s+pagar)\b',
  );

  static final _total = RegExp(r'\b(totale?|tot|somma)\b');

  static final _paid = RegExp(
    r'\b(importo\s+pagato|pagato|pagamento|amount\s+paid|paid|pagado'
    r'|total\s+pago|valor\s+pago|importo|importe|amount)\b',
  );

  /// Rows whose price isn't what was paid: part of it, taxes, the cash
  /// handed over and the change, discounts.
  static final _notTheTotal = RegExp(
    r'\bsub\s*-?\s*total|\bparzial|\bdi\s+cui\b'
    r'|\b(resto|change|cambio|troco|vuelto)\b'
    r'|\b(contant[ei]|cash|efectivo|dinheiro|entregado|tendered)\b'
    r'|\b(sconto|sconti|discount|savings?|saved|descuentos?|descontos?|ahorro)\b'
    r'|\b(articoli|pezzi|items|articulos|artigos|itens|punti|points)\b'
    r'|\b(imponibile|taxable|base\s+imponible)\b',
  );

  static final _tax = RegExp(
    r'\b(iva|vat|tax|taxes|imposta|impuestos?|impostos?)\b',
  );

  /// "Total (VAT included)" is still the total.
  static final _taxIncluded = RegExp(
    r'\b(incl\w*|inc|compres[ao]|con\s+iva|com\s+iva)\b',
  );

  static double? amount(String text) {
    final rows = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) _Row(line.trim()),
    ];

    for (final words in [_grandTotal, _total, _paid]) {
      // The last one: a total before a discount comes first.
      for (var i = rows.length - 1; i >= 0; i--) {
        final row = rows[i];
        if (row.isExcluded || !words.hasMatch(row.words)) continue;
        if (row.price != null) return row.price;
        // The price alone on the row below.
        final below = i + 1 < rows.length ? rows[i + 1] : null;
        if (below != null && below.isOnlyPrice) return below.price;
      }
    }

    double? largest(Iterable<_Row> of) => of
        .map((row) => row.price)
        .nonNulls
        .fold<double?>(null, (max, p) => max == null || p > max ? p : max);
    return largest(rows.where((row) => !row.isExcluded)) ?? largest(rows);
  }

  /// The shop's name: the first of the top rows that isn't a date or a
  /// number.
  static String? description(String text) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
    for (final line in lines.take(5)) {
      if (line.length > 3 &&
          !RegExp(r'^\d{1,2}[/-]\d{1,2}[/-]\d{2,4}').hasMatch(line) &&
          !RegExp(r'^\d+$').hasMatch(line)) {
        return line;
      }
    }
    return null;
  }
}

class _Row {
  _Row(String line) : words = _normalize(line), price = _lastPrice(line);

  /// Lower case, without accents, and with the zeros read inside a word
  /// ("T0TALE") as letters.
  final String words;

  /// The last price of the row: the first ones are the unit's.
  final double? price;

  bool get isExcluded =>
      ReceiptTextParser._notTheTotal.hasMatch(words) ||
      (ReceiptTextParser._tax.hasMatch(words) &&
          !ReceiptTextParser._taxIncluded.hasMatch(words));

  bool get isOnlyPrice =>
      price != null &&
      !RegExp(
        '[a-z]',
      ).hasMatch(words.replaceAll(RegExp(r'\b(eur|euro)\b'), ''));

  static String _normalize(String line) {
    const accents = {
      'à': 'a', 'á': 'a', 'ã': 'a', 'â': 'a', 'è': 'e', 'é': 'e', 'ê': 'e', //
      'ì': 'i', 'í': 'i', 'ò': 'o', 'ó': 'o', 'õ': 'o', 'ô': 'o', //
      'ù': 'u', 'ú': 'u', 'ç': 'c', 'ñ': 'n',
    };
    return line
        .toLowerCase()
        .split('')
        .map((c) => accents[c] ?? c)
        .join()
        .replaceAll(RegExp(r'(?<=[a-z])0|0(?=[a-z])'), 'o');
  }

  static double? _lastPrice(String line) {
    final match = ReceiptTextParser._price.allMatches(line).lastOrNull;
    if (match == null) return null;
    final units = match.group(1)!.replaceAll(RegExp('[.,]'), '');
    final value = double.parse('$units.${match.group(2)}');
    return value > 0 ? value : null;
  }
}
