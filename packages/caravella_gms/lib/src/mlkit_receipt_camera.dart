import 'package:caravella_core/caravella_core.dart';
import 'package:flutter/services.dart';

/// [ReceiptCamera] backed by Google's document scanner: a screen of Play
/// Services that finds the receipt's edges, takes the picture and crops it.
///
/// Native side in `android/.../ReceiptCamera.kt`. It reports itself
/// unavailable until Play Services has downloaded the scanner (asked for in
/// the background the first time), and on phones that can't run it.
class MlKitReceiptCamera implements ReceiptCamera {
  const MlKitReceiptCamera();

  static const channel = MethodChannel('io.caravella.gms/receipt_camera');

  @override
  Future<String?> takePhoto() async {
    try {
      return await channel.invokeMethod<String>('takePhoto');
    } on PlatformException catch (e) {
      throw ReceiptCameraUnavailable(e.message);
    } on MissingPluginException catch (e) {
      throw ReceiptCameraUnavailable(e.message);
    }
  }
}
