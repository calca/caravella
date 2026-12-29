import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/services/receipt_text_parser.dart';

void main() {
  void total(String name, double? amount, String text) =>
      test(name, () => expect(ReceiptTextParser.amount(text), amount));

  group('the total, not the first price', () {
    total('Italian receipt', 14.30, '''
SUPERMERCATO ESEMPIO
P.IVA 01234567890
Tel. 000 1234567
DOCUMENTO COMMERCIALE
DESCRIZIONE IVA PREZZO(€)
PANE 4% 2,10
PROSCIUTTO 10% 8,90
2 x 1,65 3,30
SUBTOTALE 14,30
TOTALE COMPLESSIVO 14,30
DI CUI IVA 1,12
Contanti 20,00
Resto 5,70
01-12-2026 10:00
DOCUMENTO N. 0001-0001''');
    total('English, with tax and tip lines', 27.50, '''
THE CORNER CAFE
Soup 9.00
Sandwich 14.00
Subtotal 23.00
Sales tax 4.50
Total 27.50
Cash 30.00
Change 2.50''');
    total('Spanish', 31.40, '''
BAR EJEMPLO
Paella 24,00
Agua 7,40
Base imponible 28,55
IVA 10% 2,85
TOTAL (IVA INCLUIDO) 31,40
Efectivo 50,00
Cambio 18,60''');
    total('Portuguese', 18.75, '''
PADARIA EXEMPLO
Café 1,25
Almoço 17,50
Total a pagar 18,75
Dinheiro 20,00
Troco 1,25''');
  });

  total(
    'after a discount',
    45.00,
    'Item 50,00\nTotale 50,00\nSconto -5,00\nTotale 45,00',
  );
  total(
    'the full total wins over a later one',
    45.00,
    'TOTALE COMPLESSIVO 45,00\nTotale buoni 3,00',
  );
  total('price on the row below', 12.50, 'Caffe 1,20\nTOTALE\n€ 12,50');
  total('no total: what was paid', 12.50, 'Caffe 1,20\nImporto pagato 12,50');
  total(
    'no known word: the largest',
    9.90,
    'Caffe 1,20\nMenu 9,90\nAcqua 2,00',
  );
  total('thousands', 1234.56, 'TOTALE 1.234,56');
  total('thousands, English', 1234.56, 'TOTAL \$1,234.56');
  total('space after the comma', 2.15, 'TOTALE COMPLESSIVO 2, 15');
  total('zero read for O', 2.15, 'Penna 1,00\nT0TALE C0MPLESSIVO 2,15');
  total(
    'dates, percentages and times are no prices',
    null,
    '29.12.2026 09.19.10\nIVA 22,00%',
  );
  total('no text', null, '');

  test('the name is the first row that is not a date or a number', () {
    expect(
      ReceiptTextParser.description(
        '29/12/2026\n12345\nCARTOLERIA ESEMPIO\nVia X',
      ),
      'CARTOLERIA ESEMPIO',
    );
  });
}
