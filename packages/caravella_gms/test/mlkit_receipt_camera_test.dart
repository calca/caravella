import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_gms/src/mlkit_receipt_camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const camera = MlKitReceiptCamera();

  void answer(Future<Object?> Function() reply) => messenger
      .setMockMethodCallHandler(MlKitReceiptCamera.channel, (_) => reply());

  tearDown(
    () => messenger.setMockMethodCallHandler(MlKitReceiptCamera.channel, null),
  );

  test('gives the path of the scan, null when closed', () async {
    answer(() async => '/scan.jpg');
    expect(await camera.takePhoto(), '/scan.jpg');
    answer(() async => null);
    expect(await camera.takePhoto(), isNull);
  });

  test('says so when the scanner cannot open', () async {
    answer(() async => throw PlatformException(code: 'unavailable'));
    expect(camera.takePhoto(), throwsA(isA<ReceiptCameraUnavailable>()));
  });

  test('says so without the native side', () {
    expect(camera.takePhoto(), throwsA(isA<ReceiptCameraUnavailable>()));
  });
}
