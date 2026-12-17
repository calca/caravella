import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:material_ui/material_ui.dart';

/// Bridges the [SyncOrchestrator] to the UI: when a sync applies remote
/// changes, marks the touched groups updated on [ExpenseGroupNotifier], so
/// Home, Groups and an open group page reload them without a manual
/// refresh. Groups shared with this device for the first time get a pending
/// welcome (see [SharedGroupPreferences]) and are announced once through
/// [takeReceived]. (Overall sync state is shown by Home's sync button.)
///
/// It also asks for an exchange shortly after the groups change here, when
/// the app comes back and when it goes to the background: over Google
/// Drive ([SyncOrchestrator.requestCloudSync]) and with the paired phones
/// on the same Wi-Fi ([SyncOrchestrator.requestLanSync], looking for them
/// again when the app comes back); nothing on a channel that is off.
class SyncActivity extends ChangeNotifier {
  final ExpenseGroupNotifier _groups;
  SyncOrchestrator? _orchestrator;
  StreamSubscription<SyncEvent>? _sub;
  AppLifecycleListener? _lifecycle;
  int _seenRevision = 0;

  /// Set while a sync's changes are being applied to the notifier: they
  /// came from a phone, so they don't ask for a Wi-Fi exchange back.
  bool _applyingSync = false;

  /// Whether files that arrived are being shown (see [FilesArrived]).
  bool _placingFiles = false;

  /// Whether the changes being announced to the groups' listeners come
  /// from a sync (read it while handling [ExpenseGroupNotifier]'s
  /// notification: e.g. the group page lights up the expenses that came
  /// from another phone).
  bool get applyingSync => _applyingSync;

  /// The device whose changes are being announced, while [applyingSync]
  /// (null when it didn't say).
  String? get applyingFrom => _applyingSync ? _applyingFrom : null;
  String? _applyingFrom;

  /// Whether an exchange is running, on any channel: shared groups' circles
  /// breathe meanwhile ([GroupSyncBadge]). Back to false at the latest
  /// [maxSyncing] after the last start, in case an end is never reported.
  final ValueNotifier<bool> syncing = ValueNotifier(false);
  Timer? _syncingOff;
  static const maxSyncing = Duration(seconds: 45);
  final List<({String groupId, String? from})> _received = [];
  final List<SyncNotice> _notices = [];
  final List<GroupOffer> _offers = [];

  SyncActivity(this._groups);

  /// Connects to [orchestrator] (null until sync has started);
  /// reconnecting to the same one does nothing.
  void attach(SyncOrchestrator? orchestrator) {
    if (identical(orchestrator, _orchestrator)) return;
    _sub?.cancel();
    _groups.removeListener(_onGroupsChanged);
    _lifecycle?.dispose();
    _lifecycle = null;
    _orchestrator = orchestrator;
    _sub = orchestrator?.events.listen(handle);
    if (orchestrator == null) return;
    _seenRevision = _groups.revision;
    _groups.addListener(_onGroupsChanged);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        orchestrator.requestCloudSync(delay: const Duration(seconds: 2));
        orchestrator.requestLanSync(
          delay: const Duration(seconds: 1),
          rediscover: true,
        );
      },
      onPause: () {
        orchestrator.requestCloudSync(delay: Duration.zero);
        orchestrator.requestLanSync(delay: Duration.zero);
      },
    );
  }

  void _onGroupsChanged() {
    if (_groups.revision == _seenRevision) return;
    _seenRevision = _groups.revision;
    _orchestrator?.requestCloudSync();
    if (!_applyingSync && !_placingFiles) _orchestrator?.requestLanSync();
  }

  /// Applies one sync event (public for tests).
  @visibleForTesting
  void handle(SyncEvent event) {
    _trackSyncing(event);
    if (event is SyncCompleted || event is SyncFailed) _noteProblems();
    if (event case GroupOffersChanged(:final received?)) {
      _offers.add(received);
      notifyListeners();
      return;
    }
    // Files that arrived (#813): their groups show them. Not a change to
    // send back, so no exchange follows; nor another phone's edit, so an
    // open expense isn't flagged as changed.
    if (event case FilesArrived(:final groupIds)) {
      _placingFiles = true;
      try {
        for (final id in groupIds) {
          _groups.notifyGroupUpdated(id);
        }
      } finally {
        _placingFiles = false;
      }
      return;
    }
    if (event case PeerForgotThisDevice(:final deviceName)) {
      _notices.add(SyncNotice.forgotten(from: deviceName));
      notifyListeners();
      return;
    }
    // No device shares them any more (#895): Home drops their shared dot.
    if (event case GroupsNoLongerShared(:final groupIds)) {
      for (final id in groupIds) {
        _groups.notifyGroupUpdated(id);
      }
      return;
    }
    if (event case SyncCompleted(:final result)
        when result.unsharedGroupIds.isNotEmpty) {
      for (final id in result.unsharedGroupIds) {
        _notices.add(SyncNotice.unshared(groupId: id, from: result.peerName));
        // Local again when it was the last device (#895).
        _groups.notifyGroupUpdated(id);
      }
      notifyListeners();
    }
    if (event case SyncCompleted(:final result) when result.applied > 0) {
      _applyingSync = true;
      _applyingFrom = result.peerName;
      try {
        for (final id in result.groupIds) {
          _groups.notifyGroupUpdated(id);
        }
        for (final id in result.archivedGroupIds) {
          unawaited(_groups.notifyGroupArchivedBySync(id));
        }
      } finally {
        _applyingSync = false;
        _applyingFrom = null;
      }
      // From the user's own devices (Google Drive): no "shared with you".
      if (result.newGroupIds.isNotEmpty && result.channel != 'cloud') {
        for (final id in result.newGroupIds) {
          if (PreferencesService.isInitialized) {
            PreferencesService.instance.sharedGroups.addPendingWelcome(
              id,
              result.peerName ?? '',
            );
          }
          _received.add((groupId: id, from: result.peerName));
        }
        notifyListeners();
      }
    }
  }

  /// Groups received since the last call (to announce them once), with the
  /// name of the device that shared them when known.
  List<({String groupId, String? from})> takeReceived() {
    final taken = List.of(_received);
    _received.clear();
    return taken;
  }

  /// The sync problems already announced (by [_problemKey]): a problem is
  /// said once, with a toast, until it's solved (then, if it comes back,
  /// again). Home shows nothing else for them (2.6).
  final Set<String> _announcedProblems = {};
  final List<SyncProblem> _newProblems = [];

  static String _problemKey(SyncProblem p) =>
      '${p.reason.name}|${p.peerId}|${p.groupId ?? ''}';

  void _noteProblems() {
    final orchestrator = _orchestrator;
    if (orchestrator == null) return;
    final current = {for (final p in orchestrator.problems) _problemKey(p): p};
    _announcedProblems.removeWhere((k) => !current.containsKey(k));
    var added = false;
    current.forEach((key, problem) {
      if (_announcedProblems.add(key)) {
        _newProblems.add(problem);
        added = true;
      }
    });
    if (added) notifyListeners();
  }

  /// Sync problems that appeared since the last call, to say once.
  List<SyncProblem> takeNewProblems() {
    final taken = List.of(_newProblems);
    _newProblems.clear();
    return taken;
  }

  /// Groups paired devices offered to share since the last call (#808), to
  /// announce once; they wait on the Groups page.
  List<GroupOffer> takeOffers() {
    final taken = List.of(_offers);
    _offers.clear();
    return taken;
  }

  /// What other phones did to the sharing with this one since the last
  /// call (to say it once).
  List<SyncNotice> takeNotices() {
    final taken = List.of(_notices);
    _notices.clear();
    return taken;
  }

  void _trackSyncing(SyncEvent event) {
    switch (event) {
      // An exchange reports more than one start (the channel's, then the
      // manager's) and one end: so no count, just on at a start and off
      // shortly after an end, unless another start came meanwhile.
      case SyncStarted():
        _syncingOff?.cancel();
        _syncingOff = Timer(maxSyncing, () => syncing.value = false);
        syncing.value = true;
      case SyncCompleted() || SyncFailed():
        _syncingOff?.cancel();
        _syncingOff = Timer(
          const Duration(milliseconds: 600),
          () => syncing.value = false,
        );
      default:
        return;
    }
  }

  @override
  void dispose() {
    _syncingOff?.cancel();
    syncing.dispose();
    _sub?.cancel();
    _groups.removeListener(_onGroupsChanged);
    _lifecycle?.dispose();
    super.dispose();
  }
}

/// Something another phone did to the sharing with this one, said once by
/// a toast: it took a group off this phone ([groupId] set), or forgot this
/// phone. [from] is its name, when known.
class SyncNotice {
  final String? groupId;
  final String? from;

  const SyncNotice.unshared({required String this.groupId, this.from});
  const SyncNotice.forgotten({this.from}) : groupId = null;

  bool get forgotten => groupId == null;
}
