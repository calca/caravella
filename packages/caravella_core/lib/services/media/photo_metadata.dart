import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;

import '../../sync/file_transfer.dart';
import '../logging/logger_service.dart';

/// Takes the hidden data out of a photo (#921): where and when it was
/// taken, the phone's model, captions, embedded previews.
///
/// The picture itself is untouched: nothing is decoded or compressed
/// again. Only its orientation stays, or some photos would show rotated,
/// and its color profile.
class PhotoMetadata {
  PhotoMetadata._();

  /// [bytes] without metadata: JPEG, PNG, WebP and HEIC, told by their
  /// content. Anything else, or a file it can't follow, comes back as it
  /// is: a receipt is never lost for this.
  static Uint8List strip(Uint8List bytes) {
    try {
      if (_isJpeg(bytes)) return _stripJpeg(bytes);
      if (_isPng(bytes)) return _stripPng(bytes);
      if (_isWebp(bytes)) return _stripWebp(bytes);
      if (_isHeif(bytes)) return _stripHeif(bytes);
    } on RangeError {
      // Cut short or malformed.
    } on FormatException {
      // Not laid out as expected.
    }
    return bytes;
  }

  /// Copies [source] to [targetPath], a photo without its metadata; any
  /// other file (by its name) as it is.
  static Future<File> copy(File source, String targetPath) async {
    final sourcePath = source.path;
    if (FileTransfer.isPhoto(sourcePath) || FileTransfer.isPhoto(targetPath)) {
      try {
        await Isolate.run(() async {
          final clean = strip(await File(sourcePath).readAsBytes());
          await File(targetPath).writeAsBytes(clean, flush: true);
        });
        return File(targetPath);
      } catch (e) {
        LoggerService.warning(
          'Photo copied with its metadata: $e',
          name: 'attachment',
        );
      }
    }
    return source.copy(targetPath);
  }

  // JPEG ---------------------------------------------------------------

  static bool _isJpeg(Uint8List b) =>
      b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;

  static Uint8List _stripJpeg(Uint8List b) {
    final segments = BytesBuilder(copy: false);
    var orientation = 1;
    var i = 2;
    while (true) {
      if (b[i] != 0xFF) throw const FormatException('No JPEG marker');
      while (b[i + 1] == 0xFF) {
        i++; // Fill bytes.
      }
      final marker = b[i + 1];
      if (marker == 0xD9) {
        // The end. What follows is not this picture: a motion photo's
        // video, a second image, each with its own metadata.
        segments.add(const [0xFF, 0xD9]);
        break;
      }
      final end = i + 2 + _u16(b, i + 2);
      final body = Uint8List.sublistView(b, i + 4, end);
      if (marker == 0xE1 && _startsWith(body, 'Exif\u0000\u0000')) {
        orientation = _orientation(Uint8List.sublistView(body, 6));
      }
      if (_keepsJpegSegment(marker, body)) {
        segments.add(Uint8List.sublistView(b, i, end));
      }
      i = end;
      if (marker != 0xDA) continue;
      // The picture's data, up to the next marker (FF00 is a plain FF,
      // FFD0-FFD7 are restarts within it).
      while (i + 1 < b.length &&
          !(b[i] == 0xFF &&
              b[i + 1] != 0x00 &&
              b[i + 1] != 0xFF &&
              !(b[i + 1] >= 0xD0 && b[i + 1] <= 0xD7))) {
        i++;
      }
      if (i + 1 >= b.length) {
        // No end marker: still a picture to most readers.
        segments.add(Uint8List.sublistView(b, end));
        break;
      }
      segments.add(Uint8List.sublistView(b, end, i));
    }
    final out = BytesBuilder(copy: false)..add(const [0xFF, 0xD8]);
    if (orientation != 1) {
      final exif = [...ascii.encode('Exif\u0000\u0000'), ..._tiff(orientation)];
      out
        ..add([0xFF, 0xE1, ..._be16(exif.length + 2)])
        ..add(exif);
    }
    out.add(segments.takeBytes());
    return out.takeBytes();
  }

  static bool _keepsJpegSegment(int marker, Uint8List body) {
    if (marker == 0xFE) return false; // Comment.
    if (marker < 0xE0 || marker > 0xEF) return true; // The picture's own.
    return marker == 0xE0 && _startsWith(body, 'JFIF\u0000') ||
        marker == 0xE2 && _startsWith(body, 'ICC_PROFILE\u0000') ||
        marker == 0xEE && _startsWith(body, 'Adobe'); // How colors are stored.
  }

  // PNG ----------------------------------------------------------------

  static bool _isPng(Uint8List b) =>
      b.length > 8 && b[0] == 0x89 && _startsWith(b, 'PNG', 1);

  static Uint8List _stripPng(Uint8List b) {
    final out = BytesBuilder(copy: false)..add(Uint8List.sublistView(b, 0, 8));
    var i = 8;
    while (true) {
      final type = _ascii(b, i + 4, 4);
      final end = i + 12 + _u32(b, i);
      final chunk = Uint8List.sublistView(b, i, end);
      if (type == 'eXIf') {
        final orientation = _orientation(
          Uint8List.sublistView(chunk, 8, chunk.length - 4),
        );
        if (orientation != 1) {
          final data = [...ascii.encode('eXIf'), ..._tiff(orientation)];
          out
            ..add(_be32(data.length - 4))
            ..add(data)
            ..add(_be32(getCrc32(data)));
        }
      } else if (!const {'tEXt', 'zTXt', 'iTXt', 'tIME'}.contains(type)) {
        out.add(chunk);
      }
      if (type == 'IEND') return out.takeBytes();
      i = end;
    }
  }

  // WebP ---------------------------------------------------------------

  static bool _isWebp(Uint8List b) =>
      b.length > 12 && _startsWith(b, 'RIFF') && _startsWith(b, 'WEBP', 8);

  static Uint8List _stripWebp(Uint8List b) {
    final data = ByteData.sublistView(b);
    final chunks = <int>[];
    int? flagsAt;
    var hasExif = false;
    var i = 12;
    while (i + 8 <= b.length) {
      final type = _ascii(b, i, 4);
      final size = data.getUint32(i + 4, Endian.little);
      final end = i + 8 + size + (size & 1);
      if (type == 'EXIF') {
        var tiff = Uint8List.sublistView(b, i + 8, i + 8 + size);
        if (_startsWith(tiff, 'Exif\u0000\u0000')) {
          tiff = Uint8List.sublistView(tiff, 6);
        }
        final orientation = _orientation(tiff);
        if (orientation != 1) {
          final kept = _tiff(orientation);
          chunks
            ..addAll(ascii.encode('EXIF'))
            ..addAll(_le32(kept.length))
            ..addAll(kept);
          hasExif = true;
        }
      } else if (type != 'XMP ') {
        if (type == 'VP8X') flagsAt = 12 + chunks.length + 8;
        // The last chunk's padding may be missing.
        chunks.addAll(Uint8List.sublistView(b, i, end.clamp(0, b.length)));
      }
      i = end;
    }
    final out = Uint8List.fromList([
      ...ascii.encode('RIFF'),
      ..._le32(chunks.length + 4),
      ...ascii.encode('WEBP'),
      ...chunks,
    ]);
    // The header says which of the two are there.
    if (flagsAt != null) {
      out[flagsAt] = (out[flagsAt] & ~0x0C) | (hasExif ? 0x08 : 0);
    }
    return out;
  }

  // HEIC ---------------------------------------------------------------

  static bool _isHeif(Uint8List b) =>
      b.length > 12 &&
      _startsWith(b, 'ftyp', 4) &&
      const {
        'heic', 'heix', 'heim', 'heis', 'hevc', 'mif1', 'msf1', 'avif', //
      }.contains(_ascii(b, 8, 4));

  /// Blanks the metadata where it is: the file's other parts are found by
  /// their position, so nothing may move. The orientation is not in there
  /// (it is one of the picture's properties).
  static Uint8List _stripHeif(Uint8List source) {
    final b = Uint8List.fromList(source);
    final meta = _boxes(b, 0, b.length).where((x) => x.type == 'meta');
    if (meta.isEmpty) return source;
    final inner = _boxes(b, meta.first.start + 4, meta.first.end).toList();
    final iinf = inner.where((x) => x.type == 'iinf').firstOrNull;
    final iloc = inner.where((x) => x.type == 'iloc').firstOrNull;
    final idat = inner.where((x) => x.type == 'idat').firstOrNull;
    if (iinf == null || iloc == null) return source;

    final hidden = <int, String>{};
    final entries = iinf.start + (b[iinf.start] == 0 ? 6 : 8);
    for (final infe in _boxes(b, entries, iinf.end)) {
      final version = b[infe.start];
      if (version < 2) continue;
      final wide = version > 2;
      final id = wide ? _u32(b, infe.start + 4) : _u16(b, infe.start + 4);
      final type = _ascii(b, infe.start + (wide ? 10 : 8), 4);
      // 'mime' is XMP.
      if (type == 'Exif' || type == 'mime') hidden[id] = type;
    }
    if (hidden.isEmpty) return source;

    var i = iloc.start;
    final version = b[i];
    int read(int size) {
      var value = 0;
      for (var n = 0; n < size; n++) {
        value = value << 8 | b[i++];
      }
      return value;
    }

    i += 4;
    final sizes = read(2);
    final offsetSize = sizes >> 12;
    final lengthSize = sizes >> 8 & 0xF;
    final baseSize = sizes >> 4 & 0xF;
    final indexSize = version == 0 ? 0 : sizes & 0xF;
    final count = read(version < 2 ? 2 : 4);
    for (var n = 0; n < count; n++) {
      final type = hidden[read(version < 2 ? 2 : 4)];
      final method = version == 0 ? 0 : read(2) & 0xF;
      read(2); // Which file: always this one.
      final base = read(baseSize);
      final extents = read(2);
      for (var e = 0; e < extents; e++) {
        read(indexSize);
        final offset = read(offsetSize);
        final length = read(lengthSize);
        if (type == null || method > 1) continue;
        if (method == 1 && idat == null) continue;
        final start = base + offset + (method == 1 ? idat!.start : 0);
        final end = length == 0 ? b.length : start + length;
        // Spaces for XMP, which is text.
        b.fillRange(start, end, type == 'mime' ? 0x20 : 0);
        // An empty but valid EXIF, for whoever reads it.
        final empty = [0, 0, 0, 0, ..._tiff(null)];
        if (type == 'Exif' && e == 0 && end - start >= empty.length) {
          b.setAll(start, empty);
        }
      }
    }
    return b;
  }

  /// The boxes between [from] and [to]: each one's type and where its
  /// content starts and ends.
  static Iterable<({String type, int start, int end})> _boxes(
    Uint8List b,
    int from,
    int to,
  ) sync* {
    var i = from;
    while (i + 8 <= to) {
      var size = _u32(b, i);
      var header = 8;
      if (size == 1) {
        size = ByteData.sublistView(b).getUint64(i + 8);
        header = 16;
      } else if (size == 0) {
        size = to - i;
      }
      if (size < header || i + size > to) return;
      yield (type: _ascii(b, i + 4, 4), start: i + header, end: i + size);
      i += size;
    }
  }

  // EXIF ---------------------------------------------------------------

  /// The orientation (1-8) in the EXIF data [t]; 1, upright, when it
  /// isn't there or can't be read.
  static int _orientation(Uint8List t) {
    try {
      final endian = switch (_ascii(t, 0, 2)) {
        'II' => Endian.little,
        'MM' => Endian.big,
        _ => throw const FormatException('Not EXIF'),
      };
      final data = ByteData.sublistView(t);
      final ifd = data.getUint32(4, endian);
      final count = data.getUint16(ifd, endian);
      for (var n = 0; n < count; n++) {
        final entry = ifd + 2 + n * 12;
        if (data.getUint16(entry, endian) != 0x0112) continue;
        final value = data.getUint16(entry + 8, endian);
        return value >= 1 && value <= 8 ? value : 1;
      }
    } on RangeError {
      // Cut short.
    } on FormatException {
      // Not EXIF.
    }
    return 1;
  }

  /// EXIF data holding [orientation] alone, or nothing.
  static List<int> _tiff(int? orientation) => [
    0x4D, 0x4D, 0x00, 0x2A, 0, 0, 0, 8, //
    0, orientation == null ? 0 : 1,
    if (orientation != null) ...[
      0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0, //
    ],
    0, 0, 0, 0,
  ];

  // Bytes --------------------------------------------------------------

  static bool _startsWith(Uint8List b, String text, [int at = 0]) {
    if (b.length < at + text.length) return false;
    for (var n = 0; n < text.length; n++) {
      if (b[at + n] != text.codeUnitAt(n)) return false;
    }
    return true;
  }

  static String _ascii(Uint8List b, int at, int length) =>
      String.fromCharCodes(Uint8List.sublistView(b, at, at + length));

  static int _u16(Uint8List b, int at) => b[at] << 8 | b[at + 1];
  static int _u32(Uint8List b, int at) => _u16(b, at) << 16 | _u16(b, at + 2);

  static List<int> _be16(int v) => [v >> 8 & 0xFF, v & 0xFF];
  static List<int> _be32(int v) => [..._be16(v >> 16), ..._be16(v)];
  static List<int> _le32(int v) => _be32(v).reversed.toList();
}
