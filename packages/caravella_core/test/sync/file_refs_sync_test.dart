import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #813, phase 1: a group's files travel as refs (content hash, size,
/// name, whose phone). The receiver uses its own copy of the same content,
/// or a placeholder that says whose phone has the file.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  // SHA-256 of "hello".
  const hello =
      '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824';
  const other =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final food = ExpenseCategory(name: 'Food', id: 'food');

  ExpenseGroup trip({
    String title = 'Norway',
    String? file,
    List<String> attachments = const [],
  }) => ExpenseGroup(
    id: 'trip',
    title: title,
    currency: '€',
    participants: [anna],
    categories: [food],
    expenses: [
      ExpenseDetails(
        id: 'soup',
        name: 'Soup',
        category: food,
        amount: 10,
        paidBy: anna,
        date: DateTime(2026, 12, 1),
        attachments: attachments,
      ),
    ],
    timestamp: DateTime(2026, 12, 1),
    file: file,
    syncEnabled: true,
  );

  Map<String, dynamic> ref(String sha, String name, {int size = 5}) => {
    'sha256': sha,
    'size': size,
    'name': name,
    'owner_id': 'pixel',
    'owner_name': 'Anna',
  };

  late Directory dir;
  late SqliteExpenseGroupRepository repo;
  late ConflictResolver resolver;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('file_refs');
    repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    final db = await repo.database;
    final dao = SyncDao(db);
    await dao.grantGroupAccess('pixel', 'trip');
    resolver = ConflictResolver(
      syncDao: dao,
      fileExists: (path) =>
          path.startsWith('/here/') || File(path).existsSync(),
    );
  });

  tearDown(() async {
    await repo.close();
    dir.deleteSync(recursive: true);
  });

  Future<ExpenseGroup> receive(
    ExpenseGroup group,
    Map<String, dynamic> files, {
    required bool merge,
  }) async {
    final later = SyncClock.nowMs() + 1000;
    await resolver.applyDelta(await repo.database, {
      'device_id': 'pixel',
      'device_name': 'Pixel 9',
      'timestamp': later,
      'groups': [
        {
          ...group.toJson(),
          '_files': files,
          '_sync': {
            'device_id': 'pixel',
            'updated_at': later,
            'sync_version': 2,
            'deleted': false,
            if (merge) ...{
              'expenses': {'soup': later},
              'deleted_expenses': <String, int>{},
              'meta_updated_at': later,
            },
          },
        },
      ],
      'deleted_groups': const [],
    }, 'lan');
    return (await repo.getGroupById('trip')).unwrap()!;
  }

  test('a file is hashed once, by its content', () async {
    final db = await repo.database;
    final file = File('${dir.path}/1764000000000_menu.jpg')
      ..writeAsStringSync('hello');

    final first = (await FileRefs.of(db, file.path))!;
    expect(first.sha256, hello);
    expect(first.size, 5);
    expect(first.name, 'menu.jpg');

    expect((await FileRefs.of(db, file.path))!.sha256, hello);
    expect(await db.query(kTableFileRefs), hasLength(1));
    expect(await FileRefs.of(db, '${dir.path}/missing.jpg'), isNull);
  });

  test('a placeholder says which file it stands for', () {
    final ref = FileRef.tryParse(ref_(hello))!;
    final path = FileRefs.placeholder(ref);

    expect(FileRefs.isRemote(path), isTrue);
    expect(FileRefs.hashOf(path), hello);
    expect(FileRefs.displayName(path), 'menu.jpg');
    expect(FileRefs.isRemote('/here/menu.jpg'), isFalse);
    expect(
      FileRef.tryParse({'sha256': 'nope', 'size': 1, 'name': 'a'}),
      isNull,
    );
  });

  for (final merge in [true, false]) {
    final how = merge ? 'merged' : 'whole';

    test(
      'a file only the other phone has becomes a placeholder ($how)',
      () async {
        (await repo.saveGroup(trip())).unwrap();

        final got = await receive(
          trip(file: '/there/cover.jpg', attachments: ['/there/menu.jpg']),
          {
            '/there/cover.jpg': ref(other, 'cover.jpg'),
            '/there/menu.jpg': ref(hello, 'menu.jpg'),
          },
          merge: merge,
        );

        expect(got.file, 'caravella-file:$other/cover.jpg');
        expect(got.expenses.single.attachments, [
          'caravella-file:$hello/menu.jpg',
        ]);
        final known = (await FileRefs.remote(await repo.database, hello))!;
        expect(known.ownerName, 'Anna');
        expect(known.name, 'menu.jpg');
      },
    );

    test('the same content here is used instead ($how)', () async {
      final db = await repo.database;
      final mine = File('${dir.path}/receipt.jpg')..writeAsStringSync('hello');
      await FileRefs.of(db, mine.path);
      (await repo.saveGroup(trip())).unwrap();

      final got = await receive(trip(attachments: ['/there/menu.jpg']), {
        '/there/menu.jpg': ref(hello, 'menu.jpg'),
      }, merge: merge);

      expect(got.expenses.single.attachments, [mine.path]);
    });

    test('a new file from the other phone replaces ours ($how)', () async {
      (await repo.saveGroup(
        trip(file: '/here/cover.jpg', attachments: ['/here/receipt.jpg']),
      )).unwrap();

      final got = await receive(
        trip(file: '/there/new.jpg', attachments: ['/there/new.pdf']),
        {
          '/there/new.jpg': ref(other, 'new.jpg'),
          '/there/new.pdf': ref(hello, 'new.pdf'),
        },
        merge: merge,
      );

      expect(got.file, 'caravella-file:$other/new.jpg');
      expect(got.expenses.single.attachments, [
        'caravella-file:$hello/new.pdf',
      ]);
    });
  }

  test('a delta says what each file is', () async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone'});
    DeviceIdentity.reset();
    await DeviceIdentity.initialize();
    addTearDown(DeviceIdentity.reset);
    final db = await repo.database;
    final cover = File('${dir.path}/cover.jpg')..writeAsStringSync('hello');
    (await repo.saveGroup(
      trip(
        file: cover.path,
        attachments: ['caravella-file:$other/menu.jpg', '/gone/x.pdf'],
      ),
    )).unwrap();
    await FileRefs.rememberRemote(
      db,
      FileRef.tryParse(ref(other, 'menu.jpg'))!,
    );

    final snapshot = await DeltaBuilder(
      syncDao: SyncDao(db),
      repository: repo,
    ).buildSnapshot();
    final files =
        (snapshot['groups'] as List).single['_files'] as Map<String, dynamic>;

    expect(files.keys, [cover.path, 'caravella-file:$other/menu.jpg']);
    expect(files[cover.path]['sha256'], hello);
    expect(files[cover.path]['owner_id'], 'phone');
    expect(files['caravella-file:$other/menu.jpg']['owner_name'], 'Anna');
  });

  test('a placeholder goes on with the ref it was made from', () async {
    final db = await repo.database;
    await FileRefs.rememberRemote(db, FileRef.tryParse(ref_(hello))!);

    final got = (await FileRefs.of(db, 'caravella-file:$hello/menu.jpg'))!;
    expect(got.ownerName, 'Anna');
    expect(got.ownerId, 'pixel');
  });
}

Map<String, dynamic> ref_(String sha) => {
  'sha256': sha,
  'size': 5,
  'name': 'menu.jpg',
  'owner_id': 'pixel',
  'owner_name': 'Anna',
};
