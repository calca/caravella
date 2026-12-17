import 'package:caravella_core/sync/models/group_offer.dart';
import 'package:caravella_core/sync/models/sync_problem.dart';
import 'package:caravella_core/sync/models/sync_result.dart';

/// High-level state of the sync engine.
enum SyncStatus { idle, syncing, success, error }

/// Events emitted by the sync engine to signal lifecycle changes.
sealed class SyncEvent {
  const SyncEvent();
}

/// Sync has started on the given [channel].
class SyncStarted extends SyncEvent {
  /// The channel being used (e.g. "lan", "cloud", "nearby").
  final String channel;

  const SyncStarted(this.channel);

  @override
  String toString() => 'SyncStarted(channel: $channel)';
}

/// Sync completed successfully with the given [result].
class SyncCompleted extends SyncEvent {
  /// The outcome of the sync exchange.
  final SyncResult result;

  const SyncCompleted(this.result);

  @override
  String toString() => 'SyncCompleted(result: $result)';
}

/// Sync failed with the given [error] description.
class SyncFailed extends SyncEvent {
  /// Human-readable error description.
  final String error;

  /// The peer couldn't be reached (offline, another network): the normal
  /// state of device-to-device sync, not something to warn about.
  final bool unreachable;

  /// Why, for the user ([error] is the technical detail, for the log).
  final SyncProblemReason reason;

  /// The peer the exchange was with, when known.
  final String? peerId;

  /// The channel it was on (e.g. "lan"), when known.
  final String? channel;

  const SyncFailed(
    this.error, {
    this.unreachable = false,
    this.reason = SyncProblemReason.failed,
    this.peerId,
    this.channel,
  });

  @override
  String toString() =>
      'SyncFailed(error: $error${unreachable ? ', unreachable' : ''})';
}

/// The paired device [deviceId] forgot this one ("Forget this device"
/// there, 2.6) and said so in its answer to an exchange, signed with the
/// pairing's key: this device forgets it too, and keeps its copies of the
/// groups. [deviceName] is the name it had here (empty until the
/// orchestrator has looked it up).
class PeerForgotThisDevice extends SyncEvent {
  final String deviceId;
  final String deviceName;

  const PeerForgotThisDevice({required this.deviceId, this.deviceName = ''});

  @override
  String toString() => 'PeerForgotThisDevice(device: $deviceId)';
}

/// No paired device shares [groupIds] any more (#895): the last one was
/// taken off the group or forgotten, here or by the other phone. They are
/// local again (`syncEnabled` false), so their shared dot goes.
class GroupsNoLongerShared extends SyncEvent {
  final Set<String> groupIds;

  const GroupsNoLongerShared(this.groupIds);

  @override
  String toString() => 'GroupsNoLongerShared($groupIds)';
}

/// The offers between paired devices changed (#808): [received] is an
/// offer that just arrived here (to announce), null when only their states
/// changed (one answered, accepted or declined here or there).
class GroupOffersChanged extends SyncEvent {
  final GroupOffer? received;

  const GroupOffersChanged({this.received});

  @override
  String toString() => 'GroupOffersChanged(received: ${received?.groupId})';
}

/// Files of [groupIds] arrived from another phone over Wi-Fi (#813) and
/// took their placeholders' place: the groups' pages show them now.
class FilesArrived extends SyncEvent {
  final Set<String> groupIds;

  const FilesArrived(this.groupIds);

  @override
  String toString() => 'FilesArrived($groupIds)';
}

/// A pairing handshake finished, on either side and any transport: this
/// device now trusts [deviceId] for [groupId]. Lets the invite sheet close
/// and the group's device list reload as soon as the other phone has joined.
class PeerPaired extends SyncEvent {
  final String deviceId;
  final String deviceName;
  final String groupId;

  /// The transport the handshake ran on: `"lan"` (QR code) or
  /// `"bluetooth"`. Over Bluetooth the data exchange follows on the same
  /// connection, so a UI must wait for it before closing.
  final String channel;

  const PeerPaired({
    required this.deviceId,
    required this.deviceName,
    required this.groupId,
    this.channel = 'lan',
  });

  @override
  String toString() =>
      'PeerPaired(device: $deviceId, group: $groupId, channel: $channel)';
}
