import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// #813, phase 0: a group from another phone carries that phone's paths to
/// its photo and attachments. Here they don't exist: this phone's working
/// files stay. A removal, or a path that works here, comes through.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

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

  late Directory dir;
  late SqliteExpenseGroupRepository repo;
  late ConflictResolver resolver;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('keep_own_files');
    repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    final db = await repo.database;
    final dao = SyncDao(db);
    await dao.grantGroupAccess('pixel', 'trip');
    resolver = ConflictResolver(
      syncDao: dao,
      fileExists: (path) => path.startsWith('/here/'),
    );
    (await repo.saveGroup(
      trip(file: '/here/cover.jpg', attachments: ['/here/receipt.jpg']),
    )).unwrap();
  });

  tearDown(() async {
    await repo.close();
    dir.deleteSync(recursive: true);
  });

  /// The other phone's [group], changed after this one's; with [merge] as
  /// a 2.5+ phone sends it (expense times: the two copies are merged),
  /// otherwise as an older one (the newer group wins whole).
  Future<ExpenseGroup> receive(
    ExpenseGroup group, {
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

  for (final merge in [true, false]) {
    final how = merge ? 'merged' : 'whole';
    test('their paths that are not here keep ours ($how)', () async {
      final got = await receive(
        trip(
          title: 'Norway 2027',
          file: '/there/cover.jpg',
          attachments: ['/there/receipt.jpg'],
        ),
        merge: merge,
      );

      expect(got.title, 'Norway 2027');
      expect(got.file, '/here/cover.jpg');
      expect(got.expenses.single.attachments, ['/here/receipt.jpg']);
    });

    test('a removal comes through ($how)', () async {
      final got = await receive(trip(title: 'Norway 2027'), merge: merge);

      expect(got.file, isNull);
      expect(got.expenses.single.attachments, isEmpty);
    });

    test('a path that works here comes through ($how)', () async {
      final got = await receive(
        trip(file: '/here/other.jpg', attachments: ['/here/other.pdf']),
        merge: merge,
      );

      expect(got.file, '/here/other.jpg');
      expect(got.expenses.single.attachments, ['/here/other.pdf']);
    });
  }
}
