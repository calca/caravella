import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_drive_sync/google_drive_sync.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// #813, phase 4: the groups' files on Drive, one `caravella_blob_<sha256>`
/// per content hash in the app's hidden folder, against faked Drive v3 REST
/// answers.
void main() {
  final a = 'a' * 64;
  final b = 'b' * 64;
  const json = {'content-type': 'application/json; charset=utf-8'};

  test('the files kept, page after page; other names left out', () async {
    final asked = <String?>[];
    final client = GoogleDriveApiClient(
      MockClient((request) async {
        expect(request.url.queryParameters['q'], contains('caravella_blob_'));
        final page = request.url.queryParameters['pageToken'];
        asked.add(page);
        return http.Response(
          jsonEncode(
            page == null
                ? {
                    'nextPageToken': 'two',
                    'files': [
                      {
                        'name': 'caravella_blob_$a',
                        'createdTime': '2026-11-01T10:00:00.000Z',
                      },
                      {'name': 'caravella_blob_not-a-hash'},
                    ],
                  }
                : {
                    'files': [
                      {
                        'name': 'caravella_blob_$b',
                        'createdTime': '2026-12-01T10:00:00.000Z',
                      },
                    ],
                  },
          ),
          200,
          headers: json,
        );
      }),
    );

    final blobs = await client.listBlobs();

    expect(asked, [null, 'two']);
    expect(blobs.keys, [a, b]);
    expect(blobs[a], DateTime.utc(2026, 11, 1, 10));
  });

  test('a file goes up once, comes down, and can be dropped', () async {
    final kept = <String, List<int>>{};
    final client = GoogleDriveApiClient(
      MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path.endsWith('/drive/v3/files')) {
          final q = request.url.queryParameters['q']!;
          final name = RegExp(r"name = '(.+)'").firstMatch(q)!.group(1)!;
          final id = name.replaceFirst('caravella_blob_', '');
          return http.Response(
            jsonEncode({
              'files': [
                if (kept.containsKey(id)) {'id': id, 'name': name},
              ],
            }),
            200,
            headers: json,
          );
        }
        if (request.method == 'POST' && path.contains('/upload/')) {
          final body = utf8.decode(request.bodyBytes, allowMalformed: true);
          final name = RegExp(
            r'caravella_blob_([0-9a-f]{64})',
          ).firstMatch(body)!.group(1)!;
          kept[name] = [1, 2, 3];
          return http.Response(jsonEncode({'id': name}), 200, headers: json);
        }
        if (request.method == 'GET') {
          final id = path.split('/').last;
          return http.Response.bytes(
            kept[id]!,
            200,
            headers: {'content-type': 'application/octet-stream'},
          );
        }
        if (request.method == 'DELETE') {
          kept.remove(path.split('/').last);
          return http.Response('', 204);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      }),
    );

    await client.uploadBlob(a, [1, 2, 3]);
    await client.uploadBlob(a, [1, 2, 3]); // already there
    expect(kept.keys, [a]);
    expect(await client.downloadBlob(a), [1, 2, 3]);
    expect(await client.downloadBlob(b), isNull);

    await client.deleteBlob(a);
    expect(kept, isEmpty);
  });
}
