import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// #818: a group from a Splitwise export or any CSV of expenses.
void main() {
  group('CSV', () {
    test('separator, quotes, line breaks in quotes, BOM, empty lines', () {
      final t = CsvTable.parse(
        '﻿Date;Description;Amount\r\n'
        '2026-11-03;"Pizza; beer";12,50\r\n'
        '\r\n'
        '2026-11-04;"Said ""hi""\nthen left";3\n',
      );
      expect(t.separator, ';');
      expect(t.header, ['Date', 'Description', 'Amount']);
      expect(t.rows, [
        ['2026-11-03', 'Pizza; beer', '12,50'],
        ['2026-11-04', 'Said "hi"\nthen left', '3'],
      ]);
    });

    test('amounts as people write them', () {
      expect(ImportValues.amount('12'), 12);
      expect(ImportValues.amount('12,50'), 12.5);
      expect(ImportValues.amount('12.5'), 12.5);
      expect(ImportValues.amount('1.234,56'), 1234.56);
      expect(ImportValues.amount('1,234.56'), 1234.56);
      expect(ImportValues.amount('1.234'), 1234);
      expect(ImportValues.amount('0.125'), 0.125);
      expect(ImportValues.amount('€ 64,20'), 64.2);
      expect(ImportValues.amount('-50'), -50);
      expect(ImportValues.amount(''), isNull);
      expect(ImportValues.amount('n/a'), isNull);
    });

    test('dates: year first, day first, month first', () {
      expect(ImportValues.date('2026-12-31'), DateTime(2026, 12, 31));
      expect(ImportValues.date('31/12/2026'), DateTime(2026, 12, 31));
      expect(ImportValues.date('3.11.26'), DateTime(2026, 11, 3));
      expect(
        ImportValues.date('12/31/2026', dayFirst: false),
        DateTime(2026, 12, 31),
      );
      expect(ImportValues.date('31/02/2026'), isNull);
      expect(ImportValues.date('yesterday'), isNull);
      expect(ImportValues.dayFirst(['01/02/2026', '13/02/2026']), isTrue);
      expect(ImportValues.dayFirst(['02/13/2026']), isFalse);
      expect(ImportValues.dayFirst(['01/02/2026'], monthFirst: true), isFalse);
    });
  });

  group('Splitwise', () {
    const header = 'Date,Description,Category,Cost,Currency,Anna,Luca,Marco\n';
    ImportDraft read(String rows) =>
        SplitwiseImport.read(CsvTable.parse(header + rows));
    Map<String, double> balances(ImportDraft d) =>
        computeBalances(d.toGroup(title: 'Lisbon', currency: '€')).map(
          (id, v) => MapEntry(
            d.participants.firstWhere((p) => p.id == id).name,
            (v * 100).round() / 100,
          ),
        );

    test('recognized from its header', () {
      expect(SplitwiseImport.recognizes(CsvTable.parse(header)), isTrue);
      expect(
        SplitwiseImport.recognizes(CsvTable.parse('Date,Amount\n')),
        isFalse,
      );
    });

    test('equal shares among everyone, or among some', () {
      final d = read(
        '2026-11-12,Hotel,Accommodation,90.00,EUR,60.00,-30.00,-30.00\n'
        '2026-11-13,Pizza,Dining out,12.00,EUR,12.00,-12.00,0.00\n'
        '2026-11-14,Taxi,Transport,20.00,EUR,-10.00,10.00,0.00\n'
        '\n'
        '2026-11-30,Total balance, , ,EUR,62.00,-32.00,-30.00\n',
      );
      expect(d.participants.map((p) => p.name), ['Anna', 'Luca', 'Marco']);
      expect(d.expenses, hasLength(3));
      expect(d.currencyCode, 'EUR');
      final byName = {for (final e in d.expenses) e.name: e};
      expect(byName['Hotel']!.sharedWith, isNull);
      expect(byName['Hotel']!.paidBy.name, 'Anna');
      // Anna paid a pizza Luca ordered.
      final luca = d.participants[1];
      expect(byName['Pizza']!.sharedWith, [luca.id]);
      expect(byName['Taxi']!.sharedWith, hasLength(2));
      expect(balances(d), {'Anna': 62, 'Luca': -32, 'Marco': -30});
      expect(d.total, 122);
      expect(d.categories.map((c) => c.name), [
        'Accommodation',
        'Dining out',
        'Transport',
      ]);
    });

    test('a negative cost is money in (#877)', () {
      // Anna got 30 back for the three of them: she owes 10 to each other.
      final d = read(
        '2026-11-15,Deposit back,General,-30.00,EUR,-20.00,10.00,10.00\n',
      );
      final e = d.expenses.single;
      expect(e.amount, -30);
      expect(e.isIncome, isTrue);
      expect(e.paidBy.name, 'Anna');
      expect(e.sharedWith, isNull);
      expect(d.incomeRows, 1);
      expect(d.skippedRows, 0);
      expect(balances(d), {'Anna': -20, 'Luca': 10, 'Marco': 10});
    });

    test('a repayment is a payment, not an expense', () {
      final d = read(
        '2026-11-12,Dinner,Food,30,EUR,20,-10,-10\n'
        '2026-11-20,Luca paid Anna,Payment,10,EUR,-10,10,0\n',
      );
      expect(d.expenses, hasLength(1));
      expect(d.payments.single.amount, 10);
      expect(balances(d), {'Anna': 10, 'Luca': 0, 'Marco': -10});
    });

    test('unequal shares: one expense with exact amounts (#878)', () {
      final d = read('2026-11-12,Groceries,Food,100,EUR,70,-50,-20\n');
      final e = d.expenses.single;
      expect(e.name, 'Groceries');
      expect(e.split!.mode, SplitMode.amounts);
      expect(e.sharedWith, isNull);
      final [anna, luca, marco] = d.participants;
      expect(e.split!.parts, {luca.id: 5000, marco.id: 2000, anna.id: 3000});
      expect(balances(d), {'Anna': 70, 'Luca': -50, 'Marco': -20});
    });

    test('several payers: one expense, total and balances right (#879)', () {
      final d = read('2026-11-12,Party,Fun,90,EUR,30,30,-60\n');
      expect(d.severalPayers, 1);
      final e = d.expenses.single;
      final [anna, luca, _] = d.participants;
      expect(e.payers, {anna.id: 4500, luca.id: 4500});
      expect(d.total, 90);
      expect(balances(d), {'Anna': 30, 'Luca': 30, 'Marco': -60});
    });

    test('other currencies and rows without a payer are left out', () {
      final d = read(
        '2026-11-12,Dinner,Food,30,EUR,20,-10,-10\n'
        '2026-11-13,Dinner,Food,30,EUR,20,-10,-10\n'
        '2026-11-14,Souvenir,Shopping,15,USD,10,-5,-5\n'
        '2026-11-15,Own coffee,Food,3,EUR,0,0,0\n',
      );
      expect(d.expenses, hasLength(2));
      expect(d.otherCurrencyRows, 1);
      expect(d.skippedRows, 1);
    });

    test('an export in another language: Italian header and total', () {
      // As the Italian app writes it: header, blank row and total in
      // Italian, an odd cent Splitwise gave to one of the two.
      final d = SplitwiseImport.read(
        CsvTable.parse(
          'Data,Descrizione,Categorie,Costo,Valuta,Anna,Luca\n'
          ',,,,,,\n'
          '2022-08-02,Vignetta,Generali,13.3,EUR,-6.65,6.65\n'
          '2022-08-03,Hotel,Hotel,113.05,EUR,56.53,-56.53\n'
          '2022-08-04,Luca paga Anna,Pagamento,10,EUR,-10,10\n'
          ',,,,,,\n'
          '2026-12-07,Bilancio totale,,,EUR,39.88,-39.88\n',
        ),
      );
      expect(d.participants.map((p) => p.name), ['Anna', 'Luca']);
      expect(d.expenses.map((e) => e.name), ['Vignetta', 'Hotel']);
      expect(d.payments.single.amount, 10);
      expect(d.skippedRows, 0);
      expect(d.currencyCode, 'EUR');
      // Split evenly here: the odd cent is half a cent each.
      final group = d.toGroup(title: 'Viaggio', currency: '€');
      expect(computeSettlements(group).single.amount, closeTo(39.87, 0.011));
    });

    test('a file that is not an export is not taken for one', () {
      expect(
        SplitwiseImport.recognizes(
          CsvTable.parse(
            'Giorno,Cosa,Tipo,Quanto,Note,Chi\n'
            '2026-11-12,Pizza,Cibo,12,ok,Anna\n',
          ),
        ),
        isFalse,
      );
    });

    test('month-first dates, as the US export writes them', () {
      final d = read('11/13/26,Dinner,Food,30,EUR,20,-10,-10\n');
      expect(d.expenses.single.date, DateTime(2026, 11, 13));
    });
  });

  group('generic CSV', () {
    test('columns found from the header, in any of the languages', () {
      final c = CsvImport.detect([
        'Data',
        'Descrizione',
        'Importo €',
        'Pagato da',
        'Tipo',
      ]);
      expect(c[CsvField.date], 0);
      expect(c[CsvField.name], 1);
      expect(c[CsvField.amount], 2);
      expect(c[CsvField.paidBy], 3);
      expect(c[CsvField.category], 4);
      expect(c[CsvField.note], isNull);
      expect(CsvImport.complete(c), isTrue);
      expect(CsvImport.complete(CsvImport.detect(['Date', 'Amount'])), false);
    });

    test('a spreadsheet becomes expenses; bad rows are counted', () {
      final table = CsvTable.parse(
        'Data;Descrizione;Importo;Chi;Tipo\n'
        '03/11/2026;Spesa Esselunga;64,20;Anna;Casa\n'
        '14/11/2026;Bolletta luce;88,00;Luca;Bollette\n'
        '15/11/2026;Pizza;;Sara;Cibo\n'
        '16/11/2026;Pane;2,10;;Cibo\n',
      );
      final d = CsvImport.read(
        table,
        CsvImport.detect(table.header),
        payer: 'Anna',
      );
      expect(d.expenses, hasLength(3));
      expect(d.skippedRows, 1);
      expect(d.participants.map((p) => p.name), ['Anna', 'Luca']);
      expect(d.expenses.first.date, DateTime(2026, 11, 3));
      expect(d.expenses.last.paidBy.name, 'Anna', reason: 'no payer: Anna');
      expect(d.total, closeTo(154.3, 1e-9));
    });

    test('Caravella\'s own export comes back, split included', () {
      final table = CsvTable.parse(
        'Expense name,Amount,Paid by,Category,Date,Note,Location,Split among\n'
        'Pizza,12.00,Anna,Food,2026-12-06,,,Luca\n'
        'Hotel,90.00,Anna,Stay,2026-12-05,sea view,,Everyone\n'
        'Taxi,20.00,Luca,Transport,2026-12-06,,,Luca; Marco\n',
      );
      final d = CsvImport.read(
        table,
        CsvImport.detect(table.header),
        payer: 'Anna',
      );
      final byName = {for (final e in d.expenses) e.name: e};
      expect(d.participants.map((p) => p.name), ['Anna', 'Luca', 'Marco']);
      expect(byName['Hotel']!.sharedWith, isNull);
      expect(byName['Hotel']!.note, 'sea view');
      expect(byName['Pizza']!.sharedWith, [d.participants[1].id]);
      expect(byName['Taxi']!.sharedWith, hasLength(2));
    });

    test('money in from Caravella\'s export comes back negative (#877)', () {
      final table = CsvTable.parse(
        'Expense name,Amount,Paid by,Category,Date\n'
        'Hotel,90.00,Anna,Stay,2026-12-05\n'
        'Deposit back,-30.00,Anna,Stay,2026-12-07\n',
      );
      final d = CsvImport.read(
        table,
        CsvImport.detect(table.header),
        payer: 'Anna',
      );
      final byName = {for (final e in d.expenses) e.name: e};
      expect(byName['Deposit back']!.amount, -30);
      expect(byName['Hotel']!.amount, 90);
      expect(d.incomeRows, 1);
      expect(d.total, 60);
    });

    test('a bank statement, spending negative, is read the other way', () {
      final table = CsvTable.parse(
        'Date;Description;Amount\n'
        '03/11/2026;Esselunga;-64,20\n'
        '04/11/2026;Electricity;-88,00\n'
        '05/11/2026;Refund;20,00\n',
      );
      final d = CsvImport.read(
        table,
        CsvImport.detect(table.header),
        payer: 'Anna',
      );
      expect(d.expenses.map((e) => e.amount), [64.2, 88, -20]);
      expect(d.incomeRows, 1);
      expect(d.skippedRows, 0);
    });

    test('split names: ";" first, so a name with a comma stays one', () {
      final table = CsvTable.parse(
        'Date,Name,Amount,Paid by,Split among\n'
        '2026-12-01,A,10,Anna,"Rossi, Mario;"\n'
        '2026-12-01,B,10,Anna,"Rossi, Mario; Luca"\n'
        '2026-12-01,C,10,Anna,"Luca, Sara"\n',
      );
      final d = CsvImport.read(
        table,
        CsvImport.detect(table.header),
        payer: 'Anna',
      );
      expect(d.participants.map((p) => p.name), [
        'Anna',
        'Rossi, Mario',
        'Luca',
        'Sara',
      ]);
      expect(d.expenses.map((e) => e.sharedWith?.length), [1, 2, 2]);
    });
  });
}
