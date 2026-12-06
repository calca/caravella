/// A CSV file read into rows of cells (#818): the separator (`,` `;` or a
/// tab) found from the first line, quotes ("a, b", "say ""hi""") and line
/// breaks inside quotes handled, a byte order mark dropped, empty lines
/// left out.
class CsvTable {
  final List<String> header;
  final List<List<String>> rows;
  final String separator;

  const CsvTable(this.header, this.rows, this.separator);

  /// Reads [text]; a file with no line has an empty [header].
  factory CsvTable.parse(String text) {
    if (text.startsWith('﻿')) text = text.substring(1);
    final separator = _separatorOf(text);
    final lines = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(c);
        }
      } else if (c == '"') {
        quoted = true;
      } else if (c == separator) {
        row.add(cell.toString());
        cell.clear();
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        row.add(cell.toString());
        cell.clear();
        lines.add(row);
        row = <String>[];
      } else {
        cell.write(c);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) {
      row.add(cell.toString());
      lines.add(row);
    }
    final kept = [
      for (final l in lines)
        if (l.any((c) => c.trim().isNotEmpty)) [for (final c in l) c.trim()],
    ];
    if (kept.isEmpty) return CsvTable(const [], const [], separator);
    return CsvTable(kept.first, kept.sublist(1), separator);
  }

  /// The separator used most in the first line, outside quotes.
  static String _separatorOf(String text) {
    final counts = {',': 0, ';': 0, '\t': 0};
    var quoted = false;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (c == '\n' && !quoted) break;
      if (c == '"') quoted = !quoted;
      if (!quoted && counts.containsKey(c)) counts[c] = counts[c]! + 1;
    }
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  /// The cell at [column] of [row], or '' past its end.
  static String cell(List<String> row, int? column) =>
      column == null || column < 0 || column >= row.length ? '' : row[column];
}

/// Amounts and dates as people write them in a spreadsheet.
abstract final class ImportValues {
  /// "12", "12.5", "12,50", "1.234,56", "1,234.56", "€ 12,00", "-3":
  /// the number, or null when there is none.
  static double? amount(String text) {
    var s = text.replaceAll(RegExp(r'[^0-9,.\-]'), '');
    if (s.isEmpty || s == '-') return null;
    final negative = s.startsWith('-');
    s = s.replaceAll('-', '');
    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');
    String digits;
    if (lastComma >= 0 && lastDot >= 0) {
      // Both: the last one is the decimal separator.
      final decimal = lastComma > lastDot ? ',' : '.';
      final thousands = decimal == ',' ? '.' : ',';
      digits = s.replaceAll(thousands, '').replaceAll(decimal, '.');
    } else if (lastComma >= 0 || lastDot >= 0) {
      final sep = lastComma >= 0 ? ',' : '.';
      final parts = s.split(sep);
      // "1.234" or "1,234,567": thousands; "12,5" or "12.50": decimals.
      final thousands =
          parts.length > 2 ||
          (parts.length == 2 && parts.last.length == 3 && parts.first != '0');
      digits = thousands ? parts.join() : parts.join('.');
    } else {
      digits = s;
    }
    final value = double.tryParse(digits);
    if (value == null) return null;
    return negative ? -value : value;
  }

  /// How the dates of a file are written: day first (31/12/2026), month
  /// first (12/31/2026), or year first (2026-12-31, always read as such).
  /// Decided from all of [samples]: a first number over 12 means day
  /// first, a second one over 12 month first; otherwise [monthFirst].
  static bool dayFirst(Iterable<String> samples, {bool monthFirst = false}) {
    for (final s in samples) {
      final parts = _numbers(s);
      if (parts == null || parts[0] > 31) continue;
      if (parts[0] > 12) return true;
      if (parts[1] > 12) return false;
    }
    return !monthFirst;
  }

  /// [text] as a date, with [dayFirst] for the ambiguous "01/02/2026";
  /// null when it isn't one.
  static DateTime? date(String text, {bool dayFirst = true}) {
    final parts = _numbers(text);
    if (parts == null) return null;
    int year, month, day;
    if (parts[0] > 31) {
      (year, month, day) = (parts[0], parts[1], parts[2]);
    } else {
      (day, month) = dayFirst ? (parts[0], parts[1]) : (parts[1], parts[0]);
      year = parts[2] < 100 ? 2000 + parts[2] : parts[2];
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final d = DateTime(year, month, day);
    return d.month == month ? d : null;
  }

  /// The first three numbers of a date ("2026-12-31", "31/12/26",
  /// "31.12.2026 10:30"), or null.
  static List<int>? _numbers(String text) {
    final m = RegExp(
      r'^\s*(\d{1,4})[-/.](\d{1,2})[-/.](\d{1,4})',
    ).firstMatch(text);
    if (m == null) return null;
    return [for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)];
  }
}
