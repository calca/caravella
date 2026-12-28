import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import 'part_field.dart';

/// "Paid by" with several people (canvas Split28Paga, #879): everyone as
/// pills to pick from, and with two or more what each one paid. Whoever has
/// no typed amount gets the rest.
class PayersEditor extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> participants;
  final String currency;

  const PayersEditor({
    super.key,
    required this.controller,
    required this.participants,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final state = controller.state;
    final payers = state.payers;
    if (payers == null) return const SizedBox.shrink();
    final symbol = state.entryCurrency?.symbol ?? currency;
    String money(int cents) =>
        CurrencyDisplay.formatLocalizedText(cents / 100, symbol, locale);
    final total = state.typedCents;
    final amounts = payers.amounts(total);
    final missing = payers.missing(total);
    // With nobody's amount typed yet they are all "the rest": say nothing.
    final anyTyped = payers.typed.values.any((v) => v != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormSectionLabel(state.income ? gloc.received_by : gloc.paid_by),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: 0,
          children: [
            for (final p in participants)
              FormPill(
                label: p.name,
                leading: ParticipantAvatar(
                  participant: p,
                  size: 28,
                  decorative: true,
                ),
                style: payers.typed.containsKey(p.id)
                    ? FormPillStyle.selected
                    : FormPillStyle.normal,
                onTap: () => controller.togglePayer(p, participants),
              ),
            FormPill(
              label: gloc.payers_one,
              icon: Icons.person_outline_rounded,
              style: FormPillStyle.add,
              onTap: () => controller.setSeveralPayers(false),
            ),
          ],
        ),
        if (payers.typed.length > 1) ...[
          for (final p in participants)
            if (payers.typed.containsKey(p.id))
              PartRow(
                key: ValueKey('payer-${p.id}'),
                participant: p,
                sub: anyTyped && payers.typed[p.id] == null
                    ? gloc.payers_rest
                    : null,
                trailing: PartField(
                  value: amounts[p.id] ?? 0,
                  semanticsLabel: gloc.split_part_of(p.name),
                  onChanged: (v) =>
                      controller.updatePayerAmount(p.id, v, participants),
                ),
              ),
          if (total > 0)
            PartsStatus(
              ok: payers.isComplete(total),
              text: missing == 0
                  ? gloc.split_total_ok(money(total - missing), money(total))
                  : PartsStatus.missingText(gloc, missing, money),
            ),
        ],
      ],
    );
  }
}
