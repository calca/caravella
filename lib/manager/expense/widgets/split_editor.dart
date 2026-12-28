import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import '../state/split_entry.dart';
import 'part_field.dart';
import 'split_row.dart';

/// "For whom" open in the expense form (canvas Split28A, #878): equal
/// shares as before 2.8 ([SplitPicker]), or shares, percent or exact
/// amounts, a line per person.
class SplitEditor extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> participants;

  /// The group's currency; exact amounts are in the one being typed.
  final String currency;

  /// Equal shares among [ids], null for everyone again.
  final ValueChanged<List<String>?> onEqualChanged;

  const SplitEditor({
    super.key,
    required this.controller,
    required this.participants,
    required this.currency,
    required this.onEqualChanged,
  });

  static const _modes = [
    null,
    SplitMode.shares,
    SplitMode.percent,
    SplitMode.amounts,
  ];

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final state = controller.state;
    final split = state.split;
    final typedCurrency = state.entryCurrency?.symbol ?? currency;
    String money(double value, [String? symbol]) =>
        CurrencyDisplay.formatLocalizedText(value, symbol ?? currency, locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xs),
        PillSegmentedControl(
          expand: true,
          labels: [
            gloc.split_mode_equal,
            gloc.split_mode_shares,
            '%',
            gloc.split_mode_amounts,
          ],
          selectedIndex: _modes.indexOf(split?.mode),
          onChanged: (i) => controller.setSplitMode(_modes[i], participants),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (split == null)
          SplitPicker(
            showTitle: false,
            participants: participants,
            sharedWith: state.sharedWith,
            amount: state.groupAmount,
            currency: currency,
            onChanged: onEqualChanged,
          )
        else ...[
          for (final p in participants)
            _row(gloc, state.preview(participants), split, p, money, locale),
          if (split.mode != SplitMode.shares)
            _status(gloc, split, (v) => money(v / 100, typedCurrency), locale),
        ],
      ],
    );
  }

  Widget _row(
    gen.AppLocalizations gloc,
    ExpenseDetails? preview,
    SplitEntry split,
    ExpenseParticipant p,
    String Function(double value) money,
    Locale? locale,
  ) {
    final part = split.parts[p.id] ?? 0;
    // What it comes to, where the part itself doesn't say it.
    final share =
        split.mode == SplitMode.amounts || preview == null || part == 0
        ? null
        : preview.sharesAmong(participants)[p.id]?.abs();
    final complete = split.isComplete(controller.state.typedCents);
    return PartRow(
      key: ValueKey('split-${split.mode.name}-${p.id}'),
      participant: p,
      sub: share == null || !complete ? null : money(share),
      trailing: split.mode == SplitMode.shares
          ? _ShareStepper(
              name: p.name,
              part: part,
              locale: locale,
              onChanged: (v) => controller.updateSplitPart(p.id, v),
            )
          : PartField(
              value: part,
              suffix: split.mode == SplitMode.percent ? '%' : null,
              semanticsLabel: gloc.split_part_of(p.name),
              onChanged: (v) => controller.updateSplitPart(p.id, v ?? 0),
            ),
    );
  }

  Widget _status(
    gen.AppLocalizations gloc,
    SplitEntry split,
    String Function(int cents) money,
    Locale? locale,
  ) {
    final percent = split.mode == SplitMode.percent;
    String format(int v) =>
        percent ? '${SplitText.hundredths(v, locale)}%' : money(v);
    final total = controller.state.typedCents;
    final missing = split.missing(total);
    final rest = split.restTo(participants, total);
    final target = percent ? 10000 : total;
    return PartsStatus(
      ok: split.isComplete(total),
      text: missing == 0
          ? gloc.split_total_ok(format(split.sum), format(target))
          : PartsStatus.missingText(gloc, missing, format),
      actionLabel: rest == null ? null : gloc.split_give_rest(rest.name),
      onAction: rest == null
          ? null
          : () => controller.updateSplitPart(rest.id, missing),
    );
  }
}

/// − 1 + for a person's shares: 0 (not for them), ½, 1, 2…
class _ShareStepper extends StatelessWidget {
  final String name;
  final int part;
  final Locale? locale;
  final ValueChanged<int> onChanged;

  const _ShareStepper({
    required this.name,
    required this.part,
    required this.locale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget button(IconData icon, String tooltip, {required bool up}) {
      final next = SplitEntry.stepShare(part, up: up);
      return IconButton.outlined(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: next == part ? null : () => onChanged(next),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, gloc.split_less(name), up: false),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 36),
          child: Text(
            SplitText.share(part, locale),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        button(Icons.add_rounded, gloc.split_more(name), up: true),
      ],
    );
  }
}
