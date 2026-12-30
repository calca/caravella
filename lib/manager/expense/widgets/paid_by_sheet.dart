import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import 'detail_row.dart';
import 'part_field.dart';
import 'smooth_size.dart';
import 'split_sheet.dart';

/// "Paid by" (canvas Det29A): a tap on a name picks it and closes. "Several
/// people" (#879) turns the same list into ticks with what each one paid;
/// whoever has no typed amount gets the rest.
class PaidBySheet extends StatefulWidget {
  final ExpenseFormController controller;

  /// The group's people, read again after adding one.
  final List<ExpenseParticipant> Function() participants;
  final String currency;

  /// Adds someone to the group and picks them; null where it can't.
  final Future<void> Function(String name)? onAdd;

  const PaidBySheet({
    super.key,
    required this.controller,
    required this.participants,
    required this.currency,
    this.onAdd,
  });

  static Future<void> show(
    BuildContext context, {
    required ExpenseFormController controller,
    required List<ExpenseParticipant> Function() participants,
    required String currency,
    Future<void> Function(String name)? onAdd,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PaidBySheet(
        controller: controller,
        participants: participants,
        currency: currency,
        onAdd: onAdd,
      ),
    );
    if (!context.mounted) return;
    // Several people with only one ticked is one person.
    if (controller.state.payers?.typed.length == 1) {
      controller.setSeveralPayers(false);
    }
  }

  @override
  State<PaidBySheet> createState() => _PaidBySheetState();
}

class _PaidBySheetState extends State<PaidBySheet> {
  bool _adding = false;

  ExpenseFormController get _controller => widget.controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final gloc = gen.AppLocalizations.of(context);
      final several = _controller.state.payers != null;
      return CaravellaBottomSheetScaffold(
        title: _controller.state.income ? gloc.received_by : gloc.paid_by,
        footer: several ? const SheetDoneButton() : null,
        child: SmoothSize(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: several ? _several(context, gloc) : _one(context, gloc),
          ),
        ),
      );
    },
  );

  List<Widget> _one(BuildContext context, gen.AppLocalizations gloc) {
    final people = widget.participants();
    final onAdd = widget.onAdd;
    return [
      DetailsCard(
        children: [
          for (final p in people)
            _PersonRow(
              participant: p,
              selected: p.id == _controller.state.paidBy?.id,
              onTap: () {
                _controller.updatePaidBy(p);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      if (_adding && onAdd != null)
        InlineEntryField(
          hintText: gloc.participant_name,
          commitTooltip: gloc.add,
          cancelTooltip: gloc.cancel,
          textCapitalization: TextCapitalization.words,
          validator: (name) =>
              people.any((p) => p.name.toLowerCase() == name.toLowerCase())
              ? gloc.duplicate_participant_name
              : null,
          onCommit: (name) async {
            await onAdd(name);
            if (context.mounted) Navigator.of(context).pop();
            return true;
          },
          onCancel: () => setState(() => _adding = false),
        )
      else if (people.length > 1 || onAdd != null)
        DetailsCard(
          children: [
            if (people.length > 1)
              DetailRow(
                icon: Icons.groups_outlined,
                chevron: true,
                onTap: () => _controller.setSeveralPayers(true),
                child: DetailText(gloc.payers_several),
              ),
            if (onAdd != null)
              DetailAddRow(
                icon: Icons.person_add_alt_outlined,
                label: gloc.add_participant,
                onTap: () => setState(() => _adding = true),
              ),
          ],
        ),
    ];
  }

  List<Widget> _several(BuildContext context, gen.AppLocalizations gloc) {
    final people = widget.participants();
    final locale = Localizations.maybeLocaleOf(context);
    final state = _controller.state;
    final payers = state.payers!;
    final symbol = state.entryCurrency?.symbol ?? widget.currency;
    final first = CurrencyDisplay.symbolFirst(locale);
    String money(int cents) =>
        CurrencyDisplay.formatLocalizedText(cents / 100, symbol, locale);
    final total = state.typedCents;
    final amounts = payers.amounts(total);
    final missing = payers.missing(total);
    // With nobody's amount typed yet they are all "the rest": say nothing.
    final anyTyped = payers.typed.values.any((v) => v != null);
    final split = payers.typed.length > 1;
    return [
      DetailsCard(
        children: [
          for (final p in people)
            SplitPersonRow(
              key: ValueKey('payer-${p.id}'),
              participant: p,
              included: payers.typed.containsKey(p.id),
              sub:
                  split &&
                      anyTyped &&
                      payers.typed.containsKey(p.id) &&
                      payers.typed[p.id] == null
                  ? gloc.payers_rest
                  : null,
              onToggle: () => _controller.togglePayer(p, people),
              trailing: split && payers.typed.containsKey(p.id)
                  ? PartField(
                      key: const ValueKey('money'),
                      value: amounts[p.id] ?? 0,
                      prefix: first ? symbol : null,
                      suffix: first ? null : symbol,
                      semanticsLabel: gloc.split_part_of(p.name),
                      onChanged: (v) =>
                          _controller.updatePayerAmount(p.id, v, people),
                    )
                  : const SizedBox(key: ValueKey('none')),
            ),
        ],
      ),
      if (split && total > 0)
        PartsStatus(
          ok: payers.isComplete(total),
          text: missing == 0
              ? gloc.split_total_ok(money(total - missing), money(total))
              : PartsStatus.missingText(gloc, missing, money),
        ),
      const SizedBox(height: AppSpacing.sm),
      DetailsCard(
        children: [
          DetailRow(
            icon: Icons.person_outline_rounded,
            chevron: true,
            onTap: () => _controller.setSeveralPayers(false),
            child: DetailText(gloc.payers_one),
          ),
        ],
      ),
    ];
  }
}

/// One person to pick: initials, name and a check on the picked one.
class _PersonRow extends StatelessWidget {
  final ExpenseParticipant participant;
  final bool selected;
  final VoidCallback onTap;

  const _PersonRow({
    required this.participant,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: participant.name,
    onTap: onTap,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            ParticipantAvatar(
              participant: participant,
              size: 32,
              decorative: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                participant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.listItemStrong(context),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    ),
  );
}
