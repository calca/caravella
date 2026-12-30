import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// What the expense form adds (#877, canvas A4): an expense or money in.
/// A payment between two people isn't one: it is recorded from Settle up
/// (#838).
enum ExpenseKind { expense, income }

/// Opens [ExpenseKindSheet] with [current] ticked; returns the kind
/// chosen, or null when dismissed.
Future<ExpenseKind?> showExpenseKindSheet(
  BuildContext context, {
  required ExpenseKind current,
}) => showAppBottomSheet<ExpenseKind>(
  context: context,
  isScrollControlled: true,
  builder: (_) => ExpenseKindSheet(current: current),
);

/// "What are you adding?": expense or money in, each with a line that
/// says what it is.
class ExpenseKindSheet extends StatelessWidget {
  final ExpenseKind current;

  const ExpenseKindSheet({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;

    Widget row(ExpenseKind kind) {
      final (icon, title, hint, color, fill) = switch (kind) {
        ExpenseKind.expense => (
          Icons.shopping_bag_outlined,
          gloc.kind_expense,
          gloc.kind_expense_hint,
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
        ),
        ExpenseKind.income => (
          Icons.south_west_rounded,
          gloc.kind_income,
          gloc.kind_income_hint,
          s.success,
          s.success.withValues(alpha: 0.14),
        ),
      };
      final selected = kind == current;
      return Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          minVerticalPadding: 10,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          title: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: kind == ExpenseKind.income ? s.success : null,
            ),
          ),
          subtitle: Text(hint, style: AppTextStyles.subtle(context)),
          trailing: selected
              ? Icon(Icons.check_rounded, color: s.primary)
              : null,
          onTap: () => Navigator.of(context).pop(kind),
        ),
      );
    }

    return CaravellaBottomSheetScaffold(
      title: gloc.kind_sheet_title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [row(ExpenseKind.expense), row(ExpenseKind.income)],
      ),
    );
  }
}

/// The form's title with a ▾ after it — "New expense", "New money in" —
/// that opens [ExpenseKindSheet] through [onTap]; plain text when [onTap]
/// is null (read-only).
class ExpenseKindTitle extends StatelessWidget {
  final String text;
  final TextStyle? style;

  /// A quiet line under it: the group's name.
  final String? under;
  final VoidCallback? onTap;

  /// Whether it is the page's title for screen readers (not in the
  /// expense page's top line, under the page's own title).
  final bool header;

  const ExpenseKindTitle({
    super.key,
    required this.text,
    this.style,
    this.under,
    this.onTap,
    this.header = true,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final onTap = this.onTap;
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            text,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 2),
          Icon(
            Icons.arrow_drop_down_rounded,
            size: (style?.fontSize ?? 22) * 1.1,
            color: Theme.of(context).colorScheme.primary,
          ),
        ],
      ],
    );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        title,
        if (under case final under?)
          Text(
            under,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.subtle(context),
          ),
      ],
    );
    if (onTap == null) return Semantics(header: header, child: label);
    return Semantics(
      header: header,
      button: true,
      label: under == null ? text : '$text, $under',
      hint: gloc.kind_change,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: label,
        ),
      ),
    );
  }
}
