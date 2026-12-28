import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> u32(int v) => [
  v >> 24 & 0xFF,
  v >> 16 & 0xFF,
  v >> 8 & 0xFF,
  v & 0xFF,
];

List<int> box(String type, List<int> body) => [
  ...u32(body.length + 8),
  ...ascii.encode(type),
  ...body,
];

/// A track of kind [handler] whose samples of [sizes] are at [offsets], one
/// chunk each.
List<int> track(String handler, List<int> offsets, List<int> sizes) => box(
  'trak',
  box('mdia', [
    ...box('hdlr', [...u32(0), ...u32(0), ...ascii.encode(handler)]),
    ...box(
      'minf',
      box('stbl', [
        ...box('stsz', [
          ...u32(0), ...u32(0), ...u32(sizes.length), //
          for (final size in sizes) ...u32(size),
        ]),
        ...box('stsc', [
          ...u32(0), ...u32(1), ...u32(1), ...u32(1), ...u32(1), //
        ]),
        ...box('stco', [
          ...u32(0), ...u32(offsets.length), //
          for (final offset in offsets) ...u32(offset),
        ]),
      ]),
    ),
  ]),
);

bool holds(List<int> bytes, String text) => latin1.decode(bytes).contains(text);

/// The content of the video's `mdat`: its pictures and sound.
List<int> media(Uint8List b) {
  final data = ByteData.sublistView(b);
  for (var i = 0; i < b.length; i += data.getUint32(i)) {
    if (ascii.decode(b.sublist(i + 4, i + 8)) == 'mdat') {
      return b.sublist(i, i + data.getUint32(i));
    }
  }
  return const [];
}

/// The videos' creation time (2026-08-01 10:00) as MP4 writes it.
final taken = latin1.decode(
  u32(DateTime.utc(2026, 8, 1, 10).difference(DateTime.utc(1904)).inSeconds),
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('video_metadata'));
  tearDown(() => dir.deleteSync(recursive: true));

  File save(String name, List<int> bytes) =>
      File('${dir.path}/$name')..writeAsBytesSync(bytes);

  // Where each keeps the place: 3GPP's box, QuickTime's text.
  for (final (name, place) in [
    ('video_gps.mp4', 'loci'),
    ('video_gps.mov', '+60.3975'),
  ]) {
    test(
      '$name: no place, date or model; pictures and sound as before',
      () async {
        final source = File('test/fixtures/$name');
        final before = source.readAsBytesSync();
        expect(holds(before, place), isTrue);
        expect(holds(before, taken), isTrue);
        expect(await VideoMetadata.isPresent(source.path), isTrue);

        final copy = await PhotoMetadata.copy(source, '${dir.path}/$name');
        final after = copy.readAsBytesSync();
        expect(holds(after, place), isFalse);
        expect(holds(after, 'SecretModel'), isFalse);
        expect(holds(after, taken), isFalse);
        // Nothing moved.
        expect(after.length, before.length);
        expect(media(after), media(before));
        expect(source.readAsBytesSync(), before);

        expect(await VideoMetadata.isPresent(copy.path), isFalse);
        await VideoMetadata.clean(copy.path);
        expect(copy.readAsBytesSync(), after);
      },
    );
  }

  test('a track of positions goes with its data, the video stays', () async {
    final ftyp = box('ftyp', ascii.encode('mp42'));
    // Video and positions, one after the other.
    final mdat = box('mdat', ascii.encode('FRAME-1GPS-1FRAME-2GPS-2'));
    final at = ftyp.length + 8;
    final video = track('vide', [at, at + 12], [7, 7]);
    final file = save('gopro.mp4', [
      ...ftyp,
      ...mdat,
      ...box('uuid', ascii.encode('XMP-position')),
      ...box('moov', [
        ...video,
        ...track('meta', [at + 7, at + 19], [5, 5]),
      ]),
      ...ascii.encode('PHONE-TRAILER'),
    ]);
    final length = file.lengthSync();
    await VideoMetadata.clean(file.path);

    final after = file.readAsBytesSync();
    expect(after.length, length);
    expect(
      media(after).skip(8),
      ascii.encode('FRAME-1\x00\x00\x00\x00\x00FRAME-2\x00\x00\x00\x00\x00'),
    );
    expect(holds(after, latin1.decode(video)), isTrue);
    for (final gone in ['GPS', 'XMP', 'TRAILER', 'uuid']) {
      expect(holds(after, gone), isFalse, reason: gone);
    }
    expect(await VideoMetadata.isPresent(file.path), isFalse);
  });

  test('a track that points outside the data writes nothing there', () async {
    final ftyp = box('ftyp', ascii.encode('mp42'));
    final file = save('odd.mp4', [
      ...ftyp,
      ...box('mdat', ascii.encode('FRAME-1')),
      ...box('moov', track('meta', [0], [16])),
    ]);
    await VideoMetadata.clean(file.path);
    final after = file.readAsBytesSync();
    expect(after.sublist(0, ftyp.length), ftyp);
    expect(holds(after, 'FRAME-1'), isTrue);
  });

  test('a file it can\'t follow is copied as it is', () async {
    final mp4 = File('test/fixtures/video_gps.mp4').readAsBytesSync();
    for (final (name, bytes) in [
      ('empty.mp4', <int>[]),
      ('text.mp4', utf8.encode('This is not a video, only its name is.')),
      ('film.webm', [0x1A, 0x45, 0xDF, 0xA3, ...List.filled(40, 7)]),
      // Cut before its index, which is at the end.
      ('cut.mp4', mp4.sublist(0, 2000)),
    ]) {
      final copy = await PhotoMetadata.copy(
        save(name, bytes),
        '${dir.path}/copy_$name',
      );
      expect(copy.readAsBytesSync(), bytes, reason: name);
    }
  });
}
