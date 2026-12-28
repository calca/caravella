import '../../model/expense_details.dart';
import '../../model/expense_split.dart';
import 'csv_table.dart';
import 'import_draft.dart';

/// What a column of a generic CSV holds (#818).
enum CsvField { date, name, amount, paidBy, category, note, splitAmong }

/// Which column holds each [CsvField] (its index), or none.
typedef CsvColumns = Map<CsvField, int?>;

/// Any spreadsheet of expenses as CSV (#818): a header line, then one
/// expense a row. The columns are found from the header ([detect], in the
/// app's five languages and Caravella's own export), and can be changed
/// before reading ([read]). Date, description and amount are needed.
abstract final class CsvImport {
  /// Header words for each field, lower case, in en, it, es, pt and zh.
  static const Map<CsvField, List<String>> _words = {
    CsvField.date: [
      'date',
      'data',
      'fecha',
      'day',
      'giorno',
      'día',
      'dia',
      '日期',
    ],
    CsvField.name: [
      'description',
      'descrizione',
      'descripción',
      'descrição',
      'name',
      'nome',
      'nombre',
      'title',
      'titolo',
      'expense',
      'spesa',
      'gasto',
      'despesa',
      'merchant',
      'payee',
      '描述',
      '名称',
      '支出',
    ],
    CsvField.amount: [
      'amount',
      'importo',
      'importe',
      'cantidad',
      'valor',
      'valore',
      'cost',
      'costo',
      'custo',
      'total',
      'totale',
      'price',
      'prezzo',
      'precio',
      'preço',
      'sum',
      'cifra',
      '金额',
      '费用',
    ],
    CsvField.paidBy: [
      'paid by',
      'pagato da',
      'pagado por',
      'pago por',
      'payer',
      'paid',
      'pagato',
      'who',
      'chi',
      'quién',
      'quem',
      '付款人',
      '支付人',
    ],
    CsvField.category: [
      'category',
      'categoria',
      'categoría',
      'type',
      'tipo',
      '类别',
      '分类',
    ],
    CsvField.note: ['note', 'notes', 'nota', 'notas', 'memo', 'comment', '备注'],
    CsvField.splitAmong: [
      'split among',
      'divisa tra',
      'dividido entre',
      'dividida entre',
      'for whom',
      'per chi',
      '平分人',
    ],
  };

  /// The column of each field, from [header]: an exact header word first,
  /// then a header containing one; each column used once.
  static CsvColumns detect(List<String> header) {
    final h = [for (final c in header) c.toLowerCase().trim()];
    final used = <int>{};
    final found = <CsvField, int?>{};
    // Longer, more specific fields first ("paid by" before "paid").
    for (final exact in [true, false]) {
      for (final field in CsvField.values) {
        if (found[field] != null) continue;
        for (final word in _words[field]!) {
          final i = [
            for (var k = 0; k < h.length; k++)
              if (!used.contains(k) &&
                  (exact ? h[k] == word : h[k].contains(word)))
                k,
          ].firstOrNull;
          if (i != null) {
            found[field] = i;
            used.add(i);
            break;
          }
        }
      }
    }
    return {for (final f in CsvField.values) f: found[f]};
  }

  /// Whether [columns] has what an expense needs.
  static bool complete(CsvColumns columns) =>
      columns[CsvField.date] != null &&
      columns[CsvField.name] != null &&
      columns[CsvField.amount] != null;

  /// The draft of [table] with [columns]. Without a "paid by" column, or
  /// for a row without one, [payer] paid; [otherCategory] names the
  /// category of rows without one; "split among" names ("Luca; Marco") are
  /// people of the group, [everyone] (or empty) for all of them.
  static ImportDraft read(
    CsvTable table,
    CsvColumns columns, {
    required String payer,
    String otherCategory = 'Other',
    Set<String> everyone = const {'everyone', 'tutti', 'todos', '所有人'},
  }) {
    final names = ImportNames();
    String cell(List<String> row, CsvField f) => CsvTable.cell(row, columns[f]);
    final dayFirst = ImportValues.dayFirst(
      table.rows.map((r) => cell(r, CsvField.date)),
    );
    // Money in (#877) is a negative amount, as Caravella exports it. A file
    // whose amounts are mostly negative (a bank statement: spending is a
    // debit) is read the other way round: its positive rows come back.
    final amounts = [
      for (final row in table.rows)
        ImportValues.amount(cell(row, CsvField.amount)),
    ];
    final flip =
        amounts.where((a) => a != null && a < 0).length >
        amounts.where((a) => a != null && a > 0).length;
    final rows = <(List<String>, DateTime, double)>[];
    var skipped = 0, income = 0;
    for (final (i, row) in table.rows.indexed) {
      final date = ImportValues.date(
        cell(row, CsvField.date),
        dayFirst: dayFirst,
      );
      final amount = switch (amounts[i]) {
        final a? when flip => -a,
        final a => a,
      };
      if (date == null || amount == null || amount == 0) {
        skipped++;
        continue;
      }
      if (amount < 0) income++;
      rows.add((row, date, amount));
    }
    // "Anna: 50.00; Marco: 34.00" (Caravella's export, #878 and #879): each
    // one's part of the row's amount, in cents. Null for anything else.
    Map<String, int>? parts(List<String> row, CsvField field, double amount) {
      final found = <String, int>{};
      final text = cell(row, field);
      if (!text.contains(';')) return null;
      final pieces = text.split(';').where((p) => p.trim().isNotEmpty);
      for (final piece in pieces) {
        final colon = piece.lastIndexOf(':');
        if (colon < 1) return null;
        final name = piece.substring(0, colon).trim();
        final value = ImportValues.amount(piece.substring(colon + 1).trim());
        if (name.isEmpty || value == null || value <= 0) return null;
        found[name] = (found[name] ?? 0) + (value * 100).round();
      }
      final sum = found.values.fold(0, (a, b) => a + b);
      return found.isNotEmpty && sum == (amount.abs() * 100).round()
          ? found
          : null;
    }

    // Everyone who paid, then whoever a split names.
    for (final (row, _, amount) in rows) {
      if (parts(row, CsvField.paidBy, amount) case final several?) {
        several.keys.forEach(names.person);
        continue;
      }
      final who = cell(row, CsvField.paidBy);
      names.person(who.isEmpty ? payer : who);
    }
    if (rows.isEmpty) names.person(payer);
    // "Luca; Marco" (Caravella's export) splits on ";" only, so a name
    // with a comma ("Rossi, Mario") stays one person; "Luca, Marco" from
    // another spreadsheet splits on ",".
    List<String> splitNames(List<String> row) {
      final text = cell(row, CsvField.splitAmong);
      return [
        for (final n in text.split(text.contains(';') ? ';' : ','))
          if (n.trim().isNotEmpty && !everyone.contains(n.trim().toLowerCase()))
            n.trim(),
      ];
    }

    for (final (row, _, amount) in rows) {
      (parts(row, CsvField.splitAmong, amount)?.keys ?? splitNames(row))
          .forEach(names.person);
    }
    final people = names.people;
    Map<String, int> byId(Map<String, int> byName) => {
      for (final e in byName.entries) names.person(e.key).id: e.value,
    };
    final expenses = <ExpenseDetails>[];
    for (final (row, date, amount) in rows) {
      final paid = parts(row, CsvField.paidBy, amount);
      final split = parts(row, CsvField.splitAmong, amount);
      final who = paid == null
          ? cell(row, CsvField.paidBy)
          : paid.entries.reduce((a, b) => b.value > a.value ? b : a).key;
      expenses.add(
        ExpenseDetails(
          name: cell(row, CsvField.name),
          amount: (amount * 100).round() / 100,
          paidBy: names.person(who.isEmpty ? payer : who),
          payers: paid == null ? null : byId(paid),
          split: split == null
              ? null
              : ExpenseSplit(SplitMode.amounts, byId(split)),
          category: names.category(
            cell(row, CsvField.category),
            fallback: otherCategory,
          ),
          date: date,
          note: cell(row, CsvField.note).isEmpty
              ? null
              : cell(row, CsvField.note),
          sharedWith: switch (splitNames(row)) {
            final some when some.isNotEmpty && some.length < people.length => [
              for (final n in some) names.person(n).id,
            ],
            _ => null,
          },
        ),
      );
    }
    return ImportDraft(
      participants: people,
      categories: names.categories,
      expenses: expenses,
      skippedRows: skipped,
      incomeRows: income,
    );
  }
}
