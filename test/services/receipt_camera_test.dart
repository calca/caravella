import 'package:caravella_core/caravella_core.dart' hide ImageSource;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:io_caravella_egm/services/receipt_scanner_service.dart';

class _Gms extends NoGmsIntegrations {
  const _Gms(this.receiptCamera);

  @override
  final ReceiptCamera? receiptCamera;
}

class _Camera implements ReceiptCamera {
  const _Camera(this.take);

  final Future<String?> Function() take;

  @override
  Future<String?> takePhoto() => take();
}

class _Picker extends ImagePicker {
  int calls = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    calls++;
    return XFile('/camera-app.jpg');
  }
}

void main() {
  tearDown(() => GmsIntegrations.instance = const NoGmsIntegrations());

  Future<(String?, int)> take(ReceiptCamera? camera) async {
    GmsIntegrations.instance = _Gms(camera);
    final picker = _Picker();
    final photo = await ReceiptScannerService().takeReceiptPhoto(
      imagePicker: picker,
    );
    return (photo?.path, picker.calls);
  }

  test('the receipt camera takes the picture when there is one', () async {
    expect(await take(_Camera(() async => '/scan.jpg')), ('/scan.jpg', 0));
  });

  test('closing it does not open the camera app', () async {
    expect(await take(_Camera(() async => null)), (null, 0));
  });

  test('the camera app is used when it cannot open', () async {
    final camera = _Camera(() async => throw const ReceiptCameraUnavailable());
    expect(await take(camera), ('/camera-app.jpg', 1));
  });

  test('the camera app is used in builds without it', () async {
    expect(await take(null), ('/camera-app.jpg', 1));
  });
}
