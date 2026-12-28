import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'repeat_text.dart';

/// Saving a changed expense that repeats (canvas Ric28Modifica, #602): only
/// this one, or the next ones too. Pops true for the next ones too, false
/// for this one, null to go back to the form.
class RepeatChangeDialog extends StatelessWidget {
  /// The rule before the change.
  final RecurringExpense rule;

  /// The expense as it is being saved.
  final ExpenseDetails expense;
  final String currency;

  const RepeatChangeDialog({
    super.key,
    required this.rule,
    required this.expense,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final before = rule.template.amount ?? 0;
    final now = expense.amount ?? 0;
    // The amount is what changes most: say it.
    final amount = before != now;
    String money(double v) => CurrencyDisplay.formatLocalizedText(
      v.abs(),
      currency,
      Localizations.maybeLocaleOf(context),
    );
    return Material3Dialog(
      title: Text(gloc.repeat_change_title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _choice(
            context,
            gloc.repeat_only_this,
            amount
                ? gloc.repeat_next_stay_amount(money(before))
                : gloc.repeat_next_stay,
            false,
          ),
          const SizedBox(height: AppSpacing.sm),
          _choice(
            context,
            gloc.repeat_this_and_next,
            amount && rule.next != null
                ? gloc.repeat_next_change_amount(
                    money(now),
                    RepeatText.day(gloc, rule.next!),
                  )
                : gloc.repeat_next_change,
            true,
          ),
        ],
      ),
      actions: [
        Material3DialogActions.cancel(
          context,
          gloc.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _choice(BuildContext context, String title, String sub, bool value) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: () => Navigator.of(context).pop(value),
      style: OutlinedButton.styleFrom(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.all(AppSpacing.md),
        foregroundColor: theme.colorScheme.onSurface,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            sub,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
