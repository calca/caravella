import 'dart:async';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';

import 'google_drive_api_client.dart';
import 'google_drive_auth_service.dart';

/// Real [CloudRelayChannel] implementation backed by Google Drive's
/// `appDataFolder`.
///
/// Only ever constructed when the app is built with
/// `--dart-define=ENABLE_GOOGLE_DRIVE_SYNC=true` — see
/// [GoogleDriveSyncFactory] (`google_drive_sync_factory.dart`) and
/// `lib/sync/sync_bootstrap.dart` in the app for the gating.
class GoogleDriveCloudChannel extends CloudRelayChannel
    implements CloudAccountChannel {
  static const _tag = 'sync.channel.cloud.drive';

  /// Default polling interval for periodic sync.
  static const Duration defaultPollInterval = Duration(minutes: 15);

  final GoogleDriveAuthService _auth;

  Timer? _pollTimer;

  /// [auth] is shared with the Drive backup ([GoogleDriveSyncFactory]
  /// hands both the same one): Google sign-in can only be initialized once.
  GoogleDriveCloudChannel({
    GoogleDriveAuthService? auth,
    String? iosClientId,
    String? serverClientId,
  }) : _auth =
           auth ??
           GoogleDriveAuthService(
             iosClientId: iosClientId,
             serverClientId: serverClientId,
           );

  @override
  String get channelName => 'cloud';

  /// The signed-in Google account's email, or `null` if not signed in.
  ///
  /// Shown in the UI so the user can see which account is linked (see
  /// `SyncSettingsScreen`'s cloud sync card).
  @override
  String? get signedInAccountEmail => _auth.currentUser?.email;

  /// Shows the Google sign-in UI. Returns `true` on success.
  @override
  Future<bool> signIn() async => (await _auth.signIn()) != null;

  /// Restores a previous sign-in session without showing any UI. Callers
  /// (e.g. the sync settings screen on load) should call this once cloud
  /// sync is known to be enabled, so the linked account shows up without
  /// forcing the user to sign in again every app launch.
  @override
  Future<bool> restoreSession() async => (await _auth.signInSilently()) != null;

  /// Signs out of the linked Google account.
  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> uploadShard(String deviceId, String jsonPayload) async {
    final client = await _auth.authenticatedClient();
    if (client == null) throw const CloudNotSignedInException();
    try {
      await GoogleDriveApiClient(client).uploadShard(deviceId, jsonPayload);
    } finally {
      client.close();
    }
  }

  @override
  Future<List<String>> downloadAllShards() async {
    final client = await _auth.authenticatedClient();
    if (client == null) throw const CloudNotSignedInException();
    try {
      return await GoogleDriveApiClient(client).downloadAllShards();
    } finally {
      client.close();
    }
  }

  // The groups' files (#813, phase 4): blobs next to the shards.

  @override
  bool get carriesFiles => true;

  @override
  Future<Map<String, DateTime>> listBlobs() =>
      _withApi((api) => api.listBlobs());

  @override
  Future<void> uploadBlob(String sha256, List<int> bytes) =>
      _withApi((api) => api.uploadBlob(sha256, bytes));

  @override
  Future<Uint8List?> downloadBlob(String sha256) =>
      _withApi((api) => api.downloadBlob(sha256));

  @override
  Future<void> deleteBlob(String sha256) =>
      _withApi((api) => api.deleteBlob(sha256));

  Future<T> _withApi<T>(
    Future<T> Function(GoogleDriveApiClient api) use,
  ) async {
    final client = await _auth.authenticatedClient();
    if (client == null) throw const CloudNotSignedInException();
    try {
      return await use(GoogleDriveApiClient(client));
    } finally {
      client.close();
    }
  }

  @override
  Future<void> start({required CloudSyncCycle cycle}) async {
    final enabled = await isEnabled();
    if (!enabled) {
      LoggerService.info('Cloud sync is disabled — skipping start', name: _tag);
      return;
    }

    _pollTimer?.cancel();

    void scheduleNext() {
      _pollTimer = Timer(defaultPollInterval, () async {
        try {
          await cycle();
        } catch (e, st) {
          LoggerService.error(
            'Periodic cloud sync failed',
            name: _tag,
            error: e,
            stackTrace: st,
          );
        } finally {
          // Reschedule only if stop() hasn't been called concurrently.
          if (_pollTimer != null) {
            scheduleNext();
          }
        }
      });
    }

    scheduleNext();
    LoggerService.info(
      'Cloud sync polling started (interval=${defaultPollInterval.inMinutes}min)',
      name: _tag,
    );
  }

  @override
  Future<void> stop() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    LoggerService.info('Cloud sync polling stopped', name: _tag);
  }
}
