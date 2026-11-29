import 'package:caravella_core/caravella_core.dart';
import 'package:material_ui/material_ui.dart';

import 'bluetooth_sync_factory.dart';
import 'join_group_page.dart';

/// Whether this build can join a group at all: the camera for a QR code,
/// or Bluetooth.
bool get canJoinGroup =>
    GmsIntegrations.instance.supportsQrScanning ||
    BluetoothSyncFactory.isEnabled;

/// Opens "Join a group" ([JoinGroupPage]) with the current Wi-Fi and
/// Bluetooth switches, each of which it can turn on. Shared by the
/// Synchronization page and the Groups page's + sheet.
Future<void> openJoinGroup(
  BuildContext context,
  SyncOrchestrator orchestrator,
) async {
  final wifi = await orchestrator.isLanSyncEnabled();
  final bluetooth = await BluetoothSyncFactory.isUserEnabled();
  if (!context.mounted) return;
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => JoinGroupPage(
        orchestrator: orchestrator,
        wifiEnabled: wifi,
        onTurnOnWifi: () => orchestrator.setLanSyncEnabled(true),
        bluetooth: BluetoothSyncFactory.createChannel(orchestrator),
        bluetoothEnabled: bluetooth,
        onTurnOnBluetooth: () => BluetoothSyncFactory.setUserEnabled(true),
      ),
    ),
  );
}
