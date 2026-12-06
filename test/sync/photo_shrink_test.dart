import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:io_caravella_egm/sync/photo_shrink.dart';

/// #813: a photo goes to another phone as a JPEG at most 1600 px.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('photo_shrink'));
  tearDown(() => dir.deleteSync(recursive: true));

  File photo(String name, int width, int height, {bool png = false}) {
    final image = img.Image(width: width, height: height);
    return File('${dir.path}/$name')
      ..writeAsBytesSync(png ? img.encodePng(image) : img.encodeJpg(image));
  }

  test('a big photo goes at 1600 px on its longer side', () async {
    final bytes = (await shrinkPhoto(
      photo('wide.png', 2400, 1200, png: true),
    ))!;
    final sent = img.decodeJpg(bytes)!;
    expect(sent.width, FileTransfer.maxPhotoSide);
    expect(sent.height, 800);

    final tall = img.decodeJpg(
      (await shrinkPhoto(photo('tall.jpg', 900, 3200)))!,
    )!;
    expect(tall.height, FileTransfer.maxPhotoSide);
  });

  test('a small JPEG goes as it is; a small PNG as a JPEG', () async {
    final small = photo('small.jpg', 800, 600);
    expect(await shrinkPhoto(small), small.readAsBytesSync());

    final png = (await shrinkPhoto(photo('small.png', 800, 600, png: true)))!;
    expect(img.decodeJpg(png)!.width, 800);
  });

  test('not a photo: sent as it is', () async {
    final text = File('${dir.path}/fake.jpg')..writeAsStringSync('hello');
    expect(await shrinkPhoto(text), isNull);
  });
}
