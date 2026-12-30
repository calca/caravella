import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import 'detail_row.dart';
import 'part_field.dart';
import 'paid_by_sheet.dart';

/// The expense page's "Paid by" row: who paid, or each one's part when
/// several did. Opens [PaidBySheet].
class PaidByRow extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> Function() participants;
  final String currency;
  final Future<void> Function(String name)? onAdd;
  final bool enabled;

  const PaidByRow({
    super.key,
    required this.controller,
    required this.participants,
    required this.currency,
    this.onAdd,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final state = controller.state;
    final label = state.income ? gloc.received_by : gloc.paid_by;
    final VoidCallback? open = enabled
        ? () => PaidBySheet.show(
            context,
            controller: controller,
            participants: participants,
            currency: currency,
            onAdd: onAdd,
          )
        : null;
    final paidBy = state.paidBy;
    if (paidBy == null) {
      return DetailAddRow(
        icon: Icons.credit_card_outlined,
        label: label,
        problem: controller.paidByTouched,
        onTap: open,
      );
    }
    final (text, problem) = _who(gloc, locale) ?? (paidBy.name, null);
    return DetailRow(
      icon: Icons.credit_card_outlined,
      chevron: enabled,
      onTap: open,
      child: DetailText(
        text,
        label: label,
        sub: problem ?? incomeEffect(gloc, locale),
        problem: problem != null,
      ),
    );
  }

  /// "Anna 50.00 € · Marco 34.00 €", and what doesn't add up; null for one.
  (String, String?)? _who(gen.AppLocalizations gloc, Locale locale) {
    final state = controller.state;
    final payers = state.payers;
    if (payers == null || payers.typed.length < 2) return null;
    final symbol = state.entryCurrency?.symbol ?? currency;
    String money(int cents) =>
        CurrencyDisplay.formatLocalizedText(cents / 100, symbol, locale);
    final total = state.typedCents;
    final amounts = payers.amounts(total);
    final text = [
      for (final p in participants())
        if (amounts[p.id] case final cents?)
          total > 0 ? '${p.name} ${money(cents)}' : p.name,
    ].join(' · ');
    final missing = payers.missing(total);
    return (
      text,
      total <= 0 || payers.isComplete(total)
          ? null
          : missing == 0
          ? gloc.split_each_part
          : PartsStatus.missingText(gloc, missing, money),
    );
  }

  /// Money in (#877): "Anna holds it: in Balances they owe 90.00 € to the
  /// others" — all of it, less their own share when it is for them too.
  /// Null for an expense, or when nobody else gets any of it.
  String? incomeEffect(gen.AppLocalizations gloc, Locale locale) {
    final people = participants();
    final state = controller.state;
    final who = state.paidBy;
    final total = state.groupAmount;
    if (!state.income || who == null || total == null || total <= 0) {
      return null;
    }
    if (people.length < 2) return null;
    // With several people it would take a line each: Balances says it.
    if ((state.payers?.typed.length ?? 1) > 1) return null;
    final own = state.preview(people)?.sharesAmong(people)[who.id];
    final owes = total - (own?.abs() ?? 0);
    if (owes < 0.005) return null;
    return gloc.income_effect(
      who.name,
      CurrencyDisplay.formatLocalizedText(owes, currency, locale),
    );
  }
}

/// The expense page's category row: opens the list to pick from, where one
/// can be added too.
class CategoryRow extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseCategory> categories;

  /// Adds a category to the group and picks it.
  final Future<void> Function(String name) onAdd;
  final bool enabled;

  const CategoryRow({
    super.key,
    required this.controller,
    required this.categories,
    required this.onAdd,
    this.enabled = true,
  });

  Future<void> _pick(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final gloc = gen.AppLocalizations.of(context);
    final picked = await showSelectionBottomSheet<ExpenseCategory>(
      context: context,
      items: categories,
      selected: controller.state.category,
      itemLabel: (c) => c.name,
      onAddItemInline: onAdd,
      addItemHint: gloc.category_name,
      addLabel: gloc.add,
      cancelLabel: gloc.cancel,
      addCategoryLabel: gloc.add_category,
      alreadyExistsMessage: gloc.duplicate_category_name,
      addErrorMessage: gloc.add_name_error,
      sheetTitle: gloc.category,
    );
    if (picked != null) controller.updateCategory(picked);
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final category = controller.state.category;
    final open = enabled ? () => _pick(context) : null;
    if (category == null || category.name.isEmpty) {
      return DetailAddRow(
        icon: Icons.sell_outlined,
        label: gloc.category,
        problem:
            controller.categoryTouched &&
            !controller.isCategoryValid(categories.isEmpty),
        onTap: open,
      );
    }
    return DetailRow(
      icon: Icons.sell_outlined,
      chevron: enabled,
      onTap: open,
      child: DetailText(category.name, label: gloc.category),
    );
  }
}
