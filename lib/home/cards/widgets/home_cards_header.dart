import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:provider/provider.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import '../../../settings/pages/settings_page.dart';
import '../../../sync/settings_sync_badge.dart';
import '../../../settings/whats_new_status.dart';

class HomeCardsHeader extends StatelessWidget {
  final gen.AppLocalizations localizations;
  final ThemeData theme;

  const HomeCardsHeader({
    super.key,
    required this.localizations,
    required this.theme,
  });

  // Time slot for more expressive messages/icons
  String _getTimeSlot() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 8) return 'early_morning';
    if (h >= 8 && h < 12) return 'morning';
    if (h >= 12 && h < 14) return 'lunch';
    if (h >= 14 && h < 18) return 'afternoon';
    if (h >= 18 && h < 22) return 'evening';
    return 'night';
  }

  // Compact data holder for greeting UI
  static const _morning = 'morning';
  static const _earlyMorning = 'early_morning';
  static const _lunch = 'lunch';
  static const _afternoon = 'afternoon';
  static const _evening = 'evening';
  static const _night = 'night';

  _GreetingData _getGreetingData() {
    final slot = _getTimeSlot();
    final String message = switch (slot) {
      _earlyMorning || _morning => localizations.good_morning,
      _lunch || _afternoon => localizations.good_afternoon,
      _ => localizations.good_evening,
    };
    final IconData icon = switch (slot) {
      _earlyMorning => Icons.wb_twilight, // alba
      _morning => Icons.wb_sunny, // sole
      _lunch => Icons.lunch_dining, // pranzo
      _afternoon => Icons.wb_sunny_outlined, // pomeriggio
      _evening => Icons.wb_twilight, // tramonto
      _night => Icons.nights_stay_outlined, // notte
      _ => Icons.nights_stay_outlined,
    };
    return _GreetingData(message: message, icon: icon);
  }

  /// The gear: a primary dot while there's news not opened yet (after an
  /// update), an ochre one while sync has something to fix.
  Widget _settingsButton(BuildContext context, {required bool hasProblems}) {
    final theme = Theme.of(context);
    final localizations = gen.AppLocalizations.of(context);
    return Material(
      color: theme.colorScheme.raisedSurface,
      shape: const CircleBorder(),
      child: ValueListenableBuilder<bool>(
        valueListenable: WhatsNewStatus.unread,
        builder: (context, unread, _) => IconButton(
          icon: Badge(
            isLabelVisible: unread || hasProblems,
            smallSize: 8,
            backgroundColor: hasProblems
                ? theme.colorScheme.warning
                : theme.colorScheme.primary,
            child: Icon(
              Icons.settings_outlined,
              color: theme.colorScheme.onSurface,
            ),
          ),
          tooltip: [
            localizations.settings,
            if (hasProblems)
              '${localizations.sync_title}: ${localizations.sync_to_fix_title}',
            if (unread) localizations.whats_new_unread,
          ].join(', '),
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (ctx) => const SettingsPage()));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Saluto su due righe (saluto + nome), centrato verticalmente
        Expanded(
          child: Consumer<UserNameNotifier>(
            builder: (context, userNameNotifier, child) {
              final greetingData = _getGreetingData();
              final hasName = userNameNotifier.hasName;
              final name = hasName ? userNameNotifier.name : null;

              // Like the Groups page: small greeting over a large name.
              // At least 64 dp; taller with large text instead of clipping.
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greetingData.message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (name == null || name.isEmpty)
                          ? theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface,
                            )
                          : theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w400,
                              color: theme.colorScheme.onSurface,
                            ),
                    ),
                    if (name != null && name.isNotEmpty)
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),

        // Settings, with an ochre dot while sync has something to fix (the
        // header never changes shape: no sync button since 2.6, the shared
        // groups' circles breathe while they sync).
        Consumer<SyncOrchestrator?>(
          builder: (context, orchestrator, _) => orchestrator == null
              ? _settingsButton(context, hasProblems: false)
              : SyncProblemsBuilder(
                  orchestrator: orchestrator,
                  builder: (context, hasProblems) =>
                      _settingsButton(context, hasProblems: hasProblems),
                ),
        ),
      ],
    );
  }
}

class _GreetingData {
  final String message;
  final IconData icon;
  const _GreetingData({required this.message, required this.icon});
}
