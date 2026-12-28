import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../logging/logger_service.dart';
import 'iso_boxes.dart';

/// Takes the hidden data out of a video, as [PhotoMetadata] does for a
/// photo: where and when it was taken, the phone's model, the track some
/// cameras write with the position at every moment.
///
/// MP4, MOV and 3GP. The video is never compressed again: the hidden data is
/// blanked where it is, because the pictures and the sound are found by
/// their position and nothing may move. Its orientation is kept.
class VideoMetadata {
  VideoMetadata._();

  /// What a file is made of besides hidden data.
  static const _known = {
    'ftyp', 'styp', 'moov', 'mdat', 'wide', 'moof', 'mfra', 'sidx', //
    'ssix', 'prft', 'pdin',
  };

  /// The tracks a player shows or plays; any other is data on the side.
  static const _shown = {
    'vide', 'soun', 'auxv', 'pict', 'text', 'sbtl', 'subt', 'clcp', //
    'tmcd', 'hint',
  };

  /// The index of a video hours long is a few MB.
  static const _maxIndex = 64 * 1024 * 1024;

  /// Whether the video at [path] has hidden data [clean] would take out.
  static Future<bool> isPresent(String path) => Isolate.run(() {
    final file = File(path).openSync();
    try {
      return _find(file).isNotEmpty;
    } finally {
      file.closeSync();
    }
  });

  /// Copies the video [source] to [targetPath] without its hidden data. If
  /// that can't be taken out the video is copied as it is, never lost.
  static Future<File> copy(File source, String targetPath) async {
    final copy = await source.copy(targetPath);
    try {
      await clean(targetPath);
    } catch (e) {
      LoggerService.warning(
        'Video copied with its metadata: $e',
        name: 'attachment',
      );
    }
    return copy;
  }

  /// Takes the hidden data out of the video at [path], in place. A file it
  /// can't follow stays as it is.
  static Future<void> clean(String path) => Isolate.run(() {
    final file = File(path).openSync(mode: FileMode.append);
    try {
      // All found before the first is written.
      for (final edit in _find(file)) {
        file.setPositionSync(edit.at);
        final bytes = edit.bytes;
        if (bytes != null) file.writeFromSync(bytes);
        for (var left = edit.zeros; left > 0; left -= _zeros.length) {
          file.writeFromSync(_zeros, 0, math.min(left, _zeros.length));
        }
      }
      file.flushSync();
    } finally {
      file.closeSync();
    }
  });

  static final _zeros = Uint8List(64 * 1024);
  static final _free = Uint8List.fromList('free'.codeUnits);
  static final _last = Uint8List.fromList([0, 0, 0, 0, ..._free]);

  static List<_Edit> _find(RandomAccessFile file) {
    final length = file.lengthSync();
    final edits = <_Edit>[];
    final boxes = <IsoBox>[];
    var i = 0;
    while (i < length) {
      file.setPositionSync(i);
      final box = isoBoxAt(file.readSync(16), i, length);
      if (box == null) break;
      // Not one of these files, or an old one that starts otherwise.
      if (boxes.isEmpty && !_known.contains(box.type)) return const [];
      boxes.add(box);
      i = box.end;
    }
    final index = boxes.where((x) => x.type == 'moov').firstOrNull;
    if (index == null || index.end - index.start > _maxIndex) return const [];
    // What some phones add after the last box.
    if (length - i >= 8) {
      // A last box of free space that goes to the end.
      edits.add((at: i, bytes: _last, zeros: length - i - 8));
    } else if (i < length) {
      _zero(file, i, length, edits);
    }

    for (final box in boxes) {
      if (!_known.contains(box.type)) {
        _blank(file, box, 0, edits);
      }
    }
    file.setPositionSync(index.start);
    final moov = file.readSync(index.end - index.start);
    try {
      _index(file, moov, index.start, boxes, edits);
    } on RangeError {
      // Cut short or malformed: what was found so far still goes.
    }
    return edits;
  }

  /// The hidden data in the index [b], which is at [base] in the file.
  static void _index(
    RandomAccessFile file,
    Uint8List b,
    int base,
    List<IsoBox> boxes,
    List<_Edit> edits,
  ) {
    for (final box in isoBoxes(b, 0, b.length)) {
      switch (box.type) {
        case 'mvhd':
          _times(b, box, base, edits);
        case 'udta' || 'meta' || 'uuid' || 'free' || 'skip':
          _blank(file, box, base, edits);
        case 'trak':
          _track(file, b, box, base, boxes, edits);
      }
    }
  }

  static void _track(
    RandomAccessFile file,
    Uint8List b,
    IsoBox track,
    int base,
    List<IsoBox> boxes,
    List<_Edit> edits,
  ) {
    final parts = isoBoxes(b, track.start, track.end).toList();
    final media = [
      for (final box in parts)
        if (box.type == 'mdia') ...isoBoxes(b, box.start, box.end),
    ];
    final handler = media.where((x) => x.type == 'hdlr').firstOrNull;
    if (handler != null &&
        !_shown.contains(
          String.fromCharCodes(b, handler.start + 8, handler.start + 12),
        )) {
      for (final (from, to) in _samples(b, media)) {
        // Only what is in the file's data, never its structure.
        if (boxes.any(
          (x) => x.type == 'mdat' && from >= x.start && to <= x.end,
        )) {
          _zero(file, from, to, edits);
        }
      }
      _blank(file, track, base, edits);
      return;
    }
    for (final box in parts) {
      switch (box.type) {
        case 'tkhd':
          _times(b, box, base, edits);
        case 'udta' || 'meta':
          _blank(file, box, base, edits);
      }
    }
    for (final box in media) {
      switch (box.type) {
        case 'mdhd':
          _times(b, box, base, edits);
        case 'udta' || 'meta':
          _blank(file, box, base, edits);
      }
    }
  }

  /// Where in the file the data of a track is, from its [media] boxes.
  static List<(int, int)> _samples(Uint8List b, List<IsoBox> media) {
    final table = {
      for (final minf in media)
        if (minf.type == 'minf')
          for (final stbl in isoBoxes(b, minf.start, minf.end))
            if (stbl.type == 'stbl')
              for (final box in isoBoxes(b, stbl.start, stbl.end))
                box.type: box.start,
    };
    final data = ByteData.sublistView(b);
    final sizes = table['stsz'];
    final perChunk = table['stsc'];
    final wide = table['co64'];
    final offsets = wide ?? table['stco'];
    if (sizes == null || perChunk == null || offsets == null) return const [];

    final same = data.getUint32(sizes + 4);
    final count = data.getUint32(sizes + 8);
    final runs = data.getUint32(perChunk + 4);
    final chunks = data.getUint32(offsets + 4);
    final out = <(int, int)>[];
    var sample = 0;
    var run = 0;
    for (var chunk = 0; chunk < chunks && runs > 0; chunk++) {
      // A run says from which chunk (counted from 1) it holds.
      while (run + 1 < runs &&
          data.getUint32(perChunk + 8 + (run + 1) * 12) <= chunk + 1) {
        run++;
      }
      final from = wide != null
          ? data.getUint64(offsets + 8 + chunk * 8)
          : data.getUint32(offsets + 8 + chunk * 4);
      var to = from;
      final samples = data.getUint32(perChunk + 8 + run * 12 + 4);
      for (var n = 0; n < samples && sample < count; n++, sample++) {
        to += same != 0 ? same : data.getUint32(sizes + 12 + sample * 4);
      }
      out.add((from, to));
    }
    return out;
  }

  /// When it was made and changed, in the headers of the file and tracks.
  static void _times(Uint8List b, IsoBox box, int base, List<_Edit> edits) {
    final from = box.start + 4;
    final to = from + (b[box.start] == 1 ? 16 : 8);
    if (to > box.end) return;
    if (Uint8List.sublistView(b, from, to).any((x) => x != 0)) {
      edits.add((at: base + from, bytes: null, zeros: to - from));
    }
  }

  /// [box] made into free space, which readers skip.
  static void _blank(
    RandomAccessFile file,
    IsoBox box,
    int base,
    List<_Edit> edits,
  ) {
    if (box.type != 'free') {
      edits.add((at: base + box.at + 4, bytes: _free, zeros: 0));
    }
    _zero(file, base + box.start, base + box.end, edits);
  }

  /// Zeros from [from] to [to], unless they are there already.
  static void _zero(
    RandomAccessFile file,
    int from,
    int to,
    List<_Edit> edits,
  ) {
    file.setPositionSync(from);
    for (var left = to - from; left > 0;) {
      final part = file.readSync(math.min(left, _zeros.length));
      if (part.isEmpty) return;
      if (part.any((x) => x != 0)) {
        edits.add((at: from, bytes: null, zeros: to - from));
        return;
      }
      left -= part.length;
    }
  }
}

/// [bytes], then [zeros] zeros, written [at] in the file.
typedef _Edit = ({int at, Uint8List? bytes, int zeros});
