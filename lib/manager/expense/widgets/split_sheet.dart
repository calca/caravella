import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import '../state/expense_form_state.dart';
import '../state/split_entry.dart';
import 'detail_row.dart';
import 'part_field.dart';
import 'share_stepper.dart';
import 'split_row.dart';

/// "For whom" (canvas Per28C1-C4): everyone in one list that never moves, a
/// tick for who it is for and what each one owes. The symbols beside the
/// title choose how it is split, the line under it says so in words; a
/// figure typed over equal shares makes them exact amounts.
class SplitSheet extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> participants;

  /// The group's currency; exact amounts are in the one being typed.
  final String currency;

  const SplitSheet({
    super.key,
    required this.controller,
    required this.participants,
    required this.currency,
  });

  static Future<void> show(
    BuildContext context, {
    required ExpenseFormController controller,
    required List<ExpenseParticipant> participants,
    required String currency,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SplitSheet(
        controller: controller,
        participants: participants,
        currency: currency,
      ),
    );
    if (context.mounted) controller.settleSplit(participants);
  }

  static const _modes = [
    null,
    SplitMode.shares,
    SplitMode.percent,
    SplitMode.amounts,
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final state = controller.state;
    final split = state.split;
    final symbol = state.entryCurrency?.symbol ?? currency;
    return CaravellaBottomSheetScaffold(
      title: gloc.split_title,
      spacing: 0,
      titleTrailing: PillSegmentedControl(
        labels: ['=', '½', '%', symbol],
        semanticLabels: [
          gloc.split_mode_equal,
          gloc.split_mode_shares,
          gloc.split_by_percent,
          gloc.split_mode_amounts,
        ],
        selectedIndex: _modes.indexOf(split?.mode),
        onChanged: (i) => controller.setSplitMode(_modes[i], participants),
      ),
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
          child: Text(gloc.done),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Summary(
            controller: controller,
            participants: participants,
            currency: currency,
          ),
          DetailsCard(
            children: [
              for (final p in participants)
                _row(context, gloc, locale, symbol, p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    gen.AppLocalizations gloc,
    Locale? locale,
    String symbol,
    ExpenseParticipant p,
  ) {
    final state = controller.state;
    final split = state.split;
    final among = ExpenseDetails.splitOf(state.sharedWith, participants);
    final included = split == null
        ? among.any((q) => q.id == p.id)
        : split.ids.contains(p.id);
    final part = split == null
        ? (allocateCents(state.typedCents, {
                for (final q in among) q.id: 1,
              })[p.id] ??
              0)
        : split.parts[p.id] ?? 0;
    final percent = split?.mode == SplitMode.percent;
    final first = CurrencyDisplay.symbolFirst(locale);

    final Widget trailing;
    if (!included) {
      trailing = Padding(
        key: const ValueKey('out'),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(gloc.split_left_out, style: AppTextStyles.subtle(context)),
      );
    } else if (split?.mode == SplitMode.shares) {
      trailing = ShareStepper(
        key: const ValueKey('shares'),
        name: p.name,
        part: part,
        locale: locale,
        // Down to nothing is out of the split.
        onChanged: (v) => v == 0
            ? controller.toggleSplitPerson(p.id, participants)
            : controller.updateSplitPart(p.id, v),
      );
    } else {
      // The same field for equal shares and amounts: typing over the first
      // makes them the second without losing the keyboard.
      trailing = PartField(
        key: ValueKey(percent ? 'percent' : 'money'),
        value: part,
        prefix: percent || !first ? null : symbol,
        suffix: percent
            ? '%'
            : first
            ? null
            : symbol,
        semanticsLabel: gloc.split_part_of(p.name),
        onChanged: (v) => controller.typeSplitPart(p.id, v, participants),
      );
    }

    return SplitPersonRow(
      participant: p,
      included: included,
      sub: _under(gloc, locale, split, p, included),
      onToggle: () => controller.toggleSplitPerson(p.id, participants),
      trailing: trailing,
    );
  }

  /// Under a name: what a share or a percent comes to, or that they get
  /// what is left of the typed amounts.
  String? _under(
    gen.AppLocalizations gloc,
    Locale? locale,
    SplitEntry? split,
    ExpenseParticipant p,
    bool included,
  ) {
    if (split == null || !included) return null;
    if (split.mode == SplitMode.amounts) {
      return split.auto.containsKey(p.id) &&
              split.auto.length < split.ids.length
          ? gloc.payers_rest
          : null;
    }
    final state = controller.state;
    if (!split.isComplete(state.typedCents)) return null;
    final share = state.preview(participants)?.sharesAmong(participants)[p.id];
    return share == null
        ? null
        : CurrencyDisplay.formatLocalizedText(share.abs(), currency, locale);
  }
}

/// One person: a tap on the left takes them in or out, [trailing] sets
/// their part. As tall in every mode, so changing it moves nobody.
class SplitPersonRow extends StatelessWidget {
  final ExpenseParticipant participant;
  final bool included;
  final String? sub;
  final VoidCallback onToggle;
  final Widget trailing;

  const SplitPersonRow({
    super.key,
    required this.participant,
    required this.included,
    required this.onToggle,
    required this.trailing,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              checked: included,
              label: participant.name,
              value: sub,
              onTap: onToggle,
              excludeSemantics: true,
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(
                    children: [
                      Icon(
                        included
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 26,
                        color: included ? s.onSurface : s.outline,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ParticipantAvatar(
                        participant: participant,
                        size: 32,
                        decorative: true,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              participant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.listItemStrong(
                                context,
                              )?.copyWith(color: included ? null : s.outline),
                            ),
                            if (sub case final sub?)
                              Text(sub, style: AppTextStyles.subtle(context)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AnimatedSwitcher(
            duration: still ? Duration.zero : const Duration(milliseconds: 180),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerRight,
              children: [...previous, ?current],
            ),
            child: trailing,
          ),
        ],
      ),
    );
  }
}

/// Under the title: how it is split, in words, or what doesn't add up with
/// a way to fix it. In sight also with the keyboard open.
class _Summary extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> participants;
  final String currency;

  const _Summary({
    required this.controller,
    required this.participants,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final state = controller.state;
    final split = state.split;
    final problem = splitProblem(gloc, state, currency, locale);
    final theme = Theme.of(context);
    // Nobody left to take the rest by themselves: the last one can.
    final missing = split?.missing(state.typedCents) ?? 0;
    final last = problem == null || missing <= 0 || split!.auto.isNotEmpty
        ? null
        : participants.where((p) => split.ids.contains(p.id)).lastOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem ?? _inWords(gloc, locale),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: problem == null
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.error,
                  ),
                ),
              ),
            ),
            if (last != null)
              Flexible(
                child: TextButton(
                  onPressed: () =>
                      controller.typeSplitPart(last.id, null, participants),
                  child: Text(
                    gloc.split_give_rest(last.name),
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _inWords(gen.AppLocalizations gloc, Locale? locale) {
    final state = controller.state;
    final split = state.split;
    final amount = state.groupAmount;
    String money(double v) =>
        CurrencyDisplay.formatLocalizedText(v, currency, locale);
    if (split == null) {
      final among = ExpenseDetails.splitOf(state.sharedWith, participants);
      return [
        SplitText.row(gloc, among, participants),
        if (amount != null && amount > 0)
          among.length == 1
              ? money(amount)
              : gloc.stats_per_person(money(amount / among.length)),
      ].join(' · ');
    }
    if (split.mode == SplitMode.shares &&
        split.sum > 0 &&
        amount != null &&
        amount > 0) {
      return gloc.split_shares_each(
        SplitText.hundredths(split.sum, locale),
        money(amount * 100 / split.sum),
      );
    }
    return SplitText.mode(gloc, split.mode);
  }
}

/// What is wrong with an unequal split ("10.00 € missing"), null while it
/// adds up or there is no amount yet.
String? splitProblem(
  gen.AppLocalizations gloc,
  ExpenseFormState state,
  String currency,
  Locale? locale,
) {
  final split = state.split;
  if (split == null || state.isSplitValid) return null;
  final missing = split.missing(state.typedCents);
  if (missing == 0 || state.typedCents == 0) return null;
  return PartsStatus.missingText(
    gloc,
    missing,
    (v) => split.mode == SplitMode.percent
        ? '${SplitText.hundredths(v, locale)}%'
        : CurrencyDisplay.formatLocalizedText(
            v / 100,
            state.entryCurrency?.symbol ?? currency,
            locale,
          ),
  );
}
