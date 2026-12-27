import '../../model/expense_details.dart';
import '../../model/expense_participant.dart';
import '../../model/expense_split.dart';
import '../../model/settle_payment.dart';
import 'csv_table.dart';
import 'import_draft.dart';

/// A Splitwise group exported as a spreadsheet (#818): `Date, Description,
/// Category, Cost, Currency`, then one column per person with what the
/// row means for them, paid minus owed (the payer of a 100 € dinner for
/// two: 50; the other: -50). A blank row and a "Total balance" row close
/// it. Who paid isn't written: it's the one with a positive value.
///
/// The header is in the language of the exporting app ("Data, Descrizione,
/// Categorie, Costo, Valuta" in Italian), so the file is recognized from
/// its shape: a date, a cost and a currency code in the first, fourth and
/// fifth columns, people after them.
///
/// Each row becomes, in the currency most rows are in (the others are left
/// out, counted in [ImportDraft.otherCurrencyRows]):
/// - a repayment (category "Payment"): a [SettlePayment] from who has
///   the positive value to who has the negative one;
/// - one payer, equal shares: one expense, for everyone or for those it
///   was split among ([ExpenseDetails.sharedWith], #733);
/// - one payer, unequal shares: one expense with exact amounts
///   ([ExpenseDetails.split], #878);
/// - several payers: one expense paid by all of them
///   ([ExpenseDetails.payers], #879). The file says what each got back, not
///   what they paid: what they paid for themselves is taken as equal, so
///   total and balances are right ([ImportDraft.severalPayers]);
/// - nothing owed by anyone (someone paid only for themselves): skipped,
///   the file doesn't say who.
abstract final class SplitwiseImport {
  static const _fixed = ['date', 'description', 'category', 'cost', 'currency'];

  /// The repayment category, in the languages Splitwise exports in.
  static const _payment = {
    'payment',
    'pagamento',
    'pago',
    'paiement',
    'zahlung',
    'betaling',
    '付款',
  };

  static final _currencyCode = RegExp(r'^[A-Za-z]{3}$');

  /// Whether [table] looks like a Splitwise export: the English header, or
  /// (any language) most rows with a date, a cost and a currency code where
  /// Splitwise puts them.
  static bool recognizes(CsvTable table) {
    final h = [for (final c in table.header) c.toLowerCase()];
    if (h.length <= _fixed.length) return false;
    if ([
      for (var i = 0; i < _fixed.length; i++) h[i] == _fixed[i],
    ].every((ok) => ok)) {
      return true;
    }
    final rows = _expenseRows(table);
    if (rows.isEmpty) return false;
    final shaped = rows.where(
      (r) =>
          (ImportValues.date(CsvTable.cell(r, 0)) != null ||
              ImportValues.date(CsvTable.cell(r, 0), dayFirst: false) !=
                  null) &&
          ImportValues.amount(CsvTable.cell(r, 3)) != null &&
          _currencyCode.hasMatch(CsvTable.cell(r, 4)),
    );
    return shaped.length * 2 > rows.length;
  }

  /// The rows that are expenses or repayments: without the closing total
  /// ("Total balance", "Bilancio totale"…: the last row, with no cost).
  static List<List<String>> _expenseRows(CsvTable table) {
    final rows = [
      for (final row in table.rows)
        if (CsvTable.cell(row, 1).toLowerCase() != 'total balance' &&
            CsvTable.cell(row, 0).isNotEmpty)
          row,
    ];
    if (rows.isNotEmpty && CsvTable.cell(rows.last, 3).isEmpty) {
      rows.removeLast();
    }
    return rows;
  }

  /// The draft of [table]; [otherCategory] names the category of rows
  /// without one. Throws [FormatException] when it isn't a Splitwise export.
  static ImportDraft read(CsvTable table, {String otherCategory = 'Other'}) {
    if (!recognizes(table)) {
      throw const FormatException('Not a Splitwise export');
    }
    final names = ImportNames();
    final people = [
      for (final name in table.header.sublist(_fixed.length))
        names.person(name),
    ];
    final rows = _expenseRows(table);
    final dayFirst = ImportValues.dayFirst(
      rows.map((r) => CsvTable.cell(r, 0)),
      monthFirst: true,
    );
    final currencies = <String, int>{};
    for (final r in rows) {
      final c = CsvTable.cell(r, 4).toUpperCase();
      if (c.isNotEmpty) currencies[c] = (currencies[c] ?? 0) + 1;
    }
    final currency = currencies.isEmpty
        ? null
        : currencies.entries.reduce((a, b) => b.value > a.value ? b : a).key;

    final expenses = <ExpenseDetails>[];
    final payments = <SettlePayment>[];
    var skipped = 0, otherCurrency = 0, several = 0, income = 0;
    for (final row in rows) {
      final date = ImportValues.date(CsvTable.cell(row, 0), dayFirst: dayFirst);
      final signedCost = ImportValues.amount(CsvTable.cell(row, 3));
      if (date == null || signedCost == null || signedCost == 0) {
        skipped++;
        continue;
      }
      // A negative cost is money back (#877): read as the mirror of an
      // expense — who has it "paid" — and stored negative.
      final sign = signedCost < 0 ? -1 : 1;
      final cost = signedCost.abs();
      final code = CsvTable.cell(row, 4).toUpperCase();
      if (currency != null && code.isNotEmpty && code != currency) {
        otherCurrency++;
        continue;
      }
      // Each person's value, in cents.
      final net = <ExpenseParticipant, int>{
        for (var i = 0; i < people.length; i++)
          people[i]:
              sign *
              ((ImportValues.amount(CsvTable.cell(row, _fixed.length + i)) ??
                          0) *
                      100)
                  .round(),
      };
      final positives = [
        for (final e in net.entries)
          if (e.value > 0) e,
      ];
      final negatives = [
        for (final e in net.entries)
          if (e.value < 0) e,
      ];
      final description = CsvTable.cell(row, 1);
      final categoryName = CsvTable.cell(row, 2);

      if (_payment.contains(categoryName.toLowerCase())) {
        for (final (from, to, cents) in _pairs(positives, negatives)) {
          payments.add(
            SettlePayment(
              fromId: from.id,
              toId: to.id,
              amount: cents / 100,
              date: date,
            ),
          );
        }
        if (positives.isEmpty) skipped++;
        continue;
      }
      if (positives.isEmpty) {
        skipped++;
        continue;
      }
      if (sign < 0) income++;
      final category = names.category(categoryName, fallback: otherCategory);
      final costCents = (cost * 100).round();
      ExpenseDetails expense(
        Map<ExpenseParticipant, int> paid,
        Map<ExpenseParticipant, int> shares,
      ) {
        final values = shares.values;
        final even =
            values.reduce((a, b) => a > b ? a : b) -
                values.reduce((a, b) => a < b ? a : b) <=
            1;
        return ExpenseDetails(
          name: description,
          amount: sign * costCents / 100,
          paidBy: paid.entries.reduce((a, b) => b.value > a.value ? b : a).key,
          payers: {for (final e in paid.entries) e.key.id: e.value},
          category: category,
          date: date,
          sharedWith: !even || shares.length == people.length
              ? null
              : [
                  for (final p in people)
                    if (shares.containsKey(p)) p.id,
                ],
          split: even
              ? null
              : ExpenseSplit(SplitMode.amounts, {
                  for (final e in shares.entries) e.key.id: e.value,
                }),
        );
      }

      // What the payers got back is what they paid less their own share:
      // the rest of the cost, which they paid for themselves.
      final back = positives.fold(0, (sum, e) => sum + e.value);
      final own = allocateCents(costCents > back ? costCents - back : 0, {
        for (final e in positives) e.key.id: 1,
      });
      if (negatives.isEmpty && own.isEmpty) {
        skipped++;
        continue;
      }
      if (positives.length > 1) several++;
      expenses.add(
        expense(
          {for (final e in positives) e.key: e.value + (own[e.key.id] ?? 0)},
          {
            for (final e in negatives) e.key: -e.value,
            for (final e in positives)
              if ((own[e.key.id] ?? 0) > 0) e.key: own[e.key.id]!,
          },
        ),
      );
    }

    return ImportDraft(
      participants: people,
      categories: names.categories,
      expenses: expenses,
      payments: payments,
      currencyCode: currency,
      skippedRows: skipped,
      otherCurrencyRows: otherCurrency,
      severalPayers: several,
      incomeRows: income,
    );
  }

  /// Who owes whom how much (cents), largest first, settling [positives]
  /// against [negatives].
  static List<(ExpenseParticipant, ExpenseParticipant, int)> _pairs(
    List<MapEntry<ExpenseParticipant, int>> positives,
    List<MapEntry<ExpenseParticipant, int>> negatives,
  ) {
    final credit = [
      for (final e in positives) [e.key, e.value],
    ];
    final debt = [
      for (final e in negatives) [e.key, -e.value],
    ];
    final pairs = <(ExpenseParticipant, ExpenseParticipant, int)>[];
    var i = 0, j = 0;
    while (i < credit.length && j < debt.length) {
      final amount = (credit[i][1] as int) < (debt[j][1] as int)
          ? credit[i][1] as int
          : debt[j][1] as int;
      if (amount > 0) {
        pairs.add((
          credit[i][0] as ExpenseParticipant,
          debt[j][0] as ExpenseParticipant,
          amount,
        ));
      }
      credit[i][1] = (credit[i][1] as int) - amount;
      debt[j][1] = (debt[j][1] as int) - amount;
      if (credit[i][1] == 0) i++;
      if (debt[j][1] == 0) j++;
    }
    return pairs;
  }
}
