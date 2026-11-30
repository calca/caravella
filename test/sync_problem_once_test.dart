import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/sync/pull_to_sync.dart';
import 'package:io_caravella_egm/sync/sync_activity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:zentoast/zentoast.dart';

/// 2.6 after rc.1: Home shows no sync state. A sync problem is said once
/// (a toast) until it's solved; pulling Home down syncs and says how it
/// went, and with sync off Home can't be pulled.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late SqliteExpenseGroupRepository repo;
  late SyncOrchestrator orchestrator;

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'sync_device_id': 'phone-a'});
    dir = Directory.systemTemp.createTempSync('sync_problem_once');
    repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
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
  }

  /// A delta from phone-b with a group never shared with it: a problem.
  Map<String, dynamic> notShared() => {
    'schema': 2,
    'device_id': 'phone-b',
    'device_name': 'Pixel 9',
    'timestamp': SyncClock.nowMs(),
    'groups': [
      {
        ...ExpenseGroup(
          id: 'ski',
          title: 'Ski',
          currency: '€',
          participants: const [],
          categories: const [],
          expenses: const [],
        ).toJson(),
        '_sync': {'updated_at': SyncClock.nowMs()},
      },
    ],
    'deleted_groups': const [],
  };

  testWidgets('a problem is announced once, while it lasts', (tester) async {
    await start(tester);
    final activity = SyncActivity(ExpenseGroupNotifier())..attach(orchestrator);
    addTearDown(activity.dispose);

    for (var i = 0; i < 2; i++) {
      await tester.runAsync(() async {
        await orchestrator.handleIncomingDelta(notShared(), 'phone-b');
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
    }

    final problems = activity.takeNewProblems();
    expect(problems, hasLength(1));
    expect(problems.single.reason, SyncProblemReason.notShared);
    expect(activity.takeNewProblems(), isEmpty);
  });

  testWidgets('Home can be pulled only while a channel is on', (tester) async {
    await start(tester);
    expect(orchestrator.exchangeOn.value, isFalse);
    await tester.runAsync(() => orchestrator.setLanSyncEnabled(true));
    expect(orchestrator.exchangeOn.value, isTrue);
    await tester.runAsync(() => orchestrator.setLanSyncEnabled(false));
    expect(orchestrator.exchangeOn.value, isFalse);
  });

  testWidgets('pulling down with sync off says nothing', (tester) async {
    await start(tester);
    late BuildContext ctx;
    await tester.pumpWidget(
      ToastProvider.create(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          builder: (context, child) => Stack(
            children: [
              ?child,
              const ToastViewer(alignment: Alignment.bottomCenter),
            ],
          ),
          home: Builder(
            builder: (context) {
              ctx = context;
              return const Scaffold();
            },
          ),
        ),
      ),
    );

    await tester.runAsync(() => pullToSync(ctx, orchestrator));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(ToastViewer), findsOneWidget);
    expect(find.textContaining('Sync'), findsNothing);
  });
}
