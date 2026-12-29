import 'dart:math';

import 'package:caravella_core/caravella_core.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// [ReceiptTextRecognizer] backed by on-device ML Kit text recognition
/// (Latin script).
class MlKitReceiptTextRecognizer implements ReceiptTextRecognizer {
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  @override
  Future<String> recognizeText(String imagePath) async {
    final recognizedText = await _textRecognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return receiptRows([
      for (final block in recognizedText.blocks)
        for (final line in block.lines) _piece(line),
    ]);
  }

  static ReceiptTextPiece _piece(TextLine line) {
    // Clockwise from the top left, following the text when it is tilted.
    final [topLeft, topRight, bottomRight, bottomLeft] = line.cornerPoints;
    Point<double> middle(Point<int> a, Point<int> b) =>
        Point((a.x + b.x) / 2, (a.y + b.y) / 2);
    return ReceiptTextPiece(
      line.text,
      start: middle(topLeft, bottomLeft),
      end: middle(topRight, bottomRight),
      height: topLeft.distanceTo(bottomLeft),
    );
  }

  @override
  Future<void> close() => _textRecognizer.close();
}
