import 'dart:io';
import 'package:caravella_core/caravella_core.dart' hide ImageSource;
import 'package:image_picker/image_picker.dart';

import 'receipt_text_parser.dart';

/// Service for scanning receipts using on-device OCR.
///
/// Text recognition comes from [GmsIntegrations.createReceiptTextRecognizer]
/// (ML Kit); builds without it (F-Droid) report [isAvailable] false and the
/// expense form hides the scan buttons. The amount and name are
/// found by [ReceiptTextParser], plain Dart.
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
      return {
        'amount': ReceiptTextParser.amount(text),
        'description': ReceiptTextParser.description(text),
      };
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

  /// Dispose of resources
  void dispose() {
    _textRecognizer?.close();
    _textRecognizer = null;
    _recognizerResolved = false;
  }
}
