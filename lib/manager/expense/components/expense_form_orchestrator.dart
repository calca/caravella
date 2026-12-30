import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'expense_form_config.dart';
import '../state/expense_form_controller.dart';
import '../widgets/repeat_change_dialog.dart';

/// Orchestrates business logic for ExpenseFormComponent
///
/// Handles save/delete flows, form validation callbacks, and coordination
/// between controller and configuration.
class ExpenseFormOrchestrator {
  final ExpenseFormConfig config;
  final ExpenseFormController controller;
  final GlobalKey<FormState> formKey;

  /// The group's people now: someone may have been added in the form.
  final List<ExpenseParticipant> Function() participants;

  ExpenseFormOrchestrator({
    required this.config,
    required this.controller,
    required this.formKey,
    required this.participants,
  });

  /// Initialize orchestrator and setup listeners
  void initialize() {
    // Setup form validity listener
    if (config.onFormValidityChanged != null) {
      controller.addListener(_notifyFormValidity);
      _notifyFormValidity(); // Initial state
    }
    if (config.onIncomeChanged != null) {
      controller.addListener(_notifyIncome);
      _notifyIncome();
    }

    // Note: onSaveCallbackChanged listener is now managed by ExpenseFormComponent
    // because it needs BuildContext to create the proper callback.
    // See _notifySaveCallbackWithContext in expense_form_component.dart
  }

  /// Save expense
  Future<void> saveExpense(BuildContext context) async {
    LoggerService.info(
      'Attempting to save expense - Form valid: ${controller.isFormValid}, '
      'PaidBy: ${controller.state.paidBy?.name}, '
      'Amount: ${controller.state.amount}, '
      'Category: ${controller.state.category?.name}, '
      'Name: ${controller.state.name}',
      name: 'expense.save',
    );

    if (!formKey.currentState!.validate()) {
      LoggerService.warning('Form validation failed', name: 'expense.save');
      return;
    }

    if (!controller.isFormValid) {
      LoggerService.warning(
        'Controller validation failed',
        name: 'expense.save',
      );
      return;
    }

    formKey.currentState!.save();

    final expense = _buildExpenseFromState();
    LoggerService.info(
      'Created expense for saving: ${expense.toString()}',
      name: 'expense.save',
    );
    if (config.onRepeatSaved case final onRepeatSaved?) {
      final (:go, :edit) = await _repeatEdit(context, expense);
      if (!go) return;
      onRepeatSaved(edit);
    }
    config.onExpenseAdded(expense);

    if (config.shouldAutoClose && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  /// Delete expense
  Future<void> deleteExpense(BuildContext context) async {
    if (config.onDelete == null) return;

    final confirmed = await _showDeleteConfirmation(context);
    if (confirmed == true) {
      config.onDelete!();
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  /// Expand to full edit mode
  void expand() {
    controller.expandForm();
    config.onExpand?.call(controller.state);
  }

  /// Cleanup
  void dispose() {
    if (config.onFormValidityChanged != null) {
      controller.removeListener(_notifyFormValidity);
    }
    controller.removeListener(_notifyIncome);
    // Note: onSaveCallbackChanged cleanup is now in ExpenseFormComponent
  }

  // Private methods

  /// Whether a save is waiting for the answer below: a second tap on Save
  /// doesn't ask twice.
  bool _asking = false;

  /// How [expense] repeats from now on (#602), null when that is as it was.
  /// Asks whether the next ones change too when something that repeats did;
  /// not `go`: back to the form, nothing saved.
  Future<({bool go, RepeatEdit? edit})> _repeatEdit(
    BuildContext context,
    ExpenseDetails expense,
  ) async {
    final rule = config.recurring;
    final every = controller.state.repeat;
    final until = controller.state.repeatUntil;
    if (rule == null || every == null) {
      return (
        go: true,
        edit: rule == null && every == null
            ? null
            : RepeatEdit(every, until: until),
      );
    }
    if (every != rule.every) {
      return (go: true, edit: RepeatEdit(every, until: until));
    }
    final before = config.initialExpense!;
    var changeNext = false;
    if (RecurringExpense.differs(before, expense) &&
        RecurringExpense.differs(rule.template, expense)) {
      if (_asking) return (go: false, edit: null);
      _asking = true;
      final answer = await showDialog<bool>(
        context: context,
        builder: (_) => RepeatChangeDialog(
          rule: rule,
          expense: expense,
          currency: config.currency ?? '',
        ),
      );
      _asking = false;
      if (answer == null) return (go: false, edit: null);
      changeNext = answer;
    }
    final moved = rule.firstId == before.id && before.date != expense.date;
    return (
      go: true,
      edit: changeNext || until != rule.until || moved
          ? RepeatEdit(every, until: until, changeNext: changeNext)
          : null,
    );
  }

  bool? _income;

  void _notifyIncome() {
    final income = controller.state.income;
    if (income == _income) return;
    _income = income;
    config.onIncomeChanged?.call(income);
  }

  void _notifyFormValidity() {
    // Editing an expense, nothing to save until something changed.
    final changed = !config.isEditMode || controller.state.isDirty;
    config.onFormValidityChanged?.call(controller.isFormValid && changed);
  }

  ExpenseDetails _buildExpenseFromState() {
    final people = participants();
    final (sharedWith, split) = controller.state.splitFor(people);
    final payers = controller.state.payersToSave;
    // Shown where there is room for one person: who paid the most.
    final most = payers?.entries.reduce((a, b) => b.value > a.value ? b : a);
    return ExpenseDetails(
      name: controller.state.name,
      amount: controller.state.signedGroupAmount,
      original: controller.state.original,
      paidBy:
          people.where((p) => p.id == most?.key).firstOrNull ??
          controller.state.paidBy!,
      category: controller.state.category!,
      date: controller.state.date,
      note: controller.state.note,
      location: controller.state.location,
      attachments: controller.state.attachments,
      sharedWith: sharedWith,
      split: split,
      payers: payers,
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) async {
    final loc = gen.AppLocalizations.of(context);

    return showDialog<bool>(
      context: context,
      builder: (ctx) => Material3Dialog(
        title: Text(loc.delete_expense_confirm_title),
        content: Text(loc.delete_expense_confirm),
        actions: [
          Material3DialogActions.cancel(ctx, loc.cancel),
          Material3DialogActions.destructive(
            ctx,
            loc.delete,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
  }
}
