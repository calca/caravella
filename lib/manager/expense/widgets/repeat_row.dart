import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'detail_row.dart';
import 'repeat_text.dart';

/// "Repeats" in the expense's Details (canvas Ric28Form, #602): how often
/// and until when, chosen right in the row; closed, it says both.
class RepeatRow extends StatelessWidget {
  /// Null for never.
  final RepeatEvery? every;
  final DateTime? until;

  /// The expense's date, whose day the next ones have.
  final DateTime start;

  /// The next one with what is chosen; null for none.
  final DateTime? next;

  final bool editing;

  /// Opens the row; null when it can't be changed.
  final VoidCallback? onEdit;
  final void Function(RepeatEvery? every, DateTime? until) onChanged;

  const RepeatRow({
    super.key,
    required this.every,
    required this.until,
    required this.start,
    required this.next,
    required this.editing,
    required this.onEdit,
    required this.onChanged,
  });

  static const _choices = [null, ...RepeatEvery.values];

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final every = this.every;
    final how = every == null ? null : RepeatText.everyOn(gloc, every, start);
    final nextText = next == null
        ? gloc.repeat_none_next
        : gloc.repeat_next(RepeatText.day(gloc, next!));

    if (!editing) {
      return DetailRow(
        icon: Icons.repeat_rounded,
        onTap: onEdit,
        child: DetailText(
          how ?? gloc.repeat_never_title,
          sub: how == null
              ? gloc.repeat_stopped_hint
              : [
                  nextText,
                  if (next != null && until != null)
                    gloc.repeat_until_day(RepeatText.day(gloc, until!)),
                ].join(' · '),
        ),
      );
    }
    return DetailRow(
      icon: Icons.repeat_rounded,
      alignTop: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetailText(
            gloc.repeat_title,
            sub: how == null ? gloc.repeat_stopped_hint : '$how · $nextText',
          ),
          const SizedBox(height: AppSpacing.xs),
          PillSegmentedControl(
            expand: true,
            labels: [
              gloc.repeat_never,
              gloc.repeat_week,
              gloc.repeat_month,
              gloc.repeat_year,
            ],
            selectedIndex: _choices.indexOf(every),
            onChanged: (i) => onChanged(_choices[i], until),
          ),
          if (every != null) _until(context, gloc),
        ],
      ),
    );
  }

  Widget _until(BuildContext context, gen.AppLocalizations gloc) {
    final theme = Theme.of(context);
    final until = this.until;
    final value = until == null
        ? gloc.repeat_no_end
        : RepeatText.day(gloc, until);

    Future<void> pick() async {
      final first = DateTime(start.year, start.month, start.day + 1);
      final initial = until ?? next ?? first;
      final picked = await showDatePicker(
        context: context,
        initialDate: initial.isBefore(first) ? first : initial,
        firstDate: first,
        lastDate: DateTime(2100),
        helpText: gloc.repeat_until,
        cancelText: gloc.cancel,
        confirmText: gloc.ok,
      );
      if (picked != null) onChanged(every, picked);
    }

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: '${gloc.repeat_until}: $value',
            onTap: pick,
            excludeSemantics: true,
            child: InkWell(
              onTap: pick,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Text(gloc.repeat_until, style: theme.textTheme.bodyMedium),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (until != null)
          IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: gloc.repeat_no_end,
            onPressed: () => onChanged(every, null),
          ),
      ],
    );
  }
}
