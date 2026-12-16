import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

/// A single "who did this" line: e.g. "Added by Mario".
class AuthorshipLine {
  final IconData icon;
  final String label;
  final String name;

  /// Who it was, for the phone it was done on.
  final ExpenseAuthor? author;

  const AuthorshipLine({
    required this.icon,
    required this.label,
    required this.name,
    this.author,
  });
}

/// Decides which authorship lines to show for [expense].
///
/// - Both `null` when there's nothing usable to display (no line at all).
/// - Only "added by" when the expense was never edited by anyone else, or
///   the edit came from the same device/user that created it.
/// - Only "edited by" when `createdBy` has no display name (e.g. a legacy
///   expense from before this feature existed) — no fabricated authorship.
/// - Both when creation and last edit differ.
List<AuthorshipLine> buildAuthorshipLines({
  required ExpenseDetails expense,
  required String addedByLabel,
  required String editedByLabel,
}) {
  final createdBy = expense.createdBy;
  final updatedBy = expense.updatedBy;
  final sameAuthor = createdBy != null && createdBy == updatedBy;

  final lines = <AuthorshipLine>[];

  final createdName = createdBy?.displayName;
  if (createdName != null) {
    lines.add(
      AuthorshipLine(
        icon: Icons.person_add_alt_outlined,
        label: addedByLabel,
        name: createdName,
        author: createdBy,
      ),
    );
  }

  final updatedName = updatedBy?.displayName;
  if (updatedName != null && !sameAuthor) {
    lines.add(
      AuthorshipLine(
        icon: Icons.edit_outlined,
        label: editedByLabel,
        name: updatedName,
        author: updatedBy,
      ),
    );
  }

  return lines;
}

/// Shows who created/last edited [expense] — but only once it's confirmed
/// the group actually has another paired device (checked via
/// [orchestrator]), so a solo user never sees "Added by" themselves.
class ExpenseAuthorshipInfo extends StatefulWidget {
  final SyncOrchestrator orchestrator;
  final ExpenseGroup group;
  final ExpenseDetails expense;

  const ExpenseAuthorshipInfo({
    super.key,
    required this.orchestrator,
    required this.group,
    required this.expense,
  });

  @override
  State<ExpenseAuthorshipInfo> createState() => _ExpenseAuthorshipInfoState();
}

class _ExpenseAuthorshipInfoState extends State<ExpenseAuthorshipInfo> {
  late Future<List<PairedDevice>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.orchestrator.getPairedDevicesForGroup(widget.group.id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PairedDevice>>(
      future: _future,
      builder: (context, snapshot) {
        final devices = snapshot.data;
        if (devices == null || devices.isEmpty) {
          return const SizedBox.shrink();
        }

        final gloc = gen.AppLocalizations.of(context);
        final lines = buildAuthorshipLines(
          expense: widget.expense,
          addedByLabel: gloc.added_by,
          editedByLabel: gloc.edited_by,
        );
        if (lines.isEmpty) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final s = theme.colorScheme;
        final me = DeviceIdentity.isInitialized
            ? DeviceIdentity.instance.deviceId
            : null;

        // A small card, at the form's own margins: who, and on which phone
        // ("on SM-S931B", "on this phone") — the name alone didn't say it
        // was the other phone (found on the phones, 2026-12-09).
        return Container(
          margin: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: s.raisedSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                Builder(
                  builder: (context) {
                    final author = line.author;
                    final mine = author != null && author.deviceId == me;
                    final where = mine
                        ? gloc.authorship_this_phone
                        : switch (author?.deviceName) {
                            final d? when d.isNotEmpty =>
                              gloc.authorship_on_phone(d),
                            _ => null,
                          };
                    return MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              line.icon,
                              size: 20,
                              color: s.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${line.label} '
                                    '${mine ? gloc.authorship_you : line.name}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (where != null)
                                    Text(
                                      where,
                                      style: AppTextStyles.subtle(context),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
