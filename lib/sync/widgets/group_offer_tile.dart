import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// On the Groups page, first in the grid: a group a paired device offered
/// to share with this phone (#808), "Waiting", with **Decline** and
/// **Accept**. Accepting tells that phone, which brings the group with an
/// exchange (then the usual "… shared “Ski” with you"); it stays here
/// until answered.
class GroupOfferTile extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final GroupOffer offer;

  const GroupOfferTile({
    super.key,
    required this.orchestrator,
    required this.offer,
  });

  @override
  State<GroupOfferTile> createState() => _GroupOfferTileState();
}

class _GroupOfferTileState extends State<GroupOfferTile> {
  bool _busy = false;

  String _from(gen.AppLocalizations loc) {
    final name = widget.offer.deviceName;
    return name == null || name.isEmpty ? loc.sync_unknown_device : name;
  }

  Future<void> _accept() async {
    final loc = gen.AppLocalizations.of(context);
    setState(() => _busy = true);
    final result = await widget.orchestrator.acceptGroupOffer(widget.offer);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result != GroupOfferResult.delivered) {
      AppToast.show(
        context,
        loc.groups_offer_accept_failed(_from(loc)),
        type: ToastType.error,
      );
    }
  }

  Future<void> _decline() async {
    setState(() => _busy = true);
    await widget.orchestrator.declineGroupOffer(widget.offer);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final loc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Semantics(
      container: true,
      label: loc.sync_offer_received(_from(loc), widget.offer.groupTitle),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: s.raisedSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: s.primary, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                loc.groups_offer_waiting.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: s.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              widget.offer.groupTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              loc.groups_offer_from(_from(loc)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: s.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            if (_busy)
              const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _decline,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Text(
                        loc.groups_offer_decline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: FilledButton(
                      onPressed: _accept,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Text(
                        loc.groups_offer_accept,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
