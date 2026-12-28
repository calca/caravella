import 'dart:async';
import 'dart:math' as math;

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

/// A place on the report's map: its number, shown on the map and next to
/// every expense made there in the list.
typedef PdfMapPlace = ({int number, double latitude, double longitude});

/// The map in the report (#870, canvas PdfMapM1): OpenStreetMap tiles put
/// together into one picture, with where each numbered place falls on it
/// (as a fraction of the picture, 0–1). The pins are drawn by the PDF.
class PdfMapImage {
  final Uint8List bytes;
  final int width;
  final int height;
  final List<({int number, double x, double y})> pins;

  const PdfMapImage({
    required this.bytes,
    required this.width,
    required this.height,
    required this.pins,
  });
}

/// What part of the world the map shows: a [width] × [height] pixel window
/// at [zoom], its top-left corner at ([left], [top]) in world pixels
/// (Web Mercator, 256 px tiles), drawn at [outWidth] × [outHeight].
///
/// Tiles come in whole zoom levels, each twice the last: the window is
/// taken one level closer than what fits and shrunk to the picture (by at
/// most half), so the places fill it instead of sitting in a corner.
class PdfMapView {
  static const int tileSize = 256;

  final int zoom;
  final double left;
  final double top;
  final int width;
  final int height;
  final int outWidth;
  final int outHeight;

  const PdfMapView({
    required this.zoom,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.outWidth,
    required this.outHeight,
  });

  /// The closest view that shows every point, [padding] pixels of the
  /// picture from its edges, no closer than [maxZoom] (one point: a
  /// street-level view).
  factory PdfMapView.fit(
    List<(double, double)> points, {
    int width = 1000,
    int height = 440,
    int maxZoom = 15,
    double padding = 40,
  }) {
    assert(points.isNotEmpty);
    (double, double, double, double) box(int zoom) {
      final pixels = [for (final (lat, lon) in points) world(lat, lon, zoom)];
      return (
        pixels.map((p) => p.$1).reduce(math.min),
        pixels.map((p) => p.$1).reduce(math.max),
        pixels.map((p) => p.$2).reduce(math.min),
        pixels.map((p) => p.$2).reduce(math.max),
      );
    }

    final roomX = width - 2 * padding;
    final roomY = height - 2 * padding;
    var zoom = maxZoom;
    for (; zoom > 0; zoom--) {
      final (minX, maxX, minY, maxY) = box(zoom);
      if (maxX - minX <= roomX && maxY - minY <= roomY) break;
    }
    // One level closer, shrunk to fit: between half and full size.
    var scale = 1.0;
    if (zoom < maxZoom) {
      final (minX, maxX, minY, maxY) = box(zoom + 1);
      final spanX = maxX - minX;
      final spanY = maxY - minY;
      scale = math.min(
        spanX == 0 ? 1.0 : roomX / spanX,
        spanY == 0 ? 1.0 : roomY / spanY,
      );
      if (scale >= .5 && scale < 1) zoom++;
      if (scale < .5 || scale >= 1) scale = 1;
    }
    final (minX, maxX, minY, maxY) = box(zoom);
    final w = (width / scale).round();
    final h = (height / scale).round();
    return PdfMapView(
      zoom: zoom,
      left: (minX + maxX) / 2 - w / 2,
      top: (minY + maxY) / 2 - h / 2,
      width: w,
      height: h,
      outWidth: width,
      outHeight: height,
    );
  }

  /// [latitude], [longitude] in world pixels at [zoom].
  static (double, double) world(double latitude, double longitude, int zoom) {
    final size = tileSize * math.pow(2, zoom).toDouble();
    final lat = latitude.clamp(-85.0511, 85.0511) * math.pi / 180;
    final x = (longitude + 180) / 360 * size;
    final y =
        (1 - math.log(math.tan(lat) + 1 / math.cos(lat)) / math.pi) / 2 * size;
    return (x, y);
  }

  /// Where [latitude], [longitude] falls in the window, 0–1 each way.
  (double, double) fraction(double latitude, double longitude) {
    final (x, y) = world(latitude, longitude, zoom);
    return ((x - left) / width, (y - top) / height);
  }

  /// The tiles the window covers, as (x, y) at [zoom]; x wraps around the
  /// world, rows off the map's top or bottom are left out.
  List<(int, int)> get tiles {
    final count = 1 << zoom;
    final x0 = (left / tileSize).floor();
    final x1 = ((left + width - 1) / tileSize).floor();
    final y0 = math.max<int>(0, (top / tileSize).floor());
    final y1 = math.min(count - 1, ((top + height - 1) / tileSize).floor());
    return [
      for (var y = y0; y <= y1; y++)
        for (var x = x0; x <= x1; x++) (x, y),
    ];
  }
}

/// Downloads and puts together the report's map.
class PdfReportMap {
  const PdfReportMap._();

  /// The tile server the app's maps use.
  static const _tiles = 'https://tile.openstreetmap.org';

  /// OpenStreetMap asks apps to say who they are; the app, never the user.
  static const _userAgent = 'Caravella (io.caravella.egm)';

  /// The credit the tiles' licence asks for, on the map.
  static const credit = '© OpenStreetMap contributors';

  /// How many of the report's expenses have a place.
  static int located(GroupReport report) => report.expenses
      .where(
        (e) => e.location?.latitude != null && e.location?.longitude != null,
      )
      .length;

  /// The places on the map, numbered in the list's order (canvas
  /// PdfPinsP1): one number per place, not per expense, so a dot stays a
  /// dot with 10 expenses or 300. Places closer on the map than a dot
  /// (the same restaurant twice, two shops on one street) are one.
  static List<PdfMapPlace> places(GroupReport report) => _spots(report).$1;

  /// The place number of each expense that has one, by its index in the
  /// report's list.
  static Map<int, int> numbers(GroupReport report) => _spots(report).$2;

  /// A dot's size as a share of the map: 13 pt dots on a map as wide as an
  /// A4 page less its margins (507 pt), a little more so they don't touch.
  static const _dotX = 15 / 507;
  static const _dotY = 15 / (507 * 440 / 1000);

  static (List<PdfMapPlace>, Map<int, int>) _spots(GroupReport report) {
    final located = [
      for (final (i, e) in report.expenses.indexed)
        if ((e.location?.latitude, e.location?.longitude) case (
          final double lat,
          final double lon,
        ))
          (i, lat, lon),
    ];
    if (located.isEmpty) return (const [], const {});
    final view = PdfMapView.fit([
      for (final (_, lat, lon) in located) (lat, lon),
    ]);
    final places = <PdfMapPlace>[];
    final at = <(double, double)>[];
    final numbers = <int, int>{};
    for (final (i, lat, lon) in located) {
      final (x, y) = view.fraction(lat, lon);
      var n = 0;
      for (final (k, (px, py)) in at.indexed) {
        if ((px - x).abs() < _dotX && (py - y).abs() < _dotY) {
          n = k + 1;
          break;
        }
      }
      if (n == 0) {
        at.add((x, y));
        n = at.length;
        places.add((number: n, latitude: lat, longitude: lon));
      }
      numbers[i] = n;
    }
    return (places, numbers);
  }

  /// Tiles asked for at the same time.
  static const _atOnce = 8;

  /// How many of [count] tiles the map can do without: one in eight, left
  /// as plain background. With more missing it isn't worth showing.
  static int _spare(int count) => count ~/ 8;

  /// The map for [places], or null when there's nothing to show or too many
  /// tiles can't be had (no connection): the report then goes without it.
  ///
  /// A tile gets [tileTimeout] and a second try, so one that stalls doesn't
  /// use up the [timeout] of the whole map (#918); when that runs out, the
  /// map is made of the tiles that arrived.
  static Future<PdfMapImage?> fetch(
    List<PdfMapPlace> places, {
    http.Client? client,
    Duration timeout = const Duration(seconds: 30),
    Duration tileTimeout = const Duration(seconds: 6),
  }) async {
    if (places.isEmpty) return null;
    final view = PdfMapView.fit([
      for (final p in places) (p.latitude, p.longitude),
    ]);
    final own = client == null;
    final http.Client c = client ?? http.Client();
    try {
      final tiles = await _download(c, view, timeout, tileTimeout);
      final bytes = await compute(_compose, (view: view, tiles: tiles));
      return PdfMapImage(
        bytes: bytes,
        width: view.outWidth,
        height: view.outHeight,
        pins: [
          for (final p in places)
            () {
              final (x, y) = view.fraction(p.latitude, p.longitude);
              return (number: p.number, x: x, y: y);
            }(),
        ],
      );
    } catch (e) {
      LoggerService.warning('PDF map not made: $e', name: 'manager.export');
      return null;
    } finally {
      if (own) c.close();
    }
  }

  /// The tiles of [view] that arrive within [timeout]; throws when more
  /// than [_spare] are missing, as soon as that's known.
  static Future<List<(int, int, Uint8List)>> _download(
    http.Client client,
    PdfMapView view,
    Duration timeout,
    Duration tileTimeout,
  ) async {
    final count = 1 << view.zoom;
    final wanted = view.tiles;
    final spare = _spare(wanted.length);
    final arrived = <(int, int, Uint8List)>[];
    var next = 0;
    var failed = 0;
    var stopped = false;

    Future<Uint8List> ask(int x, int y) async {
      final r = await client
          .get(
            Uri.parse('$_tiles/${view.zoom}/${x % count}/$y.png'),
            headers: const {'User-Agent': _userAgent},
          )
          .timeout(tileTimeout);
      if (r.statusCode != 200) {
        throw http.ClientException('tile ${r.statusCode}');
      }
      return r.bodyBytes;
    }

    // Takes the next tile until there are none left.
    Future<void> worker() async {
      while (!stopped && next < wanted.length) {
        final (x, y) = wanted[next++];
        try {
          Uint8List data;
          try {
            data = await ask(x, y);
          } catch (e) {
            if (stopped) return;
            LoggerService.debug(
              'PDF map tile $x,$y again after: $e',
              name: 'manager.export',
            );
            await Future<void>.delayed(const Duration(milliseconds: 600));
            if (stopped) return;
            data = await ask(x, y);
          }
          if (!stopped) arrived.add((x, y, data));
        } catch (_) {
          if (stopped) return;
          failed++;
          if (failed > spare) {
            stopped = true;
            rethrow;
          }
        }
      }
    }

    try {
      await Future.wait([
        for (var i = 0; i < _atOnce; i++) worker(),
      ], eagerError: true).timeout(timeout);
    } on TimeoutException {
      if (wanted.length - arrived.length > spare) rethrow;
    } finally {
      stopped = true;
    }
    final missing = wanted.length - arrived.length;
    if (missing > 0) {
      LoggerService.warning(
        'PDF map made without $missing of ${wanted.length} tiles',
        name: 'manager.export',
      );
    }
    return arrived;
  }

  /// The tiles cut and laid into the window, as a JPEG.
  static Uint8List _compose(
    ({PdfMapView view, List<(int, int, Uint8List)> tiles}) args,
  ) {
    final view = args.view;
    var canvas = img.Image(width: view.width, height: view.height);
    img.fill(canvas, color: img.ColorRgb8(0xED, 0xEA, 0xE2));
    const size = PdfMapView.tileSize;
    for (final (x, y, data) in args.tiles) {
      final tile = img.decodeImage(data);
      if (tile == null) continue;
      // Where the tile lands in the window; only its visible part is drawn.
      final dx = (x * size - view.left).round();
      final dy = (y * size - view.top).round();
      final srcX = math.max<int>(0, -dx);
      final srcY = math.max<int>(0, -dy);
      final w = math.min<int>(size - srcX, view.width - math.max<int>(0, dx));
      final h = math.min<int>(size - srcY, view.height - math.max<int>(0, dy));
      if (w <= 0 || h <= 0) continue;
      img.compositeImage(
        canvas,
        tile,
        dstX: math.max<int>(0, dx),
        dstY: math.max<int>(0, dy),
        srcX: srcX,
        srcY: srcY,
        srcW: w,
        srcH: h,
        dstW: w,
        dstH: h,
      );
    }
    if (canvas.width != view.outWidth) {
      canvas = img.copyResize(
        canvas,
        width: view.outWidth,
        height: view.outHeight,
        interpolation: img.Interpolation.average,
      );
    }
    return img.encodeJpg(canvas, quality: 82);
  }

  /// [_compose], for tests.
  @visibleForTesting
  static Uint8List compose(
    PdfMapView view,
    List<(int, int, Uint8List)> tiles,
  ) => _compose((view: view, tiles: tiles));
}
