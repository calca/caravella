import 'dart:typed_data';

/// A box of an ISO media file (MP4, MOV, HEIC): it starts [at], its content
/// goes from [start] to [end].
typedef IsoBox = ({String type, int at, int start, int end});

/// The boxes of [b] between [from] and [to], up to the first that doesn't
/// fit.
Iterable<IsoBox> isoBoxes(Uint8List b, int from, int to) sync* {
  var i = from;
  while (i + 8 <= to) {
    final box = isoBoxAt(
      Uint8List.sublistView(b, i, i + 16 <= to ? i + 16 : to),
      i,
      to,
    );
    if (box == null) return;
    yield box;
    i = box.end;
  }
}

/// The box whose first bytes, up to 16, are [header], found [at] in a file
/// or a box that ends at [to]; null when it doesn't fit there.
IsoBox? isoBoxAt(Uint8List header, int at, int to) {
  if (header.length < 8) return null;
  final data = ByteData.sublistView(header);
  var size = data.getUint32(0);
  var length = 8;
  if (size == 1) {
    if (header.length < 16) return null;
    size = data.getUint64(8);
    length = 16;
  } else if (size == 0) {
    size = to - at;
  }
  if (size < length || size > to - at) return null;
  return (
    type: String.fromCharCodes(header, 4, 8),
    at: at,
    start: at + length,
    end: at + size,
  );
}
