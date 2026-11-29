import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shared "overall sync health" polling behind both [SettingsSyncBadge] and
/// [SyncStatusIcon]:
/// - [anyChannelEnabled]: at least one sync channel (LAN, Bluetooth, cloud)
///   is turned on
/// - [hasError]: something in sync is still to fix
///   ([SyncOrchestrator.problems]: a group a device sent that isn't shared
///   with it, a device no longer paired, …)
///
/// Read on load and again on each [SyncOrchestrator.events]: the problems
/// list is what Settings → Sync shows under "To fix", so the dot and the
/// list always agree.
mixin _SyncStatusMixin<T extends StatefulWidget> on State<T> {
  SyncOrchestrator get orchestrator;

  StreamSubscription<SyncEvent>? _eventSub;
  bool anyChannelEnabled = false;
  bool hasError = false;
  bool syncing = false;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    _eventSub = orchestrator.events.listen(_onEvent);
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final lan = await orchestrator.isLanSyncEnabled();
    final cloudChannel = orchestrator.cloudChannel;
    final cloud = cloudChannel != null && await cloudChannel.isEnabled();

    if (mounted) {
      setState(() {
        // Bluetooth is manual (only while an invite or join is open): nothing
        // runs on its own to report.
        anyChannelEnabled = lan || cloud;
        hasError = orchestrator.problems.isNotEmpty;
        loaded = true;
      });
    }
  }

  void _onEvent(SyncEvent event) {
    if (!mounted) return;
    setState(() {
      if (event is SyncStarted) syncing = true;
      if (event is SyncFailed || event is SyncCompleted) syncing = false;
      // A peer out of reach is normal for device-to-device sync: never one.
      hasError = orchestrator.problems.isNotEmpty;
    });
  }
}

/// Small colored dot overlaid on [child] summarizing overall sync health at
/// a glance, without a dedicated history button/row taking up space:
/// - green: at least one sync channel is enabled and the last sync had no
///   errors
/// - ochre: the last sync attempt failed, to draw the user's attention
/// - no dot at all: no sync channel is enabled — nothing to report
///
/// Wrap the icon glyph itself (e.g. the `Icon` passed to `IconButton.icon`),
/// not the surrounding button/tap-target — otherwise the dot anchors to the
/// larger tap-target's corner and ends up floating away from the icon.
///
/// Tapping the wrapped widget behaves exactly as it did before (opening
/// Settings, navigating to the Sync page, ...); sync history remains
/// reachable from Settings → Sync.
class SettingsSyncBadge extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final Widget child;

  const SettingsSyncBadge({
    super.key,
    required this.orchestrator,
    required this.child,
  });

  @override
  State<SettingsSyncBadge> createState() => _SettingsSyncBadgeState();
}

class _SettingsSyncBadgeState extends State<SettingsSyncBadge>
    with _SyncStatusMixin {
  @override
  SyncOrchestrator get orchestrator => widget.orchestrator;

  @override
  Widget build(BuildContext context) {
    if (!loaded || !anyChannelEnabled) return widget.child;

    final colorScheme = Theme.of(context).colorScheme;
    final ringColor = colorScheme.outlineVariant;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ringColor),
          ),
          child: widget.child,
        ),
        // Alignment(cos45°, sin45°) lands the dot's center exactly on the
        // ring's edge, whatever the wrapped icon's actual size — unlike a
        // fixed pixel offset from the (square) bounding box's corner, which
        // sits past the circle and leaves a gap.
        Positioned.fill(
          child: Align(
            alignment: const Alignment(0.9071, 0.9071),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasError ? colorScheme.warning : colorScheme.success,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// An [Icon] tinted to summarize overall sync health, in place of the
/// neutral [defaultColor] when at least one sync channel is enabled:
/// green when the last sync had no errors, ochre when it failed or a sync
/// is still pending. See [_SyncStatusMixin] for how that state is tracked.
class SyncStatusIcon extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final IconData icon;
  final double? size;
  final Color? defaultColor;

  const SyncStatusIcon({
    super.key,
    required this.orchestrator,
    required this.icon,
    this.size,
    this.defaultColor,
  });

  @override
  State<SyncStatusIcon> createState() => _SyncStatusIconState();
}

class _SyncStatusIconState extends State<SyncStatusIcon> with _SyncStatusMixin {
  @override
  SyncOrchestrator get orchestrator => widget.orchestrator;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = loaded && anyChannelEnabled
        ? (hasError ? colorScheme.warning : colorScheme.success)
        : widget.defaultColor;
    return Icon(widget.icon, size: widget.size, color: color);
  }
}

/// Builds with whether sync has something to fix
/// ([SyncOrchestrator.problems], the ochre dot): Home's settings gear shows
/// it as an ochre dot, always in the same place, so the header doesn't move.
/// Since 2.6 Home has no sync button of its own: while an exchange runs,
/// the shared groups' circles breathe instead ([GroupSyncBadge]).
class SyncProblemsBuilder extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final Widget Function(BuildContext context, bool hasProblems) builder;

  const SyncProblemsBuilder({
    super.key,
    required this.orchestrator,
    required this.builder,
  });

  @override
  State<SyncProblemsBuilder> createState() => _SyncProblemsBuilderState();
}

class _SyncProblemsBuilderState extends State<SyncProblemsBuilder>
    with _SyncStatusMixin {
  @override
  SyncOrchestrator get orchestrator => widget.orchestrator;

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, loaded && anyChannelEnabled && hasError);
}
