import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/group/pages/expense_group_sync_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zentoast/zentoast.dart';

/// A group's sync page with Wi-Fi sync off (and no Bluetooth, as in tests):
/// it says what sharing needs and turns Wi-Fi sync on right there (2.6,
/// #812), instead of sending the user to the settings.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('Wi-Fi sync off: turned on from the group', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tempDir = Directory.systemTemp.createTempSync('channels_off');
    final repository = SqliteExpenseGroupRepository(
      databasePath: '${tempDir.path}/repo.db',
    );
    late SyncOrchestrator orchestrator;
    await tester.runAsync(() async {
      await repository.getAllGroups();
      orchestrator = SyncOrchestrator(
        lanChannel: LanSyncChannel(mdns: false, port: 0),
        syncManager: SyncManager(repository: repository),
      );
      await orchestrator.initialize();
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await orchestrator.dispose();
        await repository.close();
      });
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final group = ExpenseGroup(
      id: 'g',
      title: 'Norway',
      currency: '€',
      participants: const [],
      categories: const [],
      expenses: const [],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SyncOrchestrator?>.value(value: orchestrator),
          ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
        ],
        child: ToastProvider.create(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: ExpenseGroupSyncPage(trip: group),
          ),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    expect(
      find.text('To exchange this group you need Wi-Fi sync.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Turn on Wi-Fi sync'));
    await settle();

    expect(await tester.runAsync(orchestrator.isLanSyncEnabled), isTrue);
    expect(find.text('Turn on Wi-Fi sync'), findsNothing);
  });
}
