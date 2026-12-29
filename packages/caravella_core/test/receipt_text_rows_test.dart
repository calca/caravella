import 'dart:math';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// A piece at [x], [y], [width] long, on a photo tilted by [degrees].
ReceiptTextPiece piece(
  String text,
  double x,
  double y,
  double width, {
  double degrees = 0,
  double height = 40,
}) {
  final a = degrees * pi / 180;
  Point<double> turn(double x, double y) =>
      Point(x * cos(a) - y * sin(a), x * sin(a) + y * cos(a));
  return ReceiptTextPiece(
    text,
    start: turn(x, y),
    end: turn(x + width, y),
    height: height,
  );
}

void main() {
  // The names in one block, the prices in another, as ML Kit gives them.
  List<ReceiptTextPiece> receipt(double degrees) => [
    piece('BAR ROMA', 350, 100, 300, degrees: degrees),
    piece('Caffe', 90, 200, 150, degrees: degrees),
    piece('Cornetto', 90, 245, 220, degrees: degrees),
    piece('TOTALE COMPLESSIVO', 90, 295, 370, degrees: degrees, height: 55),
    piece('1,20', 830, 200, 80, degrees: degrees),
    piece('1,50', 830, 245, 80, degrees: degrees),
    piece('2,70', 830, 295, 80, degrees: degrees, height: 55),
  ];
  const rows = 'BAR ROMA\nCaffe 1,20\nCornetto 1,50\nTOTALE COMPLESSIVO 2,70';

  test('puts names and prices back on their row', () {
    expect(receiptRows(receipt(0)), rows);
  });

  test('also when the photo is tilted', () {
    expect(receiptRows(receipt(6)), rows);
    expect(receiptRows(receipt(-6)), rows);
  });

  test('keeps apart rows printed close to each other', () {
    expect(
      receiptRows([piece('one', 90, 100, 200), piece('two', 90, 118, 200)]),
      'one\ntwo',
    );
  });

  test('nothing found', () => expect(receiptRows(const []), ''));
}
