import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'sync_settings_screen.dart';

/// Home pulled down (2.6): a sync now, with the phones on this Wi-Fi and
/// Google Drive (each when on), then a toast with how it went: synced,
/// nobody found, or what's to fix (View opens Synchronization). Home shows
/// no sync state otherwise, and with both off it can't be pulled.
Future<void> pullToSync(
  BuildContext context,
  SyncOrchestrator orchestrator, {
  @visibleForTesting Duration wait = const Duration(seconds: 6),
}) async {
  final gloc = gen.AppLocalizations.of(context);
  final lan = await orchestrator.isLanSyncEnabled();
  final cloudChannel = orchestrator.cloudChannel;
  final cloud = cloudChannel != null && await cloudChannel.isEnabled();
  if (!context.mounted) return;

  void openSettings() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SyncSettingsScreen(orchestrator: orchestrator),
    ),
  );

  // Home offers the pull only while a channel is on
  // (SyncOrchestrator.exchangeOn): nothing to say otherwise.
  if (!lan && !cloud) return;

  var exchanges = 0;
  final sub = orchestrator.events.listen((e) {
    if (e is SyncCompleted && e.result.channel != 'cloud') exchanges++;
  });
  try {
    if (lan) unawaited(orchestrator.triggerManualSync('lan'));
    final cloudRun = cloud
        ? orchestrator.syncCloudNow().then((_) {}, onError: (_) {})
        : Future<void>.value();
    // Wi-Fi exchanges answer as the phones do: give them a moment.
    await Future.wait([cloudRun, Future<void>.delayed(wait)]);
  } finally {
    await sub.cancel();
  }
  if (!context.mounted) return;

  final problems = orchestrator.problems.length;
  if (problems > 0) {
    AppToast.show(
      context,
      gloc.sync_pull_to_fix(problems),
      type: ToastType.error,
      actionLabel: gloc.groups_offer_view,
      onAction: openSettings,
    );
  } else if (exchanges > 0 || cloud) {
    AppToast.show(context, gloc.sync_pull_done, type: ToastType.success);
  } else {
    AppToast.show(context, gloc.sync_pull_nobody);
  }
}
