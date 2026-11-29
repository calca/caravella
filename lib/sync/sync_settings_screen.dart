import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../manager/group/pages/expense_group_sync_page.dart';
import 'bluetooth_sync_factory.dart';
import 'join_flow.dart';
import 'multi_device_sync_page.dart';
import 'sync_history_page.dart';
import 'sync_problem_tile.dart';
import 'widgets/paired_devices_list.dart';

/// Settings › Synchronization, one page (2.6, #812):
///
/// - **To fix** ([SyncOrchestrator.problems], the ochre dot), when there is
///   something: which group and device, why and what to do;
/// - **With other people**: the paired devices ([PairedDevicesList], with
///   the groups each shares), **Invite a device** (pick a group, then its
///   sync page) and **Join a group** ([openJoinGroup]), and the two privacy
///   switches under "Groups are exchanged over": Wi-Fi (automatic, same
///   network) and Bluetooth (only while inviting or joining; missing from
///   builds without it). With both off this phone is invisible to others
///   and receives nothing;
/// - **Your devices**: Google Drive, a row opening its own page
///   ([MultiDeviceSyncPage]), only in builds with it;
/// - the history, across all channels.
///
/// Before 2.6 this was three pages: this one routing to "Sync with
/// others" and "Sync devices".
class SyncSettingsScreen extends StatefulWidget {
  final SyncOrchestrator orchestrator;

  const SyncSettingsScreen({super.key, required this.orchestrator});

  @override
  State<SyncSettingsScreen> createState() => _SyncSettingsScreenState();
}

class _SyncSettingsScreenState extends State<SyncSettingsScreen> {
  SyncOrchestrator get orchestrator => widget.orchestrator;
  StreamSubscription<SyncEvent>? _events;
  List<SyncProblem> _problems = const [];
  SyncNames _names = const SyncNames();

  /// Whether there's anything in the history yet: until then its row is
  /// greyed out, saying so.
  bool? _hasHistory;

  bool _loading = true;
  bool _wifi = false;
  bool _wifiBusy = false;
  bool _btOn = false;
  bool _hasDevices = false;

  bool get _bluetooth => BluetoothSyncFactory.isEnabled;

  @override
  void initState() {
    super.initState();
    _refresh();
    _loadSwitches();
    _events = orchestrator.events.listen((_) => _refresh());
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final problems = orchestrator.problems;
    final names = await SyncNames.load(
      orchestrator,
      problems.map((p) => p.groupId).whereType<String>(),
    );
    final history = await orchestrator.getHistory(limit: 1);
    if (!mounted) return;
    setState(() {
      _problems = problems;
      _names = names;
      _hasHistory = history.isNotEmpty;
    });
  }

  Future<void> _loadSwitches() async {
    final wifi = await orchestrator.isLanSyncEnabled();
    final bt = await BluetoothSyncFactory.isUserEnabled();
    final devices = await orchestrator.getPairedDevices();
    if (!mounted) return;
    setState(() {
      _wifi = wifi;
      _btOn = bt;
      _hasDevices = devices.isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _setWifi(bool value) async {
    setState(() => _wifiBusy = true);
    await orchestrator.setLanSyncEnabled(value);
    LoggerService.info(
      'Local sync ${value ? 'enabled' : 'disabled'} by user',
      name: 'settings',
    );
    if (mounted) {
      setState(() {
        _wifi = value;
        _wifiBusy = false;
      });
    }
  }

  Future<void> _setBluetooth(bool value) async {
    await BluetoothSyncFactory.setUserEnabled(value);
    if (mounted) setState(() => _btOn = value);
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  /// Invite a device: which group, then that group's sync page (sharing
  /// grants one group, so it starts from there).
  Future<void> _invite() async {
    final loc = gen.AppLocalizations.of(context);
    final groups = await ExpenseGroupStorageV2.getActiveGroups();
    if (!mounted || groups.isEmpty) return;
    final group = groups.length == 1
        ? groups.single
        : await showSelectionBottomSheet<ExpenseGroup>(
            context: context,
            items: groups,
            selected: null,
            itemLabel: (g) => g.title,
            sheetTitle: loc.sync_invite_pick_group,
          );
    if (group == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ExpenseGroupSyncPage(trip: group)),
    );
    await _loadSwitches();
  }

  Future<void> _join() async {
    await openJoinGroup(context, orchestrator);
    await _loadSwitches();
  }

  @override
  Widget build(BuildContext context) {
    final loc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hint = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: loc.settings,
        title: loc.sync_title,
        children: [
          if (_problems.isNotEmpty)
            SettingsGroup(
              label: loc.sync_to_fix_title,
              children: [
                for (final p in _problems)
                  SyncProblemTile(
                    problem: p,
                    names: _names,
                    // Drive's problems are fixed on its page; a device's
                    // here, from its row below.
                    onTap:
                        p.reason == SyncProblemReason.cloudUnreachable &&
                            orchestrator.isCloudEnabled
                        ? () => _push(
                            MultiDeviceSyncPage(orchestrator: orchestrator),
                          )
                        : null,
                  ),
              ],
            ),

          // With other people: devices, invite / join, the two switches.
          SettingsGroup(
            label: loc.sync_people_title,
            children: [
              if (_hasDevices)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: PairedDevicesList(orchestrator: orchestrator),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _invite,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(
                          loc.sync_invite_button,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    if (canJoinGroup) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _join,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(
                            loc.sync_join_button,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _hasDevices
                  ? '${loc.sync_device_forget_hint} ${loc.sync_share_from_group_hint}'
                  : loc.sync_share_from_group_hint,
              style: hint,
            ),
          ),
          SettingsGroup(
            label: loc.sync_channels_label,
            children: [
              SettingsTile(
                icon: _wifi ? Icons.wifi : Icons.wifi_off,
                title: loc.sync_channel_wifi,
                subtitle: loc.sync_wifi_switch_desc,
                switchValue: _wifi,
                onSwitch: _loading || _wifiBusy ? null : _setWifi,
                trailing: _wifiBusy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
              ),
              if (_bluetooth)
                SettingsTile(
                  icon: _btOn ? Icons.bluetooth : Icons.bluetooth_disabled,
                  title: loc.sync_channel_bluetooth,
                  subtitle: loc.sync_bt_switch_desc,
                  switchValue: _btOn,
                  onSwitch: _loading ? null : _setBluetooth,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _bluetooth
                  ? loc.sync_privacy_footer
                  : loc.sync_privacy_footer_wifi,
              style: hint,
            ),
          ),

          // Your devices: only built into the app with
          // --dart-define=ENABLE_GOOGLE_DRIVE_SYNC=true (docs/
          // GOOGLE_DRIVE_SYNC_SETUP.md); its own page, as before.
          if (orchestrator.isCloudEnabled)
            SettingsGroup(
              label: loc.sync_own_devices_title,
              children: [
                SettingsTile(
                  icon: Icons.devices_outlined,
                  title: loc.sync_cloud_title,
                  subtitle: loc.sync_multidevice_description,
                  onTap: () =>
                      _push(MultiDeviceSyncPage(orchestrator: orchestrator)),
                ),
              ],
            ),

          SettingsGroup(
            children: [
              SettingsTile(
                icon: Icons.history,
                title: loc.sync_history_title,
                subtitle: _hasHistory == false ? loc.sync_history_empty : null,
                enabled: _hasHistory ?? false,
                onTap: () => _push(SyncHistoryPage(orchestrator: orchestrator)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
