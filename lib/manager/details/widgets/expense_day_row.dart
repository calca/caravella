import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../../expense/widgets/split_row.dart';

/// An expense row with its date shown like a calendar on the left (day of
/// the week, or the month with [showMonth], above the day number), the
/// title with "payer · category" below — and "· for Luca" when it is split
/// among only some of [participants] (#733) —, and the amount. Used inside the
/// group page's week cards and in the search results.
class ExpenseDayRow extends StatelessWidget {
  final ExpenseDetails expense;
  final String currency;
  final VoidCallback? onTap;

  /// Highlights this text in the title (search).
  final String? highlightQuery;

  /// Show the month instead of the weekday (results spanning months).
  final bool showMonth;

  /// The group's people, to say who an expense is for (#733).
  final List<ExpenseParticipant> participants;

  /// How the group usually splits: the row only says when it isn't so.
  final GroupSplit? usualSplit;

  /// Whether it is one that repeats (#602): a small mark says so.
  final bool repeats;

  const ExpenseDayRow({
    super.key,
    required this.expense,
    required this.currency,
    this.onTap,
    this.highlightQuery,
    this.showMonth = false,
    this.participants = const [],
    this.usualSplit,
    this.repeats = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final date = expense.date;
    final top = DateFormat(
      showMonth ? 'MMM' : 'EEE',
      locale,
    ).format(date).replaceAll('.', '').toUpperCase();
    final day = DateFormat('d', locale).format(date);
    final title = expense.name ?? '';
    final split = participants.isEmpty
        ? null
        : SplitText.list(
            gen.AppLocalizations.of(context),
            expense,
            participants,
            usual: usualSplit,
          );
    // Money in (#877) has no category of its own: it says what it is.
    final income = expense.isIncome;
    final subtitle = [
      if (expense.payers == null || participants.isEmpty)
        expense.paidBy.name
      else
        SplitText.names(gloc, expense.payersAmong(participants)),
      income ? gloc.kind_income : expense.category.name,
      ?split,
    ].join(' · ');

    return Semantics(
      container: true,
      button: onTap != null,
      label: [
        title,
        subtitle,
        if (repeats) gloc.repeat_title,
        DateFormat.MMMMEEEEd(locale).format(date),
        CurrencyDisplay.formatEntryText(
          expense.amount ?? 0,
          currency,
          Localizations.maybeLocaleOf(context),
        ),
        if (expense.original case final original?)
          CurrencyDisplay.formatLocalizedText(
            original.amount,
            original.symbol,
            Localizations.maybeLocaleOf(context),
          ),
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Both shrink to the 36 dp column with large text
                    // instead of losing letters ("W" for "WED").
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        top,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: s.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        day,
                        maxLines: 1,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HighlightedText(
                      text: title,
                      query: highlightQuery ?? '',
                      maxLines: MediaQuery.textScalerOf(context).scale(1) > 1.3
                          ? 2
                          : 1,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (repeats) ...[
                          Icon(
                            Icons.repeat_rounded,
                            size: 14,
                            color: s.primary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: HighlightedText(
                            text: subtitle,
                            query: highlightQuery ?? '',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: s.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CurrencyDisplay(
                    value: (expense.amount ?? 0).abs(),
                    prefix: income ? '+' : '',
                    color: income ? s.success : null,
                    currency: currency,
                    valueFontSize: 20,
                    currencyFontSize: 12,
                    showDecimals: true,
                  ),
                  // Entered in the second currency: the receipt's amount,
                  // small underneath.
                  if (expense.original case final original?)
                    Text(
                      CurrencyDisplay.formatLocalizedText(
                        original.amount,
                        original.symbol,
                        Localizations.maybeLocaleOf(context),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: s.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
