import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/sync/sync_activity.dart';

SyncCompleted _done({int applied = 1, int errors = 0, Set<String>? ids}) =>
    SyncCompleted(
      SyncResult(
        applied: applied,
        skipped: 0,
        errors: errors,
        channel: 'lan',
        peerId: 'peer',
        syncedAt: DateTime(2026, 10, 19),
        groupIds: ids ?? {'g1'},
      ),
    );

/// Records the exchanges [SyncActivity] asks for.
class _Recording extends SyncOrchestrator {
  _Recording(SqliteExpenseGroupRepository repo)
    : super(
        lanChannel: LanSyncChannel(mdns: false),
        syncManager: SyncManager(repository: repo),
      );

  final lan = <({Duration delay, bool rediscover})>[];

  @override
  void requestLanSync({
    Duration delay = const Duration(seconds: 3),
    bool rediscover = false,
  }) => lan.add((delay: delay, rediscover: rediscover));

  @override
  void requestCloudSync({Duration delay = const Duration(seconds: 30)}) {}
}

void main() {
  test('changes from a sync refresh the touched groups', () {
    final groups = ExpenseGroupNotifier();
    final activity = SyncActivity(groups);
    final before = groups.revision;

    activity.handle(_done(applied: 0));
    expect(groups.revision, before, reason: 'nothing applied, no refresh');

    activity.handle(_done(applied: 2, ids: {'g1', 'g2'}));
    expect(groups.updatedGroupIds, containsAll(['g1', 'g2']));
    expect(groups.revision, greaterThan(before));
  });

  test(
    'a group taken off this phone, or this phone forgotten, is said once',
    () {
      final activity = SyncActivity(ExpenseGroupNotifier());
      var notified = 0;
      activity.addListener(() => notified++);

      activity.handle(
        SyncCompleted(
          SyncResult(
            applied: 0,
            skipped: 0,
            errors: 0,
            channel: 'lan',
            peerId: 'peer',
            syncedAt: DateTime(2026, 11, 29),
            unsharedGroupIds: {'ski'},
            peerName: 'Pixel 9',
          ),
        ),
      );
      activity.handle(
        const PeerForgotThisDevice(deviceId: 'peer', deviceName: 'Pixel 9'),
      );

      expect(notified, 2);
      final notices = activity.takeNotices();
      expect(notices.map((n) => (n.groupId, n.from, n.forgotten)), [
        ('ski', 'Pixel 9', false),
        (null, 'Pixel 9', true),
      ]);
      expect(activity.takeNotices(), isEmpty);
    },
  );

  test('a group archived by a sync loses its notification', () async {
    final groups = ExpenseGroupNotifier();
    final cancelled = <String>[];
    var shortcuts = 0;
    groups.setNotificationCancelCallback((id) async => cancelled.add(id));
    groups.setShortcutsUpdateCallback(() => shortcuts++);
    final activity = SyncActivity(groups);

    activity.handle(
      SyncCompleted(
        SyncResult(
          applied: 2,
          skipped: 0,
          errors: 0,
          channel: 'lan',
          peerId: 'peer',
          syncedAt: DateTime(2026, 11, 29),
          groupIds: {'g1', 'g2'},
          archivedGroupIds: {'g2'},
        ),
      ),
    );
    await pumpEventQueue();

    expect(cancelled, ['g2']);
    expect(shortcuts, 1);
  });

  testWidgets('syncing: on at a start, off shortly after the end', (
    tester,
  ) async {
    final activity = SyncActivity(ExpenseGroupNotifier());
    addTearDown(activity.dispose);
    expect(activity.syncing.value, isFalse);

    activity.handle(const SyncStarted('lan'));
    activity.handle(const SyncStarted('lan')); // the manager's, too
    expect(activity.syncing.value, isTrue);

    activity.handle(_done());
    expect(activity.syncing.value, isTrue, reason: 'no flicker');
    await tester.pump(const Duration(seconds: 1));
    expect(activity.syncing.value, isFalse);

    // An end never reported: off after the longest exchange.
    activity.handle(const SyncStarted('lan'));
    await tester.pump(SyncActivity.maxSyncing);
    expect(activity.syncing.value, isFalse);
  });

  test('an offer from a paired device is announced once', () {
    final activity = SyncActivity(ExpenseGroupNotifier());
    var notified = 0;
    activity.addListener(() => notified++);
    final offer = GroupOffer(
      deviceId: 'p',
      deviceName: 'Pixel 9',
      groupId: 'ski',
      groupTitle: 'Ski',
      receivedAt: DateTime(2026, 11, 29),
    );

    activity.handle(GroupOffersChanged(received: offer));
    activity.handle(const GroupOffersChanged()); // a state change only

    expect(notified, 1);
    expect(activity.takeOffers().map((o) => o.groupId), ['ski']);
    expect(activity.takeOffers(), isEmpty);
  });

  test('a group shared for the first time is announced once', () {
    final groups = ExpenseGroupNotifier();
    final activity = SyncActivity(groups);
    var notified = 0;
    activity.addListener(() => notified++);

    activity.handle(
      SyncCompleted(
        SyncResult(
          applied: 1,
          skipped: 0,
          errors: 0,
          channel: 'lan',
          peerId: 'peer',
          syncedAt: DateTime(2026, 10, 26),
          groupIds: {'g1'},
          newGroupIds: {'g1'},
          peerName: 'Pixel 9',
        ),
      ),
    );
    expect(notified, 1);
    expect(activity.takeReceived(), [(groupId: 'g1', from: 'Pixel 9')]);
    expect(activity.takeReceived(), isEmpty);

    // An update to a group already here isn't announced.
    activity.handle(_done(applied: 1, ids: {'g1'}));
    expect(notified, 1);
  });

  test('a group from my own devices (Google Drive) is not announced', () {
    final groups = ExpenseGroupNotifier();
    final activity = SyncActivity(groups);
    var notified = 0;
    activity.addListener(() => notified++);

    activity.handle(
      SyncCompleted(
        SyncResult(
          applied: 1,
          skipped: 0,
          errors: 0,
          channel: 'cloud',
          peerId: 'my-tablet',
          syncedAt: DateTime(2026, 11, 10),
          groupIds: {'g1'},
          newGroupIds: {'g1'},
          peerName: 'Tablet',
        ),
      ),
    );

    expect(groups.updatedGroupIds, contains('g1'));
    expect(notified, 0);
    expect(activity.takeReceived(), isEmpty);
  });

  group('Wi-Fi exchanges asked for', () {
    late Directory dir;
    late SqliteExpenseGroupRepository repo;
    late _Recording orchestrator;
    late ExpenseGroupNotifier groups;
    late SyncActivity activity;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('sync_activity');
      repo = SqliteExpenseGroupRepository(databasePath: '${dir.path}/a.db');
      orchestrator = _Recording(repo);
      groups = ExpenseGroupNotifier();
      activity = SyncActivity(groups)..attach(orchestrator);
    });

    tearDown(() async {
      activity.dispose();
      await repo.close();
      dir.deleteSync(recursive: true);
    });

    test('a change here asks for one', () {
      groups.notifyGroupUpdated('g1');
      expect(orchestrator.lan, [
        (delay: const Duration(seconds: 3), rediscover: false),
      ]);
    });

    test('changes that came from a sync do not ask for one back', () {
      activity.handle(_done(applied: 1, ids: {'g1'}));
      expect(groups.updatedGroupIds, contains('g1'));
      expect(orchestrator.lan, isEmpty);
    });

    test('files that arrived show without an exchange (#813)', () {
      activity.handle(const FilesArrived({'g1', 'g2'}));
      expect(groups.updatedGroupIds, containsAll(['g1', 'g2']));
      expect(activity.applyingSync, isFalse, reason: 'not an edit elsewhere');
      expect(orchestrator.lan, isEmpty);
    });

    testWidgets('back in the app: look for the phones again; leaving: now', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(orchestrator.lan.last, (delay: Duration.zero, rediscover: false));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(orchestrator.lan.last, (
        delay: const Duration(seconds: 1),
        rediscover: true,
      ));
    });
  });
}
