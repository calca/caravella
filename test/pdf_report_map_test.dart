import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/export/pdf_report_exporter.dart';
import 'package:io_caravella_egm/manager/details/export/pdf_report_map.dart';
import 'package:material_ui/material_ui.dart';

/// #870, canvas PdfMapM1: the map of the expenses' places in the PDF.
void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final food = ExpenseCategory(name: 'Food', id: 'food');

  ExpenseDetails at(String name, double? lat, double? lon, int day) =>
      ExpenseDetails(
        name: name,
        category: food,
        amount: 10,
        paidBy: anna,
        date: DateTime(2026, 8, day),
        location: lat == null
            ? null
            : ExpenseLocation(latitude: lat, longitude: lon, name: name),
      );

  // Bergen, a café with no place, Flåm, Geiranger.
  final group = ExpenseGroup(
    id: 'g',
    title: 'Norway',
    currency: '€',
    participants: [anna],
    categories: [food],
    timestamp: DateTime(2026, 7, 1),
    expenses: [
      at('Bryggen', 60.3975, 5.3245, 1),
      at('Café', null, null, 2),
      at('Flåm', 60.8628, 7.1135, 3),
      at('Geiranger', 62.1008, 7.2059, 4),
    ],
  );
  final report = GroupReport.build(group, const ReportPeriod.all());

  Uint8List tile() {
    final t = img.Image(width: 256, height: 256);
    img.fill(t, color: img.ColorRgb8(170, 211, 223));
    return img.encodePng(t);
  }

  test('the places with a location, numbered in the list\'s order', () {
    final places = PdfReportMap.places(report);
    expect(places.map((p) => p.number), [1, 2, 3]);
    expect(places.first.latitude, 60.3975);
  });

  test('one number per place: the same spot shares it (canvas PdfPinsP1)', () {
    // 40 expenses in three spots of one town, two of them a few metres
    // apart, as on a long trip: three dots, not forty.
    const spots = [(60.3975, 5.3245), (60.3920, 5.3300), (60.39752, 5.32452)];
    final many = ExpenseGroup(
      id: 'm',
      title: 'Bergen',
      currency: '€',
      participants: [anna],
      categories: [food],
      timestamp: DateTime(2026, 7, 1),
      expenses: [
        for (var i = 0; i < 40; i++)
          at('E$i', spots[i % 3].$1, spots[i % 3].$2, 1 + i % 28),
        at('Café', null, null, 2),
      ],
    );
    final r = GroupReport.build(many, const ReportPeriod.all());
    expect(PdfReportMap.located(r), 40);
    final places = PdfReportMap.places(r);
    expect(places.map((p) => p.number), [1, 2]);
    final numbers = PdfReportMap.numbers(r);
    expect(numbers.length, 40);
    expect(numbers.values.toSet(), {1, 2});
    // Each expense carries its place's number, in the list's order.
    for (final (i, e) in r.expenses.indexed) {
      final lat = e.location?.latitude;
      if (lat == null) {
        expect(numbers[i], isNull);
      } else {
        expect(numbers[i], (lat - 60.392).abs() < .001 ? 2 : 1);
      }
    }
  });

  test('the view shows every place, inside the padding', () {
    final places = PdfReportMap.places(report);
    final view = PdfMapView.fit([
      for (final p in places) (p.latitude, p.longitude),
    ]);
    for (final p in places) {
      final (x, y) = view.fraction(p.latitude, p.longitude);
      expect(x * view.outWidth, inInclusiveRange(39, view.outWidth - 39));
      expect(y * view.outHeight, inInclusiveRange(39, view.outHeight - 39));
    }
    // A zoom out would still fit them: it's the closest one.
    expect(view.zoom, lessThan(15));
    expect(view.tiles, isNotEmpty);
  });

  test('one place: street level, in the middle', () {
    final view = PdfMapView.fit([(45.4642, 9.19)]);
    expect(view.zoom, 15);
    final (x, y) = view.fraction(45.4642, 9.19);
    expect(x, closeTo(.5, .001));
    expect(y, closeTo(.5, .001));
  });

  test('fetch: the tiles put together, a pin per place', () async {
    final asked = <Uri>[];
    final client = MockClient((request) async {
      asked.add(request.url);
      expect(request.headers['User-Agent'], contains('Caravella'));
      return http.Response.bytes(tile(), 200);
    });
    final map = await PdfReportMap.fetch(
      PdfReportMap.places(report),
      client: client,
    );
    expect(map, isNotNull);
    expect(asked.first.host, 'tile.openstreetmap.org');
    expect(map!.pins.map((p) => p.number), [1, 2, 3]);
    final picture = img.decodeJpg(map.bytes)!;
    expect(picture.width, map.width);
    expect(picture.height, map.height);
  });

  test('fetch: a tile that fails once is asked again', () async {
    final tries = <String, int>{};
    final client = MockClient((request) async {
      final n = tries.update(request.url.path, (v) => v + 1, ifAbsent: () => 1);
      // Every tile fails the first time, as on a shaky connection.
      if (n == 1) throw const SocketException('reset');
      return http.Response.bytes(tile(), 200);
    });
    final map = await PdfReportMap.fetch(
      PdfReportMap.places(report),
      client: client,
    );
    expect(map, isNotNull);
    expect(tries.values, everyElement(2));
  });

  test('fetch: a tile that stalls is asked again (#918)', () async {
    final tries = <String, int>{};
    final client = MockClient((request) {
      final n = tries.update(request.url.path, (v) => v + 1, ifAbsent: () => 1);
      // The first request of every tile never answers.
      if (n == 1) return Completer<http.Response>().future;
      return Future.value(http.Response.bytes(tile(), 200));
    });
    final map = await PdfReportMap.fetch(
      PdfReportMap.places(report),
      client: client,
      tileTimeout: const Duration(milliseconds: 50),
    );
    expect(map, isNotNull);
    expect(tries.values, everyElement(2));
  });

  final wanted = PdfMapView.fit([
    for (final p in PdfReportMap.places(report)) (p.latitude, p.longitude),
  ]).tiles.length;
  final spare = wanted ~/ 8;

  // The first [missing] tiles asked for never answer.
  MockClient without(int missing) {
    final lost = <String>{};
    return MockClient((request) {
      final path = request.url.path;
      if (lost.contains(path) || lost.length < missing) {
        lost.add(path);
        return Completer<http.Response>().future;
      }
      return Future.value(http.Response.bytes(tile(), 200));
    });
  }

  test(
    'fetch: a few tiles never arrive: the map is made of the others',
    () async {
      expect(spare, greaterThan(0));
      final map = await PdfReportMap.fetch(
        PdfReportMap.places(report),
        client: without(spare),
        tileTimeout: const Duration(milliseconds: 50),
      );
      expect(map, isNotNull);
    },
  );

  test(
    'fetch: a few tiles still pending when the time is up: the same',
    () async {
      final map = await PdfReportMap.fetch(
        PdfReportMap.places(report),
        client: without(spare),
        timeout: const Duration(milliseconds: 500),
        tileTimeout: const Duration(minutes: 1),
      );
      expect(map, isNotNull);
    },
  );

  test('fetch: too many tiles missing: no map (#918)', () async {
    for (final (timeout, tileTimeout) in const [
      (Duration(seconds: 30), Duration(milliseconds: 50)),
      (Duration(milliseconds: 500), Duration(minutes: 1)),
    ]) {
      expect(
        await PdfReportMap.fetch(
          PdfReportMap.places(report),
          client: without(spare + 1),
          timeout: timeout,
          tileTimeout: tileTimeout,
        ),
        isNull,
      );
    }
  });

  test('fetch: no more than 8 requests at the same time', () async {
    var open = 0;
    var most = 0;
    final client = MockClient((_) async {
      open++;
      if (open > most) most = open;
      await Future<void>.delayed(const Duration(milliseconds: 5));
      open--;
      return http.Response.bytes(tile(), 200);
    });
    await PdfReportMap.fetch(PdfReportMap.places(report), client: client);
    expect(most, lessThanOrEqualTo(8));
  });

  test('fetch: no connection, no map', () async {
    final client = MockClient(
      (_) async => throw const SocketException('offline'),
    );
    expect(
      await PdfReportMap.fetch(PdfReportMap.places(report), client: client),
      isNull,
    );
    final notFound = MockClient((_) async => http.Response('', 404));
    expect(
      await PdfReportMap.fetch(PdfReportMap.places(report), client: notFound),
      isNull,
    );
  });

  test('with the map: "Where", and the numbers next to the expenses', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final map = PdfMapImage(
      bytes: Uint8List(0),
      width: 1000,
      height: 440,
      pins: [],
    );
    final c = PdfReportExporter.content(
      report,
      en,
      withAttachments: false,
      map: map,
      letter: false,
    );
    expect(c.whereTitle, 'Where');
    expect(c.expenses.map((e) => e.pin), [1, null, 2, 3]);
    final without = PdfReportExporter.content(
      report,
      en,
      withAttachments: false,
      letter: false,
    );
    expect(without.map, isNull);
    expect(without.expenses.map((e) => e.pin), everyElement(isNull));
  });

  test('the file with the map: still a summary page and the list', () async {
    Uint8List font(String name) =>
        File('assets/fonts/Montserrat-$name.ttf').readAsBytesSync();
    final map = await PdfReportMap.fetch(
      PdfReportMap.places(report),
      client: MockClient((_) async => http.Response.bytes(tile(), 200)),
    );
    final bytes = await PdfReportExporter.render(
      PdfReportExporter.content(
        report,
        lookupAppLocalizations(const Locale('en')),
        withAttachments: false,
        map: map,
        letter: false,
      ),
      font('Regular'),
      font('Bold'),
    );
    final pages = RegExp(r'/Type\s*/Page\b');
    expect(pages.allMatches(String.fromCharCodes(bytes)).length, 2);
  });
}
