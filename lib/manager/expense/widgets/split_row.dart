import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// How an expense is split, in words (#733).
abstract final class SplitText {
  /// "Luca", "Luca and Marco", "Luca, Marco and Sara".
  static String names(gen.AppLocalizations gloc, List<ExpenseParticipant> who) {
    final all = [for (final p in who) p.name];
    if (all.length < 2) return all.join();
    return gloc.split_names_and(
      all.sublist(0, all.length - 1).join(', '),
      all.last,
    );
  }

  /// The form's row: "Split among everyone", "For Luca and Marco" (up to
  /// three people), "Split among 4".
  static String row(
    gen.AppLocalizations gloc,
    List<ExpenseParticipant> among,
    List<ExpenseParticipant> participants,
  ) {
    if (among.length >= participants.length) return gloc.split_everyone;
    if (among.length <= 3) return gloc.split_for(names(gloc, among));
    return gloc.split_among_count(among.length);
  }

  /// After payer and category in the expense list: "for Luca", "for 4
  /// participants"; null when it is split among everyone.
  static String? list(
    gen.AppLocalizations gloc,
    ExpenseDetails expense,
    List<ExpenseParticipant> participants,
  ) {
    if (!expense.isSplitAmongSome(participants)) return null;
    final among = expense.splitAmong(participants);
    return gloc.split_for_lower(
      among.length <= 3
          ? names(gloc, among)
          : gloc.participant_count(among.length),
    );
  }
}

/// The expense form's "Split among everyone ›" row (canvas board B, #733):
/// a people icon, who the expense is split among and, when it is only some
/// of them, their avatars. Tapping it opens [SplitSheet].
class SplitRow extends StatelessWidget {
  final List<ExpenseParticipant> participants;

  /// Who it is split among (ids), null for everyone.
  final List<String>? sharedWith;
  final double? amount;
  final String currency;
  final ValueChanged<List<String>?> onChanged;
  final bool enabled;

  const SplitRow({
    super.key,
    required this.participants,
    required this.sharedWith,
    required this.amount,
    required this.currency,
    required this.onChanged,
    this.enabled = true,
  });

  List<ExpenseParticipant> get _among =>
      ExpenseDetails.splitOf(sharedWith, participants);

  @override
  Widget build(BuildContext context) {
    if (participants.length < 2) return const SizedBox.shrink();
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final among = _among;
    final some = among.length < participants.length;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Material(
        color: s.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled ? () => _open(context) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.groups_outlined, color: s.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      SplitText.row(gloc, among, participants),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (some)
                    for (final p in among.take(3))
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: ParticipantAvatar(
                          participant: p,
                          size: 24,
                          decorative: true,
                        ),
                      ),
                  Icon(Icons.chevron_right_rounded, color: s.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showAppBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SplitSheet(
        participants: participants,
        selected: {for (final p in _among) p.id},
        amount: amount,
        currency: currency,
      ),
    );
    if (picked == null) return;
    // Everyone: as before 2.6, nothing stored.
    onChanged(picked.length >= participants.length ? null : picked);
  }
}

/// Who an expense is split among: a box per person with their share, and
/// "Everyone". Returns the ids chosen (at least one) on Done.
class SplitSheet extends StatefulWidget {
  final List<ExpenseParticipant> participants;
  final Set<String> selected;
  final double? amount;
  final String currency;

  const SplitSheet({
    super.key,
    required this.participants,
    required this.selected,
    required this.amount,
    required this.currency,
  });

  @override
  State<SplitSheet> createState() => _SplitSheetState();
}

class _SplitSheetState extends State<SplitSheet> {
  late final Set<String> _ids = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final people = widget.participants;
    final amount = widget.amount;
    final all = _ids.length == people.length;
    final share = amount == null || amount <= 0 || _ids.isEmpty
        ? null
        : CurrencyDisplay.formatLocalizedText(
            amount / _ids.length,
            widget.currency,
            locale,
          );
    return CaravellaBottomSheetScaffold(
      title: gloc.split_title,
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckboxListTile(
            value: all,
            onChanged: (_) => setState(() {
              _ids
                ..clear()
                ..addAll(all ? const [] : [for (final p in people) p.id]);
            }),
            title: Text(gloc.split_all, style: theme.textTheme.titleSmall),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          const Divider(height: 1),
          for (final p in people)
            CheckboxListTile(
              value: _ids.contains(p.id),
              onChanged: (on) => setState(() {
                on == true ? _ids.add(p.id) : _ids.remove(p.id);
              }),
              secondary: _ids.contains(p.id) && share != null
                  ? Text(share, style: theme.textTheme.bodyMedium)
                  : null,
              title: Row(
                children: [
                  ParticipantAvatar(participant: p, size: 28, decorative: true),
                  const SizedBox(width: 10),
                  Flexible(child: Text(p.name)),
                ],
              ),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _ids.isEmpty
                ? null
                : () => Navigator.of(context).pop([
                    for (final p in people)
                      if (_ids.contains(p.id)) p.id,
                  ]),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(gloc.done),
          ),
        ],
      ),
    );
  }
}
