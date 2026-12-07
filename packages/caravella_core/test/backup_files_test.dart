import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #715: a backup carries the groups' photos and attachments, and a restore
/// on a phone without them puts them back.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late SqliteExpenseGroupRepository repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('backup_files');
    repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    ExpenseGroupRepositoryFactory.useForTesting(repo);
  });

  tearDown(() async {
    ExpenseGroupRepositoryFactory.reset();
    await repo.close();
    dir.deleteSync(recursive: true);
  });

  File file(String name, String content) => File('${dir.path}/old/$name')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  ExpenseGroup trip({
    String id = 'trip',
    String? cover,
    List<String> files = const [],
  }) {
    final anna = ExpenseParticipant(name: 'Anna', id: '${id}_anna');
    final food = ExpenseCategory(name: 'Food', id: '${id}_food');
    return ExpenseGroup(
      id: id,
      title: 'Trip',
      currency: '€',
      participants: [anna],
      categories: [food],
      expenses: [
        ExpenseDetails(
          id: '${id}_soup',
          name: 'Soup',
          amount: 10,
          paidBy: anna,
          category: food,
          date: DateTime(2026, 12, 1),
          attachments: files,
        ),
      ],
      timestamp: DateTime(2026, 12, 1),
      file: cover,
    );
  }

  Future<String> arrivedAt(String groupId, String title, String name) async =>
      '${dir.path}/new/$groupId/$name';

  test('photos and attachments go in the zip, once; videos and '
      'placeholders don\'t', () async {
    final cover = file('1764000000000_cover.jpg', 'cover');
    final menu = file('menu.pdf', 'menu');
    final video = file('walk.mp4', 'video');
    final groups = [
      trip(
        cover: cover.path,
        files: [menu.path, video.path, 'caravella-file:${'a' * 64}/x.jpg'],
      ),
      trip(id: 'ski', cover: cover.path),
    ];

    final files = await BackupArchive.filesOf(groups);
    expect(files.keys, [cover.path, menu.path]);

    final zip = ZipDecoder().decodeBytes(
      BackupArchive.encode(groups, files: files),
    );
    expect(
      zip.files.map((f) => f.name),
      containsAll(['files/0/cover.jpg', 'files/1/menu.pdf']),
    );
    final read = BackupArchive.read(BackupArchive.encode(groups, files: files));
    expect(read.groups, hasLength(2));
    expect(utf8.decode(read.files[menu.path]!.content as List<int>), 'menu');
  });

  test('a restore saves the files and points the groups at them', () async {
    final cover = file('cover.jpg', 'cover');
    final menu = file('menu.pdf', 'menu');
    final groups = [
      trip(cover: cover.path, files: [menu.path]),
      trip(id: 'ski', cover: cover.path),
    ];
    final bytes = BackupArchive.encode(
      groups,
      files: await BackupArchive.filesOf(groups),
    );
    // A new phone: the files aren't there.
    Directory('${dir.path}/old').deleteSync(recursive: true);

    final backup = BackupArchive.read(bytes);
    final result = await BackupArchive.restore(
      backup.groups,
      files: backup.files,
      pathFor: arrivedAt,
    );

    expect(result.error, isNull);
    final restored = (await repo.getGroupById('trip')).unwrap()!;
    expect(restored.file, '${dir.path}/new/trip/cover.jpg');
    expect(File(restored.file!).readAsStringSync(), 'cover');
    final attachment = restored.expenses.single.attachments.single;
    expect(File(attachment).readAsStringSync(), 'menu');
    // The same photo for another group: saved once.
    final ski = (await repo.getGroupById('ski')).unwrap()!;
    expect(ski.file, restored.file);
  });

  test('a file still on this phone stays where it is', () async {
    final menu = file('menu.pdf', 'menu');
    final groups = [
      trip(files: [menu.path]),
    ];
    final backup = BackupArchive.read(
      BackupArchive.encode(groups, files: await BackupArchive.filesOf(groups)),
    );

    await BackupArchive.restore(
      backup.groups,
      files: backup.files,
      pathFor: arrivedAt,
    );

    final restored = (await repo.getGroupById('trip')).unwrap()!;
    expect(restored.expenses.single.attachments, [menu.path]);
    expect(Directory('${dir.path}/new').existsSync(), isFalse);
  });

  test('a backup from before 2.6, without files, restores as before', () async {
    final groups = [trip(cover: '/gone/cover.jpg')];
    final backup = BackupArchive.read(BackupArchive.encode(groups));

    expect(backup.files, isEmpty);
    await BackupArchive.restore(
      backup.groups,
      files: backup.files,
      pathFor: arrivedAt,
    );
    expect((await repo.getGroupById('trip')).unwrap()!.file, '/gone/cover.jpg');
  });

  test('an app before 2.6 reads the zip and ignores the files', () {
    final groups = [trip()];
    final bytes = BackupArchive.encode(
      groups,
      files: {
        '/old/menu.pdf': [1, 2],
      },
    );
    final json =
        jsonDecode(
              utf8.decode(
                ZipDecoder()
                        .decodeBytes(bytes)
                        .findFile(ExpenseGroupStorageV2.fileName)!
                        .content
                    as List<int>,
              ),
            )
            as Map<String, dynamic>;
    // Still format 2: 2.5 reads it; `files` is a key it doesn't know.
    expect(json['format'], 2);
    expect(json['files'], {'/old/menu.pdf': 'files/0/menu.pdf'});
  });

  group('written to a file, a piece at a time', () {
    test('same content as in memory: groups, files, format', () async {
      final cover = file('cover.jpg', 'cover');
      final menu = file('menu.pdf', 'menu');
      final groups = [
        trip(cover: cover.path, files: [menu.path, 'walk.mp4']),
        trip(id: 'ski', cover: cover.path),
      ];
      final zip = '${dir.path}/backup.zip';
      await BackupArchive.write(
        zip,
        groups,
        await BackupArchive.filePathsOf(groups),
      );

      final read = BackupArchive.read(File(zip).readAsBytesSync());
      expect(read.groups.map((g) => g.id), ['trip', 'ski']);
      expect(read.files.keys, [cover.path, menu.path]);
      expect(utf8.decode(read.files[menu.path]!.content as List<int>), 'menu');
      final archive = ZipDecoder().decodeBytes(File(zip).readAsBytesSync());
      final json =
          jsonDecode(
                utf8.decode(
                  archive.findFile(ExpenseGroupStorageV2.fileName)!.content
                      as List<int>,
                ),
              )
              as Map<String, dynamic>;
      expect(json['format'], 2);
    });

    test('a file gone since it was listed is left out, not fatal', () async {
      final menu = file('menu.pdf', 'menu');
      final groups = [
        trip(files: [menu.path]),
      ];
      final paths = await BackupArchive.filePathsOf(groups);
      menu.deleteSync();
      final zip = '${dir.path}/backup.zip';
      await BackupArchive.write(zip, groups, paths);
      final read = BackupArchive.read(File(zip).readAsBytesSync());
      expect(read.groups, hasLength(1));
      expect(read.files, isEmpty);
    });

    test('a big file goes in whole', () async {
      // 24 MB, written in chunks: the zip holds it byte for byte.
      final big = File('${dir.path}/old/scan.pdf')..createSync(recursive: true);
      final sink = big.openWrite();
      final chunk = List<int>.generate(1 << 20, (i) => i % 251);
      for (var i = 0; i < 24; i++) {
        sink.add(chunk);
      }
      await sink.close();
      final groups = [
        trip(files: [big.path]),
      ];
      final zip = '${dir.path}/backup.zip';
      await BackupArchive.write(zip, groups, [big.path]);
      final entry = ZipDecoder()
          .decodeBytes(File(zip).readAsBytesSync())
          .findFile('files/0/scan.pdf')!;
      expect(entry.size, 24 << 20);
      final content = entry.content as List<int>;
      expect(content[(5 << 20) + 7], ((5 << 20) + 7) % 1048576 % 251);
    });

    test('nothing stored: nothing written', () async {
      final zip = '${dir.path}/backup.zip';
      expect(await BackupArchive.writeFromStorage(zip), isFalse);
      expect(File(zip).existsSync(), isFalse);
    });
  });

  group('read from a file, a piece at a time', () {
    test('a restore puts the files back from the zip on disk', () async {
      final cover = file('cover.jpg', 'cover');
      final menu = file('menu.pdf', 'menu');
      final groups = [
        trip(cover: cover.path, files: [menu.path]),
      ];
      final zip = '${dir.path}/backup.zip';
      await BackupArchive.write(
        zip,
        groups,
        await BackupArchive.filePathsOf(groups),
      );
      // A new phone: the files aren't there.
      Directory('${dir.path}/old').deleteSync(recursive: true);

      final backup = await BackupArchive.readFile(zip);
      final result = await BackupArchive.restore(
        backup.groups,
        files: backup.files,
        pathFor: arrivedAt,
      );
      await backup.close();
      expect(result.error, isNull);
      final saved = (await repo.getGroupById('trip')).unwrap()!;
      expect(File(saved.file!).readAsStringSync(), 'cover');
      expect(
        File(saved.expenses.single.attachments.single).readAsStringSync(),
        'menu',
      );
    });

    test('a big file comes back whole', () async {
      final big = File('${dir.path}/old/scan.pdf')..createSync(recursive: true);
      final sink = big.openWrite();
      final chunk = List<int>.generate(1 << 20, (i) => i % 251);
      for (var i = 0; i < 24; i++) {
        sink.add(chunk);
      }
      await sink.close();
      final groups = [
        trip(files: [big.path]),
      ];
      final zip = '${dir.path}/backup.zip';
      await BackupArchive.write(zip, groups, [big.path]);
      Directory('${dir.path}/old').deleteSync(recursive: true);

      final backup = await BackupArchive.readFile(zip);
      await BackupArchive.restore(
        backup.groups,
        files: backup.files,
        pathFor: arrivedAt,
      );
      await backup.close();
      final saved = (await repo.getGroupById('trip')).unwrap()!;
      final back = File(saved.expenses.single.attachments.single);
      expect(back.lengthSync(), 24 << 20);
      final raf = back.openSync()..setPositionSync((7 << 20) + 9);
      expect(raf.readByteSync(), 9);
      raf.closeSync();
    });

    test('a backup from a newer app is refused, the file released', () async {
      final zip = File('${dir.path}/newer.zip')
        ..writeAsBytesSync(
          ZipEncoder().encode(
            Archive()..addFile(
              ArchiveFile.string(
                ExpenseGroupStorageV2.fileName,
                jsonEncode({'format': 99, 'groups': []}),
              ),
            ),
          ),
        );
      await expectLater(
        BackupArchive.readFile(zip.path),
        throwsA(isA<NewerFormatException>()),
      );
      zip.deleteSync(); // not held open
    });

    test('a bare JSON file is read too', () async {
      final json = File('${dir.path}/backup.json')
        ..writeAsStringSync(jsonEncode([trip().toJson()]));
      final backup = await BackupArchive.readFile(json.path, isZip: false);
      expect(backup.groups.single.id, 'trip');
      expect(backup.files, isEmpty);
    });
  });
}
