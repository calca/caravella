import '../../model/expense_details.dart';
import '../../model/expense_participant.dart';
import '../../model/settle_payment.dart';
import 'csv_table.dart';
import 'import_draft.dart';

/// A Splitwise group exported as a spreadsheet (#818): `Date, Description,
/// Category, Cost, Currency`, then one column per person with what the
/// row means for them, paid minus owed (the payer of a 100 € dinner for
/// two: 50; the other: -50). A blank row and a "Total balance" row close
/// it. Who paid isn't written: it's the one with a positive value.
///
/// Each row becomes, in the currency most rows are in (the others are left
/// out, counted in [ImportDraft.otherCurrencyRows]):
/// - a repayment (category "Payment"): a [SettlePayment] from who has
///   the positive value to who has the negative one;
/// - one payer, equal shares: one expense, for everyone or for those it
///   was split among ([ExpenseDetails.sharedWith], #733);
/// - one payer, unequal shares: one expense per person, for that person
///   ([ImportDraft.splitIntoParts]);
/// - several payers: one expense per payer and debtor, so the balances
///   stay right ([ImportDraft.severalPayers]);
/// - nothing owed by anyone (someone paid only for themselves): skipped,
///   the file doesn't say who.
abstract final class SplitwiseImport {
  static const _fixed = ['date', 'description', 'category', 'cost', 'currency'];

  /// Whether [table] looks like a Splitwise export.
  static bool recognizes(CsvTable table) {
    final h = [for (final c in table.header) c.toLowerCase()];
    return h.length > _fixed.length &&
        [
          for (var i = 0; i < _fixed.length; i++) h[i] == _fixed[i],
        ].every((ok) => ok);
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
    final rows = [
      for (final row in table.rows)
        if (CsvTable.cell(row, 1).toLowerCase() != 'total balance' &&
            CsvTable.cell(row, 0).isNotEmpty)
          row,
    ];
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
    var skipped = 0, otherCurrency = 0, parts = 0, several = 0;
    for (final row in rows) {
      final date = ImportValues.date(CsvTable.cell(row, 0), dayFirst: dayFirst);
      final cost = ImportValues.amount(CsvTable.cell(row, 3));
      if (date == null || cost == null || cost <= 0) {
        skipped++;
        continue;
      }
      final code = CsvTable.cell(row, 4).toUpperCase();
      if (currency != null && code.isNotEmpty && code != currency) {
        otherCurrency++;
        continue;
      }
      // Each person's value, in cents.
      final net = <ExpenseParticipant, int>{
        for (var i = 0; i < people.length; i++)
          people[i]:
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

      if (categoryName.toLowerCase() == 'payment') {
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
      final category = names.category(categoryName, fallback: otherCategory);
      ExpenseDetails expense(
        ExpenseParticipant paidBy,
        int cents,
        List<ExpenseParticipant>? forWhom, {
        String? suffix,
      }) => ExpenseDetails(
        name: suffix == null ? description : '$description ($suffix)',
        amount: cents / 100,
        paidBy: paidBy,
        category: category,
        date: date,
        sharedWith: forWhom == null || forWhom.length == people.length
            ? null
            : [for (final p in forWhom) p.id],
      );

      if (positives.length > 1) {
        several++;
        for (final (from, to, cents) in _pairs(positives, negatives)) {
          expenses.add(expense(from, cents, [to]));
        }
        continue;
      }
      final payer = positives.single.key;
      final costCents = (cost * 100).round();
      final shares = <ExpenseParticipant, int>{
        for (final e in negatives) e.key: -e.value,
        if (costCents - net[payer]! > 0) payer: costCents - net[payer]!,
      };
      final values = shares.values;
      final even =
          values.reduce((a, b) => a > b ? a : b) -
              values.reduce((a, b) => a < b ? a : b) <=
          1;
      if (even) {
        expenses.add(
          expense(payer, costCents, [
            for (final p in people)
              if (shares.containsKey(p)) p,
          ]),
        );
      } else {
        parts++;
        for (final e in shares.entries) {
          expenses.add(expense(payer, e.value, [e.key], suffix: e.key.name));
        }
      }
    }

    return ImportDraft(
      participants: people,
      categories: names.categories,
      expenses: expenses,
      payments: payments,
      currencyCode: currency,
      skippedRows: skipped,
      otherCurrencyRows: otherCurrency,
      splitIntoParts: parts,
      severalPayers: several,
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
