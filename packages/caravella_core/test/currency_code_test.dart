import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Since 2.6 a group keeps its currency's ISO code next to the symbol,
/// which several currencies share ("$").
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  ExpenseGroup trip({String? code, String title = 'Sydney'}) => ExpenseGroup(
    id: 'trip',
    title: title,
    currency: r'$',
    currencyCode: code,
    participants: [anna],
    expenses: const [],
    timestamp: DateTime(2026, 12, 1),
    syncEnabled: true,
  );

  test('JSON keeps it; an older group has none', () {
    expect(
      ExpenseGroup.fromJson(trip(code: 'AUD').toJson()).currencyCode,
      'AUD',
    );
    expect(trip().toJson().containsKey('currencyCode'), isFalse);
    expect(trip(code: 'AUD').copyWith(title: 'x').currencyCode, 'AUD');
    expect(trip(code: 'AUD').copyWith(currencyCode: null).currencyCode, isNull);
  });

  group('database and sync', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('currency_code');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    });

    tearDown(() async {
      await repo.close();
      dir.deleteSync(recursive: true);
    });

    test('saved and read back', () async {
      (await repo.saveGroup(trip(code: 'AUD'))).unwrap();
      expect((await repo.getGroupById('trip')).unwrap()!.currencyCode, 'AUD');
    });

    test('a 2.5 peer\'s copy, without the code, keeps ours', () async {
      (await repo.saveGroup(trip(code: 'AUD'))).unwrap();
      final db = await repo.database;
      final dao = SyncDao(db);
      await dao.grantGroupAccess('pixel', 'trip');
      final later = SyncClock.nowMs() + 1000;
      await ConflictResolver(syncDao: dao).applyDelta(db, {
        'schema': 2,
        'device_id': 'pixel',
        'device_name': 'Pixel 9',
        'timestamp': later,
        'groups': [
          {
            ...trip(title: 'Sydney 2027').toJson(),
            '_sync': {
              'device_id': 'pixel',
              'updated_at': later,
              'sync_version': 2,
              'deleted': false,
            },
          },
        ],
        'deleted_groups': const [],
      }, 'lan');
      final g = (await repo.getGroupById('trip')).unwrap()!;
      expect(g.title, 'Sydney 2027');
      expect(g.currencyCode, 'AUD');
    });
  });

  test('an import keeps the file\'s code', () {
    final draft = SplitwiseImport.read(
      CsvTable.parse(
        'Date,Description,Category,Cost,Currency,Anna,Luca\n'
        '2026-11-12,Hotel,Stay,90,AUD,45,-45\n',
      ),
    );
    final g = draft.toGroup(
      title: 'Sydney',
      currency: r'$',
      currencyCode: draft.currencyCode,
    );
    expect(g.currencyCode, 'AUD');
  });
}
