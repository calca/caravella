import 'dart:math' as math;

/// A piece of text found in a photo, with its left and right ends (halfway
/// up the letters) in pixels.
class ReceiptTextPiece {
  const ReceiptTextPiece(
    this.text, {
    required this.start,
    required this.end,
    required this.height,
  });

  final String text;
  final math.Point<double> start;
  final math.Point<double> end;

  /// Height of the letters.
  final double height;
}

/// The rows of a receipt as printed, top to bottom, one per line.
///
/// Text recognition reads a receipt's columns apart: "TOTAL" comes in one
/// block and its "12,50" in another. Pieces at the same height are put back
/// on one row, also when the photo is a little tilted.
String receiptRows(List<ReceiptTextPiece> pieces) {
  if (pieces.isEmpty) return '';

  // How much the photo is tilted: the angle of the longest pieces, where the
  // ends are most precise.
  final byLength = [...pieces]
    ..sort((a, b) => _length(b).compareTo(_length(a)));
  final angles = [
    for (final p in byLength.take(math.max(1, pieces.length ~/ 2)))
      math.atan2(p.end.y - p.start.y, p.end.x - p.start.x),
  ]..sort();
  final tilt = angles[angles.length ~/ 2];
  final sin = math.sin(-tilt), cos = math.cos(-tilt);

  final placed = [
    for (final p in pieces)
      _Placed(
        p,
        left: p.start.x * cos - p.start.y * sin,
        right: p.end.x * cos - p.end.y * sin,
        middle:
            (p.start.x * sin +
                p.start.y * cos +
                p.end.x * sin +
                p.end.y * cos) /
            2,
      ),
  ]..sort((a, b) => a.middle.compareTo(b.middle));

  final rows = <List<_Placed>>[];
  for (final piece in placed) {
    List<_Placed>? nearest;
    var distance = double.infinity;
    for (final row in rows) {
      if (row.any((other) => other.overlaps(piece))) continue;
      for (final other in row) {
        final d = (other.middle - piece.middle).abs();
        final reach = math.min(other.piece.height, piece.piece.height) * 0.6;
        if (d <= reach && d < distance) {
          nearest = row;
          distance = d;
        }
      }
    }
    if (nearest == null) {
      rows.add([piece]);
    } else {
      nearest.add(piece);
    }
  }

  return rows
      .map(
        (row) => (row..sort((a, b) => a.left.compareTo(b.left)))
            .map((p) => p.piece.text)
            .join(' '),
      )
      .join('\n');
}

double _length(ReceiptTextPiece p) => p.start.distanceTo(p.end);

class _Placed {
  const _Placed(
    this.piece, {
    required this.left,
    required this.right,
    required this.middle,
  });

  final ReceiptTextPiece piece;
  final double left;
  final double right;
  final double middle;

  /// Whether the two are one above the other rather than side by side (a
  /// little overlap is only imprecision).
  bool overlaps(_Placed other) {
    final shared = math.min(right, other.right) - math.max(left, other.left);
    final shorter = math.min(right - left, other.right - other.left);
    return shared > shorter * 0.3;
  }
}
