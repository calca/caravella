import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/utils/sync_clock.dart';

/// Outcome of a single sync exchange with a peer.
class SyncResult {
  /// Number of operations successfully applied.
  final int applied;

  /// Number of changes this device sent to the peer, when the channel
  /// counts them (Bluetooth updates); 0 otherwise.
  final int sent;

  /// Number of operations skipped (e.g. already up-to-date).
  final int skipped;

  /// Number of operations that failed.
  final int errors;

  /// The sync channel used (e.g. "lan", "cloud", "nearby").
  final String channel;

  /// Identifier of the remote peer.
  final String peerId;

  /// When the sync completed.
  final DateTime syncedAt;

  /// IDs of the groups that were touched (upserted or evaluated) by this
  /// exchange — a single peer exchange can carry deltas for several groups
  /// at once, so this lets history be filtered down to one group.
  final Set<String> groupIds;

  /// Groups this exchange created here, i.e. shared with this device for
  /// the first time (a subset of [groupIds]).
  final Set<String> newGroupIds;

  /// Groups another phone archived that this exchange archived here too (a
  /// subset of [groupIds]): their notification, shortcut and widget go.
  final Set<String> archivedGroupIds;

  /// Groups the peer stopped sharing with this device ("Take off" there):
  /// this exchange removed their grant here, the copy stays.
  final Set<String> unsharedGroupIds;

  /// The peer's device name, when the exchange knows it.
  final String? peerName;

  /// What went wrong, one per [errors] the exchange can explain (a group
  /// not shared with the peer, one that couldn't be read, …).
  final List<SyncProblem> problems;

  const SyncResult({
    required this.applied,
    required this.skipped,
    required this.errors,
    required this.channel,
    required this.peerId,
    required this.syncedAt,
    this.sent = 0,
    this.groupIds = const {},
    this.newGroupIds = const {},
    this.archivedGroupIds = const {},
    this.unsharedGroupIds = const {},
    this.peerName,
    this.problems = const [],
  });

  /// An empty result with zeroed counters and placeholder metadata.
  factory SyncResult.empty() => SyncResult(
    applied: 0,
    skipped: 0,
    errors: 0,
    channel: '',
    peerId: '',
    syncedAt: DateTime.fromMillisecondsSinceEpoch(
      SyncClock.nowMs(),
      isUtc: true,
    ),
  );

  /// This result, with [sent] changes sent to the peer.
  SyncResult withSent(int sent) => SyncResult(
    applied: applied,
    skipped: skipped,
    errors: errors,
    channel: channel,
    peerId: peerId,
    syncedAt: syncedAt,
    sent: sent,
    groupIds: groupIds,
    newGroupIds: newGroupIds,
    archivedGroupIds: archivedGroupIds,
    unsharedGroupIds: unsharedGroupIds,
    peerName: peerName,
    problems: problems,
  );

  /// Merges two results by summing their counters.
  ///
  /// Keeps the [channel] and [peerId] of [a], and the later [syncedAt].
  static SyncResult merge(SyncResult a, SyncResult b) => SyncResult(
    applied: a.applied + b.applied,
    skipped: a.skipped + b.skipped,
    errors: a.errors + b.errors,
    channel: a.channel,
    peerId: a.peerId,
    syncedAt: a.syncedAt.isAfter(b.syncedAt) ? a.syncedAt : b.syncedAt,
    sent: a.sent + b.sent,
    groupIds: {...a.groupIds, ...b.groupIds},
    newGroupIds: {...a.newGroupIds, ...b.newGroupIds},
    archivedGroupIds: {...a.archivedGroupIds, ...b.archivedGroupIds},
    unsharedGroupIds: {...a.unsharedGroupIds, ...b.unsharedGroupIds},
    peerName: a.peerName ?? b.peerName,
    problems: [...a.problems, ...b.problems],
  );

  @override
  String toString() =>
      'SyncResult(applied: $applied, skipped: $skipped, errors: $errors, '
      'channel: $channel, peerId: $peerId, syncedAt: $syncedAt)';
}
