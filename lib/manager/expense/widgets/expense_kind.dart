import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// What the expense form adds (#877, canvas A4): an expense, money in, or
/// a payment between two people (#838, which has its own sheet).
enum ExpenseKind { expense, income, payment }

/// Where the form shows its title, "New expense ▾", which opens
/// [ExpenseKindSheet]. Not in the quick-add sheet: the kind sheet would
/// open on top of it.
enum ExpenseKindTitleMode {
  /// No title (the page draws its own, or the form is in the sheet).
  none,

  /// The full page: the group's name above, the title large.
  page,
}

/// Opens [ExpenseKindSheet] with [current] ticked; returns the kind
/// chosen, or null when dismissed. Without [withPayment] it offers only
/// an expense and money in (an expense being edited can't become a
/// payment).
Future<ExpenseKind?> showExpenseKindSheet(
  BuildContext context, {
  required ExpenseKind current,
  bool withPayment = true,
}) => showAppBottomSheet<ExpenseKind>(
  context: context,
  isScrollControlled: true,
  builder: (_) => ExpenseKindSheet(current: current, withPayment: withPayment),
);

/// "What are you adding?": expense, money in, payment, each with a line
/// that says what it is.
class ExpenseKindSheet extends StatelessWidget {
  final ExpenseKind current;
  final bool withPayment;

  const ExpenseKindSheet({
    super.key,
    required this.current,
    this.withPayment = true,
  });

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
        ExpenseKind.payment => (
          Icons.swap_horiz_rounded,
          gloc.kind_payment,
          gloc.kind_payment_hint,
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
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
        children: [
          row(ExpenseKind.expense),
          row(ExpenseKind.income),
          if (withPayment) row(ExpenseKind.payment),
        ],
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
  final VoidCallback? onTap;

  /// Whether it is the page's title for screen readers (not in the
  /// expense page's top line, under the page's own title).
  final bool header;

  const ExpenseKindTitle({
    super.key,
    required this.text,
    this.style,
    this.onTap,
    this.header = true,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final label = Text(text, style: style);
    final onTap = this.onTap;
    if (onTap == null) return Semantics(header: header, child: label);
    return Semantics(
      header: header,
      button: true,
      label: text,
      hint: gloc.kind_change,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: label),
              const SizedBox(width: 2),
              Icon(
                Icons.arrow_drop_down_rounded,
                size: (style?.fontSize ?? 22) * 1.1,
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
