library;

import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;

import '../widgets/amount_input_widget.dart';
import '../widgets/category_dialog.dart';
import '../widgets/participant_selector_widget.dart';
import '../widgets/category_selector_widget.dart';
import '../widgets/detail_row.dart';
import '../widgets/smooth_size.dart';
import '../state/expense_form_controller.dart';

/// Builds the core form fields: amount, description, paid-by and category.
class ExpenseFormFields extends StatelessWidget {
  final ExpenseFormController controller;
  final List<ExpenseParticipant> participants;
  final List<ExpenseCategory> categories;
  final Function(String) onCategoryAdded;
  final Function(String)? onParticipantAdded;
  final Function(List<ExpenseCategory>) onCategoriesUpdated;
  final Function(List<ExpenseParticipant>)? onParticipantsUpdated;
  final String? currency;

  /// The group's second currency: a quiet link under the amount types it
  /// in that currency instead.
  final SecondCurrency? secondCurrency;
  final VoidCallback onSaveExpense;
  final bool isReadOnly;

  /// The expense page (canvas Det29A): the amount and the description in a
  /// card; who paid and the category are rows of the next one, not here.
  final bool rows;

  const ExpenseFormFields({
    super.key,
    required this.controller,
    required this.participants,
    required this.categories,
    required this.onCategoryAdded,
    this.onParticipantAdded,
    required this.currency,
    this.secondCurrency,
    required this.onSaveExpense,
    required this.onCategoriesUpdated,
    this.onParticipantsUpdated,
    this.isReadOnly = false,
    this.rows = false,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (rows) return _buildAmountCard(context, gloc);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAmountField(context, gloc, style),
            if (_second case final second?)
              _EntryCurrencyLine(
                controller: controller,
                groupCurrency: currency ?? '',
                second: second,
                enabled: !isReadOnly,
              )
            else
              SizedBox(height: FormTheme.fieldSpacing),
            _buildNameField(context, gloc, style),
            _buildParticipantCategorySection(context),
          ],
        );
      },
    );
  }

  Widget _buildAmountCard(BuildContext context, gen.AppLocalizations gloc) {
    final theme = Theme.of(context);
    return DetailsCard(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAmountField(
                context,
                gloc,
                theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
                alignStart: true,
              ),
              if (_second case final second?)
                _EntryCurrencyLine(
                  controller: controller,
                  groupCurrency: currency ?? '',
                  second: second,
                  enabled: !isReadOnly,
                  alignStart: true,
                ),
            ],
          ),
        ),
        _buildNameField(
          context,
          gloc,
          theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          plain: true,
        ),
      ],
    );
  }

  /// The currency the link offers: the group's, or the one an older expense
  /// was entered in (the group may have changed or dropped it since).
  SecondCurrency? get _second =>
      controller.state.entryCurrency ?? secondCurrency;

  Widget _buildAmountField(
    BuildContext context,
    gen.AppLocalizations gloc,
    TextStyle? style, {
    bool alignStart = false,
  }) {
    final income = controller.state.income;
    return KeyedSubtree(
      key: controller.amountFieldKey,
      child: _buildFieldWithStatus(
        context,
        AmountInputWidget(
          controller: controller.amountController,
          focusNode: controller.amountFocus,
          categories: categories,
          label: income ? gloc.kind_income : gloc.amount,
          sign: income ? '+' : null,
          color: income ? Theme.of(context).colorScheme.success : null,
          currency: controller.state.entryCurrency?.symbol ?? currency,
          alignStart: alignStart,
          textStyle: alignStart ? style : null,
          textInputAction: controller.isFormValid
              ? TextInputAction.done
              : TextInputAction.next,
          validator: (v) {
            final parsed = controller.parseLocalizedAmount(v ?? '');
            if (parsed == null || parsed <= 0) return gloc.invalid_amount;
            return null;
          },
          onSaved: (v) {},
          // Enter saves only a complete expense; otherwise it just moves on
          // to the name (TextInputAction.next), instead of saving and
          // flagging the name the user is about to type.
          onSubmitted: controller.isFormValid ? onSaveExpense : null,
          enabled: !isReadOnly,
        ),
        controller.isAmountValid,
        controller.amountTouched,
      ),
    );
  }

  Widget _buildNameField(
    BuildContext context,
    gen.AppLocalizations gloc,
    TextStyle? style, {
    bool plain = false,
  }) {
    return KeyedSubtree(
      key: controller.nameFieldKey,
      child: _buildFieldWithStatus(
        context,
        AmountInputWidget(
          controller: controller.nameController,
          focusNode: controller.nameFocus,
          label: gloc.expense_name,
          textInputAction: controller.isFormValid
              ? TextInputAction.done
              : TextInputAction.next,
          validator: (v) =>
              v == null || v.trim().isEmpty ? gloc.enter_title : null,
          onSaved: (v) {},
          onSubmitted: controller.isFormValid ? onSaveExpense : null,
          isText: true,
          plain: plain,
          textStyle: style,
          enabled: !isReadOnly,
        ),
        controller.isNameValid,
        controller.nameTouched,
      ),
    );
  }

  Widget _buildParticipantCategorySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldWithStatus(
          context,
          ParticipantSelectorWidget(
            participants: participants,
            selectedParticipant: controller.state.paidBy,
            onParticipantSelected: controller.updatePaidBy,
            onAddParticipantInline: onParticipantAdded != null
                ? (name) => _onAddParticipantInline(context, name)
                : null,
            enabled: !isReadOnly,
            singleLine: true,
          ),
          controller.isPaidByValid,
          controller.paidByTouched,
        ),
        _buildFieldWithStatus(
          context,
          CategorySelectorWidget(
            categories: categories,
            selectedCategory: controller.state.category,
            onCategorySelected: controller.updateCategory,
            onAddCategory: () => _onAddCategory(context),
            onAddCategoryInline: (name) => _onAddCategoryInline(context, name),
            enabled: !isReadOnly,
            singleLine: true,
          ),
          controller.isCategoryValid(categories.isEmpty),
          controller.categoryTouched,
        ),
      ],
    );
  }

  Widget _buildFieldWithStatus(
    BuildContext context,
    Widget field,
    bool isValid,
    bool isTouched,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: isTouched && !isValid
            ? Theme.of(
                context,
              ).colorScheme.errorContainer.withValues(alpha: 0.08)
            : null,
      ),
      child: SmoothSize(child: field),
    );
  }

  Future<void> _onAddCategory(BuildContext context) async {
    final newCategoryName = await CategoryDialog.show(context: context);
    if (newCategoryName != null && newCategoryName.isNotEmpty) {
      onCategoryAdded(newCategoryName);
      await Future.delayed(const Duration(milliseconds: 100));
      // Notify parent to update categories list
      // The parent will handle finding the new category and updating the controller
    }
  }

  Future<void> _onAddCategoryInline(
    BuildContext context,
    String categoryName,
  ) async {
    onCategoryAdded(categoryName);
    await Future.delayed(const Duration(milliseconds: 100));
    // Notify parent to update categories list
    // The parent will handle finding the new category and updating the controller
  }

  Future<void> _onAddParticipantInline(
    BuildContext context,
    String participantName,
  ) async {
    if (onParticipantAdded == null) return;
    // Await the callback so the parent component (_onParticipantAdded) can update
    // the lifecycle manager and auto-select the participant before the sheet closes.
    await onParticipantAdded!(participantName);
  }
}

/// Under the amount, one quiet grey line with a fixed height (switching never
/// moves the form): "in kr" while the amount is in the group's currency;
/// "= 38,69 € · in €" while it is in [second].
class _EntryCurrencyLine extends StatelessWidget {
  final ExpenseFormController controller;
  final String groupCurrency;
  final SecondCurrency second;
  final bool enabled;

  /// At the start of the line, under an amount at the start (the expense
  /// page's header); centered otherwise.
  final bool alignStart;

  const _EntryCurrencyLine({
    required this.controller,
    required this.groupCurrency,
    required this.second,
    required this.enabled,
    this.alignStart = false,
  });

  /// The symbol, or the code where both currencies share a symbol ("\$").
  String get _secondLabel =>
      second.symbol == groupCurrency ? second.code : second.symbol;

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final textStyle = theme.textTheme.bodySmall?.copyWith(color: muted);
    final state = controller.state;
    final inSecond = state.entryCurrency != null;
    final target = inSecond ? groupCurrency : _secondLabel;

    final VoidCallback? toggle = enabled
        ? () => controller.setEntryCurrency(inSecond ? null : second)
        : null;
    // excludeSemantics drops the InkWell's own tap action, so the button
    // carries it: without onTap here TalkBack reads the link but can't
    // activate it.
    final link = Semantics(
      button: true,
      label: gloc.entry_in_currency_label(target),
      onTap: toggle,
      excludeSemantics: true,
      child: InkWell(
        onTap: toggle,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          // 48 x 48 dp at least: "in kr" alone is narrower.
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            // At the start of the line, under the amount.
            padding: EdgeInsets.only(
              left: alignStart && !inSecond ? 0 : 8,
              right: 8,
            ),
            child: Align(
              alignment: alignStart ? Alignment.centerLeft : Alignment.center,
              widthFactor: 1,
              child: Text(
                gloc.entry_in_currency(target),
                style: textStyle?.copyWith(
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final converted = state.groupAmount;
    return SizedBox(
      height: 48,
      child: Row(
        mainAxisAlignment: alignStart
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (inSecond && converted != null && converted > 0) ...[
            Text(
              '= ${CurrencyDisplay.formatLocalizedText(converted, groupCurrency, Localizations.localeOf(context))}',
              style: textStyle,
            ),
            Text('  ·', style: textStyle),
          ],
          if (enabled) link,
        ],
      ),
    );
  }
}
