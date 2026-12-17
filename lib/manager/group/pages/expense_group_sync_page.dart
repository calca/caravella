import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:provider/provider.dart';

import '../../../sync/bluetooth_sync_factory.dart';
import '../../../sync/invite_sheet.dart';
import '../../../sync/sync_settings_screen.dart';
import '../../../sync/sync_history_page.dart';
import '../../../sync/widgets/paired_devices_list.dart';

import 'package:io_caravella_egm/sync/sync_channels_label.dart';

/// Per-group sync settings sub-page, reached from [GroupSettingsPage].
///
/// Sharing this group needs a way to reach the other phone: Wi-Fi or
/// Bluetooth allowed (the switches on the Synchronization page). With both
/// off the switch is locked off, with **Turn on Wi-Fi sync** right here and
/// **More options** (that page); once sharing is on, the page has a single
/// "Invite a device" button opening [InviteSheet] (QR code and Bluetooth at
/// once), scoped to this group, above the devices it's shared with.
class ExpenseGroupSyncPage extends StatefulWidget {
  final ExpenseGroup trip;

  const ExpenseGroupSyncPage({super.key, required this.trip});

  @override
  State<ExpenseGroupSyncPage> createState() => _ExpenseGroupSyncPageState();
}

class _ExpenseGroupSyncPageState extends State<ExpenseGroupSyncPage> {
  late ExpenseGroup _currentTrip;
  bool _changed = false;

  bool _lanAvailable = false;
  bool _btAvailable = false;
  bool _checkingChannels = true;
  bool? _hasHistory;
  int _deviceCount = 0;
  SyncOrchestrator? _lastCheckedOrchestrator;

  @override
  void initState() {
    super.initState();
    _currentTrip = widget.trip;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final orchestrator = Provider.of<SyncOrchestrator?>(context, listen: false);
    _ensureChannelsChecked(orchestrator);
  }

  Future<void> _ensureChannelsChecked(SyncOrchestrator? orchestrator) async {
    if (orchestrator == null ||
        identical(orchestrator, _lastCheckedOrchestrator)) {
      return;
    }
    _lastCheckedOrchestrator = orchestrator;

    final lan = await orchestrator.isLanSyncEnabled();
    final history = await orchestrator.getHistory(
      limit: 1,
      groupId: _currentTrip.id,
    );
    final bt =
        BluetoothSyncFactory.isEnabled &&
        await BluetoothSyncFactory.isUserEnabled();

    if (mounted) {
      setState(() {
        _lanAvailable = lan;
        _btAvailable = bt;
        _checkingChannels = false;
        _hasHistory = history.isNotEmpty;
      });
    }
  }

  // Sharing can only ever be truly active while Wi-Fi or Bluetooth is
  // allowed in the privacy switches — without one, a group's stored
  // `syncEnabled` flag is just a dormant preference, so the switch must
  // neither display nor be toggleable as if it were live.
  bool _canToggleSync(SyncOrchestrator? orchestrator, bool canToggleOn) =>
      orchestrator != null && canToggleOn;

  Future<void> _handleSyncToggle(bool enabled) async {
    final groupNotifier = Provider.of<ExpenseGroupNotifier>(
      context,
      listen: false,
    );
    await groupNotifier.updateGroupMetadata(
      _currentTrip.copyWith(syncEnabled: enabled),
    );

    if (!mounted) return;

    setState(() {
      _currentTrip = _currentTrip.copyWith(syncEnabled: enabled);
      _changed = true;
    });
  }

  /// The group as stored now (its `syncEnabled` may have changed: #895).
  Future<void> _reload() async {
    final group = await ExpenseGroupStorageV2.getTripById(_currentTrip.id);
    if (!mounted || group == null) return;
    if (group.syncEnabled != _currentTrip.syncEnabled) _changed = true;
    setState(() => _currentTrip = group);
  }

  Future<void> _openChannelSettings(SyncOrchestrator orchestrator) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SyncSettingsScreen(orchestrator: orchestrator),
      ),
    );
    // Back from the switches: read them again.
    _lastCheckedOrchestrator = null;
    await _ensureChannelsChecked(orchestrator);
  }

  /// Wi-Fi sync on from here, without leaving the page (2.6; before, a
  /// button sent the user to the settings).
  Future<void> _turnOnWifi(SyncOrchestrator orchestrator) async {
    await orchestrator.setLanSyncEnabled(true);
    LoggerService.info('Local sync enabled from a group', name: 'settings');
    _lastCheckedOrchestrator = null;
    await _ensureChannelsChecked(orchestrator);
  }

  void _invite(BuildContext context, SyncOrchestrator orchestrator) {
    showAppBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => InviteSheet(
        orchestrator: orchestrator,
        groupId: _currentTrip.id,
        groupTitle: _currentTrip.title,
        wifiEnabled: _lanAvailable,
        bluetooth: BluetoothSyncFactory.createChannel(orchestrator),
        bluetoothEnabled: _btAvailable,
        onTurnOnBluetooth: () async {
          await BluetoothSyncFactory.setUserEnabled(true);
          if (mounted) setState(() => _btAvailable = true);
        },
      ),
    );
  }

  void _openHistory(BuildContext context, SyncOrchestrator orchestrator) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SyncHistoryPage(
          orchestrator: orchestrator,
          groupId: _currentTrip.id,
          groupTitle: _currentTrip.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final orchestrator = context.watch<SyncOrchestrator?>();

    final channelsAvailable = _lanAvailable || _btAvailable;
    final canToggleOn =
        orchestrator != null && !_checkingChannels && channelsAvailable;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.of(context).pop(_changed);
      },
      child: AppSystemUI.edgeToEdge(
        child: SettingsScaffold(
          eyebrow: _currentTrip.title,
          title: gloc.sync_title,
          description: syncChannelsLabel(gloc),
          children: [
            if (orchestrator != null &&
                !_checkingChannels &&
                !channelsAvailable)
              _ChannelsOffCard(
                onTurnOnWifi: () => _turnOnWifi(orchestrator),
                onMoreOptions: () => _openChannelSettings(orchestrator),
              ),
            SettingsGroup(
              children: [
                SettingsTile(
                  icon: Icons.sync_outlined,
                  title: gloc.sync_group_enable,
                  subtitle: gloc.sync_group_enable_desc,
                  switchValue: _currentTrip.syncEnabled && canToggleOn,
                  onSwitch: !_canToggleSync(orchestrator, canToggleOn)
                      ? null
                      : (value) => _handleSyncToggle(value),
                ),
              ],
            ),
            if (orchestrator != null &&
                _currentTrip.syncEnabled &&
                canToggleOn) ...[
              SettingsGroup(
                label: gloc.sync_shared_with,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: PairedDevicesList(
                      orchestrator: orchestrator,
                      groupId: _currentTrip.id,
                      groupTitle: _currentTrip.title,
                      onLoaded: (count) {
                        // The last device taken off: the group is local
                        // again (#895), the switch shows it.
                        if (count == 0 && _deviceCount > 0) _reload();
                        if (mounted && count != _deviceCount) {
                          setState(() => _deviceCount = count);
                        }
                      },
                      emptyBuilder: (context) => _SharedWithNobody(
                        hint: _btAvailable
                            ? gloc.sync_invite_button_desc
                            : gloc.sync_invite_button_desc_wifi,
                        onInvite: () => _invite(context, orchestrator),
                      ),
                      trailing: _InviteAnotherRow(
                        onTap: () => _invite(context, orchestrator),
                      ),
                    ),
                  ),
                ],
              ),
              if (_deviceCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(
                    gloc.sync_device_tap_hint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
            if (orchestrator != null)
              SettingsGroup(
                children: [
                  SettingsTile(
                    icon: Icons.history,
                    title: gloc.sync_history_title,
                    subtitle: _hasHistory == false
                        ? gloc.sync_history_empty
                        : null,
                    enabled: _hasHistory ?? false,
                    onTap: () => _openHistory(context, orchestrator),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// "Shared with" with no device yet: what sharing is for, and Invite.
class _SharedWithNobody extends StatelessWidget {
  final String hint;
  final VoidCallback onInvite;

  const _SharedWithNobody({required this.hint, required this.onInvite});

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // This phone, a dashed link and an empty place for the other.
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.primaryContainer,
                  ),
                  child: Icon(Icons.smartphone, color: s.onPrimaryContainer),
                ),
                const SizedBox(width: AppSpacing.xs),
                ...List.generate(
                  3,
                  (_) => Container(
                    width: 5,
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: s.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.surfaceContainerHighest,
                    border: Border.all(color: s.outlineVariant, width: 2),
                  ),
                  child: Icon(Icons.add, color: s.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            gloc.sync_shared_empty_title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            gloc.sync_shared_empty_body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: s.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onInvite,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(gloc.sync_invite_button),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: s.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The last row of "Shared with": invite one more device.
class _InviteAnotherRow extends StatelessWidget {
  final VoidCallback onTap;

  const _InviteAnotherRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: gloc.sync_invite_another,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: s.primaryContainer,
                ),
                child: Icon(Icons.add, color: s.onPrimaryContainer),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  gloc.sync_invite_another,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: s.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// With Wi-Fi and Bluetooth sync both off, first on the page (above the
/// locked switch): what sharing the group is for (the page already names
/// the group), **Turn on Wi-Fi sync** full width right here and **More
/// options** (the Synchronization page) under it. Gone once a channel is on.
class _ChannelsOffCard extends StatelessWidget {
  final VoidCallback onTurnOnWifi;
  final VoidCallback onMoreOptions;

  const _ChannelsOffCard({
    required this.onTurnOnWifi,
    required this.onMoreOptions,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: s.raisedSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            gloc.sync_share_card_title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            gloc.sync_group_share_card_body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: s.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onTurnOnWifi,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.wifi_rounded),
            label: Text(gloc.sync_turn_on_wifi),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: onMoreOptions,
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text(gloc.sync_more_options),
          ),
        ],
      ),
    );
  }
}
