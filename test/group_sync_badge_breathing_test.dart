import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/sync/group_sync_badge.dart';
import 'package:io_caravella_egm/sync/sync_activity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// A shared group's circle breathes while an exchange runs (2.6, #815),
/// unless the phone asks for less motion.
void main() {
  final group = ExpenseGroup(
    id: 'g',
    title: 'Norway',
    currency: '€',
    participants: const [],
    categories: const [],
    expenses: const [],
    syncEnabled: true,
  );

  Future<SyncActivity> pump(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    final activity = SyncActivity(ExpenseGroupNotifier());
    addTearDown(activity.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: activity,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Scaffold(
              body: GroupSyncBadge(
                group: group,
                background: Colors.white,
                foreground: Colors.black,
                dotOnly: true,
              ),
            ),
          ),
        ),
      ),
    );
    return activity;
  }

  Finder breathing() => find.descendant(
    of: find.byType(GroupSyncBadge),
    matching: find.byType(FadeTransition),
  );

  testWidgets('still, then breathing while syncing', (tester) async {
    final activity = await pump(tester);
    expect(breathing(), findsNothing);

    activity.handle(const SyncStarted('lan'));
    await tester.pump();
    expect(breathing(), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('syncing', caseSensitive: false)),
      findsOneWidget,
    );

    activity.handle(
      SyncCompleted(
        SyncResult(
          applied: 0,
          skipped: 0,
          errors: 0,
          channel: 'lan',
          peerId: 'p',
          syncedAt: DateTime(2026, 11, 29),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(breathing(), findsNothing);
  });

  testWidgets('with less motion it stays still', (tester) async {
    final activity = await pump(tester, reduceMotion: true);

    activity.handle(const SyncStarted('lan'));
    await tester.pump();

    expect(breathing(), findsNothing);
    activity.handle(const SyncFailed('x'));
    await tester.pump(const Duration(seconds: 1));
  });
}
