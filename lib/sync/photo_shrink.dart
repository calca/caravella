import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:image/image.dart' as img;

/// A photo as it goes to another phone (#813, see [PhotoShrinker]): a
/// JPEG at most [FileTransfer.maxPhotoSide] pixels on its longer side. A
/// JPEG already that small goes as it is; null when it can't be read.
Future<Uint8List?> shrinkPhoto(File photo) async {
  final path = photo.path;
  try {
    return await Isolate.run(() => _shrink(path, FileTransfer.maxPhotoSide));
  } catch (e) {
    LoggerService.warning('Photo not made smaller: $e', name: 'sync.files');
    return null;
  }
}

Future<Uint8List?> _shrink(String path, int side) async {
  final bytes = await File(path).readAsBytes();
  final image = img.decodeImage(bytes);
  if (image == null) return null;
  final jpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  if (jpeg && image.width <= side && image.height <= side) return bytes;
  final resized = image.width <= side && image.height <= side
      ? image
      : image.width >= image.height
      ? img.copyResize(image, width: side)
      : img.copyResize(image, height: side);
  return img.encodeJpg(resized, quality: 85);
}
