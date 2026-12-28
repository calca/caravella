import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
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

  /// Who paid [expense], who paid the most first, and their names in the
  /// group's order as the list has them; null when it is one person.
  static (List<ExpenseParticipant>, String)? severalPayers(
    gen.AppLocalizations gloc,
    ExpenseDetails expense,
    List<ExpenseParticipant> participants,
  ) {
    final who = expense.payersAmong(participants);
    if (who.length < 2) return null;
    final cents = expense.paidCents(participants);
    int paid(ExpenseParticipant p) => (cents[p.id] ?? 0).abs();
    final sorted = [...who]
      ..sort((a, b) {
        final byPaid = paid(b).compareTo(paid(a));
        return byPaid != 0 ? byPaid : who.indexOf(a).compareTo(who.indexOf(b));
      });
    return (sorted, names(gloc, who));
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

  /// "Split by shares" (#878).
  static String mode(gen.AppLocalizations gloc, SplitMode mode) =>
      switch (mode) {
        SplitMode.shares => gloc.split_by_shares,
        SplitMode.percent => gloc.split_by_percent,
        SplitMode.amounts => gloc.split_by_amounts,
      };

  /// "by shares", after something else.
  static String modeLower(gen.AppLocalizations gloc, SplitMode mode) =>
      switch (mode) {
        SplitMode.shares => gloc.split_by_shares_lower,
        SplitMode.percent => gloc.split_by_percent_lower,
        SplitMode.amounts => gloc.split_by_amounts_lower,
      };

  /// "Anna 400.00 € · Luca 200.00 €": each one's share of [expense].
  static String each(
    ExpenseDetails expense,
    List<ExpenseParticipant> participants,
    String Function(double) money,
  ) {
    final shares = expense.sharesAmong(participants);
    return [
      for (final p in participants)
        if (shares[p.id] case final share?) '${p.name} ${money(share.abs())}',
    ].join(' · ');
  }

  /// Who paid: "Anna", or "Anna 50.00 € · Marco 34.00 €" (#879).
  static String payers(
    ExpenseDetails expense,
    List<ExpenseParticipant> participants,
    String Function(double) money,
  ) {
    if (expense.payers == null) return expense.paidBy.name;
    final cents = expense.paidCents(participants);
    return [
      for (final p in participants)
        if (cents[p.id] case final paid?)
          '${p.name} ${money(paid.abs() / 100)}',
    ].join(' · ');
  }

  /// [part] hundredths without needless decimals: "4.5", "33.33", "50".
  static String hundredths(int part, Locale? locale) =>
      NumberFormat('0.##', locale?.toString()).format(part / 100);

  /// Hundredths of a percent to one decimal: "44.4".
  static String tenths(double part, Locale? locale) =>
      NumberFormat('0.#', locale?.toString()).format(part / 100);

  /// A person's shares: "½", "2".
  static String share(int part, Locale? locale) =>
      part == 50 ? '½' : hundredths(part, locale);

  /// After payer and category in the expense list: "for Luca", "for 4
  /// participants", "by shares"; null when it is split as the group usually
  /// does ([usual], else equally among everyone).
  static String? list(
    gen.AppLocalizations gloc,
    ExpenseDetails expense,
    List<ExpenseParticipant> participants, {
    GroupSplit? usual,
  }) {
    if (usual?.isFollowedBy(expense, participants) ?? false) return null;
    if (expense.split case final split?) return modeLower(gloc, split.mode);
    if (!expense.isSplitAmongSome(participants)) {
      return usual == null ? null : gloc.split_equal_lower;
    }
    final among = expense.splitAmong(participants);
    return gloc.split_for_lower(
      among.length <= 3
          ? names(gloc, among)
          : gloc.participant_count(among.length),
    );
  }
}

/// "For whom" in the expense form's details (canvas board D, #733): the
/// people as pills, "Everyone" first, and the share next to the title.
/// Tapping someone while it is for everyone makes it for them alone; then
/// each tap adds or removes a person. Back to everyone (or nobody left)
/// stores nothing, as before 2.6.
class SplitPicker extends StatelessWidget {
  final List<ExpenseParticipant> participants;

  /// Who it is split among (ids), null for everyone.
  final List<String>? sharedWith;
  final double? amount;
  final String currency;
  final ValueChanged<List<String>?> onChanged;
  final bool enabled;

  /// The "For whom" title with the share; off in the Details card, whose
  /// row says it.
  final bool showTitle;

  const SplitPicker({
    super.key,
    required this.participants,
    required this.sharedWith,
    required this.amount,
    required this.currency,
    required this.onChanged,
    this.enabled = true,
    this.showTitle = true,
  });

  void _toggle(ExpenseParticipant p) {
    final among = {
      for (final q in ExpenseDetails.splitOf(sharedWith, participants)) q.id,
    };
    final Set<String> ids;
    if (among.length >= participants.length) {
      ids = {p.id};
    } else {
      ids = among..toggle(p.id);
    }
    onChanged(
      ids.isEmpty || ids.length >= participants.length
          ? null
          : [
              for (final q in participants)
                if (ids.contains(q.id)) q.id,
            ],
    );
  }

  /// "12.00 € for Luca" for one person, else "4.00 € per person".
  static String shareText(
    gen.AppLocalizations gloc,
    List<ExpenseParticipant> among,
    String amount,
  ) => among.length == 1
      ? gloc.split_share_one(amount, among.single.name)
      : gloc.stats_per_person(amount);

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final among = ExpenseDetails.splitOf(sharedWith, participants);
    final all = among.length >= participants.length;
    final amount = this.amount;
    final share = amount == null || amount <= 0 || among.isEmpty
        ? null
        : shareText(
            gloc,
            among,
            CurrencyDisplay.formatLocalizedText(
              amount / among.length,
              currency,
              Localizations.maybeLocaleOf(context),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FormSectionLabel(gloc.split_title),
              if (share != null)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8),
                    child: Text(
                      share,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: 0,
          children: [
            FormPill(
              label: gloc.split_all,
              style: all ? FormPillStyle.selected : FormPillStyle.normal,
              onTap: enabled ? () => onChanged(null) : null,
            ),
            for (final p in participants)
              FormPill(
                label: p.name,
                leading: ParticipantAvatar(
                  participant: p,
                  size: 28,
                  decorative: true,
                ),
                style: !all && among.contains(p)
                    ? FormPillStyle.selected
                    : FormPillStyle.normal,
                onTap: enabled ? () => _toggle(p) : null,
              ),
          ],
        ),
      ],
    );
  }
}

extension on Set<String> {
  void toggle(String id) => contains(id) ? remove(id) : add(id);
}
