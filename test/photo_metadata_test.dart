import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:io_caravella_egm/manager/expense/services/image_compression_service_impl.dart';
import 'package:io_caravella_egm/sync/photo_shrink.dart';

/// A photo with what a camera writes in it: position, model, orientation.
Uint8List photo({int width = 80, int height = 40, int orientation = 6}) {
  final image = img.Image(width: width, height: height);
  for (final pixel in image) {
    pixel.setRgb(pixel.x * 3 % 256, pixel.y * 5 % 256, 90);
  }
  image.exif.imageIfd['Make'] = 'SecretPhone';
  image.exif.imageIfd.orientation = orientation;
  image.exif.gpsIfd[2] = img.IfdValueRational.list([
    img.Rational(45, 1),
    img.Rational(27, 1),
    img.Rational(50, 1),
  ]);
  return img.encodeJpg(image);
}

/// [jpeg] with [segments] put right after its start.
Uint8List withSegments(Uint8List jpeg, Map<int, List<int>> segments) =>
    Uint8List.fromList([
      0xFF,
      0xD8,
      for (final MapEntry(key: marker, value: body) in segments.entries) ...[
        0xFF,
        marker,
        body.length + 2 >> 8,
        body.length + 2 & 0xFF,
        ...body,
      ],
      ...jpeg.skip(2),
    ]);

bool holds(List<int> bytes, String text) => latin1.decode(bytes).contains(text);

void expectClean(List<int> bytes) {
  final image = img.decodeImage(Uint8List.fromList(bytes))!;
  expect(image.exif.gpsIfd.keys, isEmpty);
  expect(image.exif.imageIfd['Make'], isNull);
  expect(holds(bytes, 'SecretPhone'), isFalse);
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('photo_metadata'));
  tearDown(() => dir.deleteSync(recursive: true));

  File save(String name, List<int> bytes) =>
      File('${dir.path}/$name')..writeAsBytesSync(bytes);

  group('JPEG', () {
    test('loses position and model, keeps orientation and picture', () {
      final before = photo();
      expect(img.decodeJpg(before)!.exif.gpsIfd.keys, isNotEmpty);
      final after = PhotoMetadata.strip(before);
      expectClean(after);
      // Read on its own: decoding turns the picture and drops it.
      expect(img.decodeJpgExif(after)!.imageIfd.orientation, 6);
      expect(
        img.decodeJpg(after)!.toUint8List(),
        img.decodeJpg(before)!.toUint8List(),
      );
    });

    test('upright: no EXIF at all', () {
      final after = PhotoMetadata.strip(photo(orientation: 1));
      expectClean(after);
      expect(holds(after, 'Exif'), isFalse);
    });

    test('loses XMP, IPTC and comments, keeps the color profile', () {
      final after = PhotoMetadata.strip(
        withSegments(photo(), {
          0xE1: utf8.encode('http://ns.adobe.com/xap/1.0/\u0000 HIDDEN-XMP'),
          0xED: utf8.encode('Photoshop 3.0\u0000 HIDDEN-IPTC'),
          0xFE: utf8.encode('HIDDEN-COMMENT'),
          0xE2: utf8.encode('ICC_PROFILE\u0000\u0001\u0001 PROFILE'),
        }),
      );
      expect(holds(after, 'HIDDEN'), isFalse);
      expect(holds(after, 'ICC_PROFILE'), isTrue);
      expectClean(after);
    });

    test('loses what follows the picture (motion photo)', () {
      final clean = PhotoMetadata.strip(photo());
      final after = PhotoMetadata.strip(
        Uint8List.fromList([...photo(), ...utf8.encode('ftyp HIDDEN-VIDEO')]),
      );
      expect(after, clean);
    });

    test('cleaned twice is the same', () {
      final once = PhotoMetadata.strip(photo());
      expect(PhotoMetadata.strip(once), once);
    });
  });

  test('PNG loses its texts and EXIF, keeps the picture', () {
    final image = img.Image(width: 20, height: 10)
      ..textData = {'Location': 'HIDDEN-TEXT'};
    img.fill(image, color: img.ColorRgb8(10, 200, 30));
    final before = img.encodePng(image);
    expect(holds(before, 'HIDDEN'), isTrue);
    final after = PhotoMetadata.strip(before);
    expect(holds(after, 'HIDDEN'), isFalse);
    expect(
      img.decodePng(after)!.toUint8List(),
      img.decodePng(before)!.toUint8List(),
    );
  });

  test('WebP loses EXIF and XMP, and its header says so', () {
    List<int> chunk(String type, List<int> data) => [
      ...ascii.encode(type),
      data.length, 0, 0, 0, //
      ...data,
      if (data.length.isOdd) 0,
    ];
    final body = [
      ...ascii.encode('WEBP'),
      ...chunk('VP8X', [0x1C, 0, 0, 0, 9, 0, 0, 9, 0, 0]),
      ...chunk('VP8 ', [1, 2, 3]),
      ...chunk('EXIF', utf8.encode('HIDDEN-EXIF')),
      ...chunk('XMP ', utf8.encode('HIDDEN-XMP')),
    ];
    final after = PhotoMetadata.strip(
      Uint8List.fromList([
        ...ascii.encode('RIFF'),
        body.length, 0, 0, 0, //
        ...body,
      ]),
    );
    expect(holds(after, 'HIDDEN'), isFalse);
    expect(holds(after, 'VP8 '), isTrue);
    expect(after[20], 0x10); // Alpha stays, EXIF and XMP go.
    expect(after[4], after.length - 8);
  });

  test('HEIC: blanked in place, nothing else moves', () {
    final before = File('test/fixtures/photo_gps.heic').readAsBytesSync();
    expect(holds(before, 'SecretPhone'), isTrue);
    final after = PhotoMetadata.strip(before);
    expect(after.length, before.length);
    expect(holds(after, 'SecretPhone'), isFalse);
    final changed = [
      for (var i = 0; i < before.length; i++)
        if (before[i] != after[i]) i,
    ];
    expect(changed.last - changed.first, lessThan(4096));
  });

  test('a broken or unknown file comes back as it is', () {
    final cut = Uint8List.sublistView(photo(), 0, 30);
    expect(PhotoMetadata.strip(cut), cut);
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 receipt'));
    expect(PhotoMetadata.strip(pdf), pdf);
    expect(PhotoMetadata.strip(Uint8List(0)), isEmpty);
  });

  test('copy cleans a photo and leaves the original alone', () async {
    final before = photo();
    final source = save('a.jpg', before);
    final copy = await PhotoMetadata.copy(source, '${dir.path}/b.jpg');
    expectClean(copy.readAsBytesSync());
    expect(source.readAsBytesSync(), before);
  });

  test('compressed photos are clean, small and large', () async {
    for (final width in [400, 3000]) {
      final file = save('$width.jpg', photo(width: width, height: 200));
      final out = await ImageCompressionServiceImpl().compressImage(file);
      expectClean(out.readAsBytesSync());
    }
  });

  test('photos saved before are clean on the way to another phone', () async {
    final transfer = FileTransfer(shrinkPhoto: shrinkPhoto);
    for (final width in [400, 3000]) {
      final file = save('$width.jpg', photo(width: width, height: 200));
      expectClean((await transfer.bytesToSend(file.path))!);
    }
  });

  test('photos saved before are clean in a backup', () async {
    final file = save('old.jpg', photo());
    final zip = '${dir.path}/backup.zip';
    await BackupArchive.write(
      zip,
      [
        ExpenseGroup(
          id: 'g',
          title: 'Trip',
          currency: '€',
          participants: const [],
          categories: const [],
          expenses: const [],
          file: file.path,
        ),
      ],
      [file.path],
    );
    final contents = await BackupArchive.readFile(zip);
    expectClean(contents.files[file.path]!.readBytes()!);
    await contents.close();
    expect(holds(file.readAsBytesSync(), 'SecretPhone'), isTrue);
  });
}
