import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/history/expenses_history_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

/// A group a paired device offered (#808) waits first on the Groups page,
/// with Decline and Accept; declining takes it away.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('an offer waits on the Groups page; Decline removes it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone-a'});
    ExpenseGroupRepositoryFactory.reset();
    useTestDatabase();
    final dir = Directory.systemTemp.createTempSync('groups_page_offer');
    final repo = SqliteExpenseGroupRepository(
      databasePath: '${dir.path}/sync.db',
    );
    late SyncOrchestrator orchestrator;
    await tester.runAsync(() async {
      DeviceIdentity.reset();
      await DeviceIdentity.initialize();
      orchestrator = SyncOrchestrator(
        lanChannel: LanSyncChannel(mdns: false, port: 0),
        syncManager: SyncManager(repository: repo),
      );
      await orchestrator.initialize();
      await SyncDao(await repo.database).saveGroupOffer(
        GroupOffer(
          deviceId: 'phone-b',
          deviceName: 'Pixel 9 di Anna',
          groupId: 'ski',
          groupTitle: 'Ski',
          receivedAt: DateTime(2026, 11, 29),
        ),
      );
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await orchestrator.dispose();
        await repo.close();
      });
      DeviceIdentity.reset();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
          Provider<SyncOrchestrator?>.value(value: orchestrator),
        ],
        child: ToastProvider.create(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const ExpesensHistoryPage(),
          ),
        ),
      ),
    );
    // Real I/O (SQLite, the orchestrator) runs outside fake time: wait for
    // what should show, up to 5 s, not a fixed few frames (slow CI).
    Future<void> settleUntil(bool Function() done) async {
      for (var i = 0; i < 80 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    await settleUntil(() => find.text('Ski').evaluate().isNotEmpty);
    expect(find.text('Ski'), findsOneWidget);
    expect(find.text('Pixel 9 di Anna wants to share it'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);

    await tester.tap(find.text('Decline'));
    await settleUntil(() => find.text('Ski').evaluate().isEmpty);

    expect(find.text('Ski'), findsNothing);
    expect(await tester.runAsync(orchestrator.getGroupOffers), isEmpty);
  });
}
