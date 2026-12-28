import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';

/// Paid-by selector: a "Paid by" label above participant pills with their
/// initials, ordered last-used-first, with inline add and an overflow
/// "more" pill when there are many participants. Rendered identically in
/// the compact and the extended expense form.
class ParticipantSelectorWidget extends StatelessWidget {
  final List<ExpenseParticipant> participants;
  final ExpenseParticipant? selectedParticipant;
  final ValueChanged<ExpenseParticipant> onParticipantSelected;
  final Future<void> Function(String)? onAddParticipantInline;
  final bool enabled;

  /// One line of pills, the rest behind "+N" (quick-add sheet).
  final bool singleLine;

  /// The label instead of "Paid by": "Received by" for money in (#877).
  final String? label;

  /// Opens "several people paid" (#879); null where it isn't offered.
  final VoidCallback? onSeveral;

  const ParticipantSelectorWidget({
    super.key,
    required this.participants,
    required this.selectedParticipant,
    required this.onParticipantSelected,
    this.onAddParticipantInline,
    this.enabled = true,
    this.singleLine = false,
    this.label,
    this.onSeveral,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormSectionLabel(label ?? gloc.paid_by),
        ChipSelectorRow<ExpenseParticipant>(
          items: participants,
          selected: selectedParticipant,
          itemLabel: (p) => p.name,
          itemLeading: (p) =>
              ParticipantAvatar(participant: p, size: 28, decorative: true),
          onSelected: onParticipantSelected,
          enabled: enabled,
          onAddItemInline: onAddParticipantInline,
          addItemHint: gloc.participant_name,
          addLabel: gloc.add,
          cancelLabel: gloc.cancel,
          addCategoryLabel: gloc.add_participant,
          alreadyExistsMessage: gloc.duplicate_participant_name,
          addErrorMessage: gloc.add_name_error,
          sheetTitle: gloc.participants_label,
          singleLine: singleLine,
        ),
        if (onSeveral != null)
          FormPill(
            label: gloc.payers_several,
            icon: Icons.group_add_outlined,
            style: FormPillStyle.add,
            onTap: onSeveral,
          ),
      ],
    );
  }
}
