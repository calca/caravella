import 'dart:io';
import 'package:caravella_core/caravella_core.dart' hide ImageSource;
import 'package:image_picker/image_picker.dart';

/// Service for scanning receipts using on-device OCR.
///
/// Text recognition comes from [GmsIntegrations.createReceiptTextRecognizer]
/// (ML Kit); builds without it (F-Droid) report [isAvailable] false and the
/// expense form hides the scan buttons. The amount/description parsing here
/// is plain Dart.
class ReceiptScannerService {
  static final ReceiptScannerService _instance =
      ReceiptScannerService._internal();
  factory ReceiptScannerService() => _instance;
  ReceiptScannerService._internal();

  ReceiptTextRecognizer? _textRecognizer;
  bool _recognizerResolved = false;

  ReceiptTextRecognizer? get _recognizer {
    if (!_recognizerResolved) {
      _recognizerResolved = true;
      _textRecognizer = GmsIntegrations.instance.createReceiptTextRecognizer();
    }
    return _textRecognizer;
  }

  /// Whether this build can scan receipts.
  bool get isAvailable => _recognizer != null;

  /// Takes the picture of a receipt: with [GmsIntegrations.receiptCamera]
  /// (edges found, cropped), or the camera app where that can't open.
  /// `null` when the user closed it without a picture.
  Future<File?> takeReceiptPhoto({ImagePicker? imagePicker}) async {
    final camera = GmsIntegrations.instance.receiptCamera;
    if (camera != null) {
      try {
        final path = await camera.takePhoto();
        return path == null ? null : File(path);
      } on ReceiptCameraUnavailable catch (e) {
        LoggerService.warning(
          'Receipt camera not available, using the camera app: $e',
          name: 'receipt_scanner',
        );
      }
    }
    final picked = await (imagePicker ?? ImagePicker()).pickImage(
      source: ImageSource.camera,
    );
    return picked == null ? null : File(picked.path);
  }

  /// Scans a receipt image and extracts amount and description
  /// Returns a map with 'amount' (double?) and 'description' (String?)
  Future<Map<String, dynamic>> scanReceipt(File imageFile) async {
    try {
      final recognizer = _recognizer;
      if (recognizer == null) {
        LoggerService.warning(
          'OCR: not available in this build',
          name: 'receipt_scanner',
        );
        return {'amount': null, 'description': null};
      }
      final text = await recognizer.recognizeText(imageFile.path);

      if (text.isEmpty) {
        LoggerService.info(
          'OCR: no text found in image',
          name: 'receipt_scanner',
        );
        return {'amount': null, 'description': null};
      }

      LoggerService.info(
        'OCR: text recognized (${text.length} chars)',
        name: 'receipt_scanner',
      );
      final result = _parseReceiptText(text);
      return result;
    } catch (e, st) {
      LoggerService.error(
        'OCR: failed to scan receipt',
        name: 'receipt_scanner',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  /// Parse receipt text to extract amount and description
  Map<String, dynamic> _parseReceiptText(String text) {
    double? amount;
    String? description;

    // Split text into lines for processing
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    // Try to find amount - look for patterns like:
    // - "TOTALE 12.50" or "TOTAL 12,50"
    // - "€ 12.50" or "EUR 12,50"
    // - Numbers with currency symbols or keywords
    final amountPatterns = [
      RegExp(
        r'(?:totale|total|subtotal|tot\.?|somma)\s*[:=]?\s*€?\s*([0-9]+[.,][0-9]{2})',
        caseSensitive: false,
      ),
      RegExp(r'€\s*([0-9]+[.,][0-9]{2})'),
      RegExp(r'([0-9]+[.,][0-9]{2})\s*€'),
      RegExp(r'([0-9]+[.,][0-9]{2})\s*eur', caseSensitive: false),
      RegExp(r'\b([0-9]+[.,][0-9]{2})\b'),
    ];

    // Search for amount in lines
    for (final line in lines) {
      for (final pattern in amountPatterns) {
        final match = pattern.firstMatch(line);
        if (match != null && match.groupCount > 0) {
          final amountStr = match.group(1)!.replaceAll(',', '.');
          final parsedAmount = double.tryParse(amountStr);
          if (parsedAmount != null && parsedAmount > 0) {
            amount = parsedAmount;
            break;
          }
        }
      }
      if (amount != null) break;
    }

    // Try to extract description from the first few lines
    // Usually merchant name or item description is at the top
    if (lines.isNotEmpty) {
      // Take first non-empty line that doesn't look like a date or address
      for (final line in lines.take(5)) {
        // Skip lines that are mostly numbers or dates
        if (line.length > 3 &&
            !RegExp(r'^\d{1,2}[/-]\d{1,2}[/-]\d{2,4}').hasMatch(line) &&
            !RegExp(r'^\d+$').hasMatch(line)) {
          description = line;
          break;
        }
      }
    }

    return {'amount': amount, 'description': description};
  }

  /// Dispose of resources
  void dispose() {
    _textRecognizer?.close();
    _textRecognizer = null;
    _recognizerResolved = false;
  }
}
