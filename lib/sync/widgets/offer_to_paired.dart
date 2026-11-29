import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// In the Invite sheet, above the QR code: the paired devices that don't
/// have this group yet, each with **Share** (#808). The other phone gets a
/// request ([SyncOrchestrator.offerGroup]) and accepts or declines it; the
/// row says how it went. Nothing when there's no such device.
class OfferToPairedDevices extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final String groupId;

  const OfferToPairedDevices({
    super.key,
    required this.orchestrator,
    required this.groupId,
  });

  @override
  State<OfferToPairedDevices> createState() => _OfferToPairedDevicesState();
}

class _OfferToPairedDevicesState extends State<OfferToPairedDevices> {
  List<PairedDevice> _devices = const [];
  final Map<String, GroupOfferResult> _results = {};
  final Set<String> _sending = {};
  StreamSubscription<SyncEvent>? _events;

  @override
  void initState() {
    super.initState();
    _load();
    _events = widget.orchestrator.events.listen((e) {
      if (e is GroupOffersChanged || e is PeerPaired) _load();
    });
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await widget.orchestrator.getPairedDevices();
    final granted = {
      for (final d in await widget.orchestrator.getPairedDevicesForGroup(
        widget.groupId,
      ))
        d.deviceId,
    };
    if (!mounted) return;
    setState(() {
      _devices = [
        for (final d in all)
          if (!granted.contains(d.deviceId)) d,
      ];
    });
  }

  Future<void> _share(PairedDevice device) async {
    final group = await ExpenseGroupStorageV2.getTripById(widget.groupId);
    if (group == null || !mounted) return;
    setState(() => _sending.add(device.deviceId));
    final result = await widget.orchestrator.offerGroup(device.deviceId, group);
    if (!mounted) return;
    setState(() {
      _sending.remove(device.deviceId);
      _results[device.deviceId] = result;
    });
  }

  String? _status(gen.AppLocalizations loc, PairedDevice device) {
    switch (widget.orchestrator.sentOfferState(
      device.deviceId,
      widget.groupId,
    )) {
      case GroupOfferState.pending:
        return loc.sync_offer_pending;
      case GroupOfferState.declined:
        return loc.sync_offer_declined;
      case null:
        break;
    }
    return switch (_results[device.deviceId]) {
      GroupOfferResult.unreachable => loc.sync_offer_unreachable,
      GroupOfferResult.unsupported => loc.sync_offer_unsupported,
      GroupOfferResult.refused => loc.sync_offer_refused,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_devices.isEmpty) return const SizedBox.shrink();
    final loc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsLabel(loc.sync_offer_section),
        DecoratedBox(
          decoration: BoxDecoration(
            color: s.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              for (var i = 0; i < _devices.length; i++) ...[
                if (i > 0) Divider(height: 1, color: s.outlineVariant),
                _row(context, loc, _devices[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          loc.sync_offer_hint,
          style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    gen.AppLocalizations loc,
    PairedDevice device,
  ) {
    final theme = Theme.of(context);
    final status = _status(loc, device);
    final pending =
        widget.orchestrator.sentOfferState(device.deviceId, widget.groupId) ==
        GroupOfferState.pending;
    final sending = _sending.contains(device.deviceId);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.deviceName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (status != null)
                  Text(
                    status,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (sending)
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (!pending)
            FilledButton(
              onPressed: () => _share(device),
              child: Text(loc.sync_offer_share),
            ),
        ],
      ),
    );
  }
}
