import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/home/cards/home_cards_section.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 2.6.0 beta: with a shared group, Wi-Fi sync starts just after launch.
/// Home then became pullable by wrapping the page in a RefreshIndicator,
/// which rebuilt all of it: a flash. The page must stay the same.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  testWidgets('sync starting after launch keeps Home as it is', (tester) async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone-a'});
    final dir = Directory.systemTemp.createTempSync('home_no_flash');
    final repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
    late SyncOrchestrator orchestrator;
    await tester.runAsync(() async {
      DeviceIdentity.reset();
      await DeviceIdentity.initialize();
      orchestrator = SyncOrchestrator(
        lanChannel: LanSyncChannel(mdns: false, port: 0),
        syncManager: SyncManager(repository: repo),
      );
      await orchestrator.initialize();
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await orchestrator.dispose();
        await repo.close();
      });
      DeviceIdentity.reset();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    final group = ExpenseGroup(
      id: 'ski',
      title: 'Ski',
      currency: '€',
      participants: [ExpenseParticipant(name: 'Anna', id: 'anna')],
      categories: const [],
      expenses: const [],
      timestamp: DateTime(2026, 12, 1),
      pinned: true,
      syncEnabled: true,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserNameNotifier()),
          ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
          Provider<SyncOrchestrator?>.value(value: orchestrator),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          home: Scaffold(
            body: HomeCardsSection(
              onTripAdded: () {},
              pinnedTrip: group,
              initialGroups: [group],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final before = tester.state(find.byType(Scrollable).first);
    expect(orchestrator.exchangeOn.value, isFalse);

    await tester.runAsync(() => orchestrator.setLanSyncEnabled(true));
    expect(orchestrator.exchangeOn.value, isTrue);
    await tester.pump();

    expect(
      identical(tester.state(find.byType(Scrollable).first), before),
      isTrue,
      reason: 'Home was rebuilt from scratch when sync started',
    );
    expect(find.byType(RefreshIndicator), findsOneWidget);

    await tester.runAsync(() => orchestrator.setLanSyncEnabled(false));
    await tester.pumpWidget(const SizedBox());
  });
}
