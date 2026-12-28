import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../components/expense_form_component.dart';
import '../widgets/split_row.dart';
import '../components/expense_form_config.dart';
import '../widgets/expense_authorship_info.dart';
import '../widgets/expense_kind.dart';
import '../widgets/expense_form_actions_widget.dart';
import '../../../sync/expense_fingerprint.dart';
import '../../../sync/sync_activity.dart';

/// Full-screen page for creating or editing an expense
class ExpenseFormPage extends StatefulWidget {
  final ExpenseGroup group;
  final ExpenseDetails? initialExpense;

  /// The expense, and how it repeats from now on (#602; null: as it did).
  final void Function(ExpenseDetails, RepeatEdit?) onExpenseSaved;
  final void Function(String) onCategoryAdded;
  final void Function(String)? onParticipantAdded;
  final VoidCallback? onDelete;

  /// See [ExpenseFormConfig.autofocusAmount].
  final bool autofocusAmount;

  const ExpenseFormPage({
    super.key,
    required this.group,
    this.initialExpense,
    required this.onExpenseSaved,
    required this.onCategoryAdded,
    this.onParticipantAdded,
    this.onDelete,
    this.autofocusAmount = true,
  });

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  bool _isFormValid = false;
  VoidCallback? _saveCallback;
  VoidCallback? _voiceCallback;
  VoidCallback? _scanCallback;
  VoidCallback? _scanFromGalleryCallback;
  bool _income = false;
  RepeatEdit? _repeat;

  /// The page's scroll: the form scrolls a focused field (the note, all of
  /// it) above the keyboard and the Save bar.
  final ScrollController _scroll = ScrollController();

  /// The copy of the expense the form shows (it starts as the one it was
  /// opened with); a newer one a sync brings is compared with it.
  ExpenseDetails? _shown;

  /// The stored copy [_shown] came from, as storage reads it (the copy
  /// passed in may differ in fields storage fills): what a sync's copy is
  /// compared with.
  String? _baseline;

  /// Bumped to rebuild the form with [_shown] ("Show theirs").
  int _formGeneration = 0;

  /// What a sync did to the expense meanwhile, said at the top of the form
  /// until the user chooses (#826).
  _ChangedElsewhere? _changedElsewhere;

  ExpenseGroupNotifier? _groups;
  int _seenRevision = 0;

  bool get _isEdit =>
      widget.initialExpense?.id != null && widget.initialExpense!.id.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _shown = widget.initialExpense;
    if (_isEdit) unawaited(_loadBaseline());
  }

  Future<void> _loadBaseline() async {
    final group = await ExpenseGroupStorageV2.getTripById(widget.group.id);
    final id = widget.initialExpense!.id;
    final stored = group?.expenses.where((e) => e.id == id).firstOrNull;
    if (stored != null) _baseline ??= expenseFingerprint(stored);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ExpenseGroupNotifier? groups;
    try {
      groups = context.read<ExpenseGroupNotifier>();
    } on ProviderNotFoundException {
      groups = null;
    }
    if (identical(groups, _groups)) return;
    _groups?.removeListener(_onGroupsChanged);
    _groups = groups?..addListener(_onGroupsChanged);
    _seenRevision = groups?.revision ?? 0;
  }

  @override
  void dispose() {
    _groups?.removeListener(_onGroupsChanged);
    _scroll.dispose();
    super.dispose();
  }

  /// A sync changed groups while the expense is open: if it brought
  /// another copy of this expense, or deleted it, say so.
  void _onGroupsChanged() {
    final groups = _groups;
    if (groups == null || groups.revision == _seenRevision) return;
    _seenRevision = groups.revision;
    if (!_isEdit) return;
    SyncActivity? activity;
    try {
      activity = context.read<SyncActivity>();
    } on ProviderNotFoundException {
      activity = null;
    }
    // Only a sync's changes: this phone's own saves are this form's.
    if (activity == null || !activity.applyingSync) return;
    final from = activity.applyingFrom;
    unawaited(_checkExpense(from));
  }

  Future<void> _checkExpense(String? from) async {
    final shown = _shown;
    if (shown == null) return;
    final group = await ExpenseGroupStorageV2.getTripById(widget.group.id);
    if (!mounted || group == null) return;
    final stored = group.expenses.where((e) => e.id == shown.id).firstOrNull;
    final storedJson = stored == null ? null : expenseFingerprint(stored);
    // Not read yet: nothing to compare with, so say nothing.
    if (stored != null && (_baseline == null || storedJson == _baseline)) {
      return;
    }
    _baseline = storedJson;
    LoggerService.info(
      'Expense ${stored == null ? 'deleted' : 'changed'} by another device '
      'while open',
      name: 'ui.expense',
    );
    setState(() => _changedElsewhere = _ChangedElsewhere(stored, from));
  }

  /// "Show theirs": the form again, with the other phone's copy.
  void _showTheirs() {
    final theirs = _changedElsewhere?.expense;
    if (theirs == null) return;
    setState(() {
      _shown = theirs;
      _formGeneration++;
      _changedElsewhere = null;
    });
  }

  /// "Keep mine" / "Keep it": the edits here stay (saving them wins, or
  /// brings a deleted expense back); later changes compare with theirs.
  void _keepMine() {
    setState(() {
      _shown = _changedElsewhere?.expense ?? _shown;
      _changedElsewhere = null;
    });
  }

  void _updateFormValidity(bool isValid) {
    if (_isFormValid != isValid && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _isFormValid = isValid;
          });
        }
      });
    }
  }

  void _updateSaveCallback(VoidCallback? callback) {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _saveCallback = callback;
          });
        }
      });
    }
  }

  void _updateVoiceCallback(VoidCallback? callback) {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _voiceCallback = callback;
          });
        }
      });
    }
  }

  void _updateScanCallback(VoidCallback? callback) {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _scanCallback = callback;
          });
        }
      });
    }
  }

  void _updateScanFromGalleryCallback(VoidCallback? callback) {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _scanFromGalleryCallback = callback;
          });
        }
      });
    }
  }

  void _handleSave() {
    _saveCallback?.call();
  }

  Future<void> _handleShare() async {
    if (widget.initialExpense == null) return;

    final expense = widget.initialExpense!;
    final gloc = gen.AppLocalizations.of(context);

    final buffer = StringBuffer();
    buffer.writeln('${gloc.group}: ${widget.group.title}');
    buffer.writeln('');
    buffer.writeln('${gloc.expense_name}: ${expense.name ?? ""}');
    buffer.writeln(
      '${gloc.amount}: ${CurrencyDisplay.formatLocalizedText(expense.amount ?? 0, widget.group.currency, Localizations.maybeLocaleOf(context))}',
    );
    final people = widget.group.participants;
    String money(double v) => CurrencyDisplay.formatLocalizedText(
      v,
      widget.group.currency,
      Localizations.maybeLocaleOf(context),
    );
    buffer.writeln(
      '${gloc.paid_by}: ${SplitText.payers(expense, people, money)}',
    );
    if (expense.split != null) {
      buffer.writeln(
        '${gloc.split_title}: ${SplitText.each(expense, people, money)}',
      );
    }
    buffer.writeln('${gloc.category}: ${expense.category.name}');
    buffer.writeln(
      '${gloc.csv_date}: ${expense.date.toIso8601String().split("T").first}',
    );
    if (expense.note != null && expense.note!.isNotEmpty) {
      buffer.writeln('${gloc.note}: ${expense.note}');
    }
    if (expense.location != null) {
      buffer.writeln('${gloc.location}: ${expense.location!.displayText}');
    }

    try {
      await SharePlus.instance.share(ShareParams(text: buffer.toString()));
    } catch (_) {
      // Gestione silenziosa errori
    }
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isReadOnly = widget.group.archived;
    final isEdit = _isEdit;
    final viewInsetsBottom = MediaQuery.of(context).viewInsets.bottom;
    final padding = MediaQuery.paddingOf(context);
    final syncOrchestrator = context.watch<SyncOrchestrator?>();
    final income = _shown?.isIncome ?? false;
    final title = isReadOnly
        ? (income ? gloc.kind_income : gloc.expense)
        : (isEdit
              ? (income ? gloc.edit_income : gloc.edit_expense)
              : gloc.new_expense);
    // A new one: the form draws "New expense ▾" (money in, #877).
    final formTitle = !isEdit && !isReadOnly;

    return AppSystemUI.edgeToEdge(
      child: Scaffold(
        backgroundColor: scheme.surfaceContainer,
        body: Stack(
          children: [
            FocusTraversalGroup(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  16,
                  padding.top + 8,
                  16,
                  isReadOnly ? padding.bottom + 32 : 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // maybePop (inside RoundBackButton) respects
                        // ExpenseFormComponent's unsaved-changes guard.
                        const RoundBackButton(),
                        const Spacer(),
                        // Share and delete are rare: in the ⋯ menu, so the
                        // top of the page is the expense itself.
                        if (isEdit)
                          RoundMenuButton(
                            tooltip: gloc.more_options,
                            items: [
                              RoundMenuItem(
                                Icons.share_outlined,
                                gloc.share_label,
                                _handleShare,
                              ),
                              if (widget.onDelete case final onDelete?
                                  when !isReadOnly)
                                RoundMenuItem(
                                  Icons.delete_outline_rounded,
                                  gloc.delete_expense,
                                  onDelete,
                                  destructive: true,
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Editing, the expense is its own title (the form's
                    // header): the page's name is for screen readers only.
                    if (isEdit)
                      Semantics(
                        header: true,
                        label: title,
                        child: const SizedBox.shrink(),
                      )
                    else if (!formTitle)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.group.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!isEdit && !formTitle) const SizedBox(height: 16),
                    if (_changedElsewhere case final change?) ...[
                      _ChangedElsewhereNotice(
                        change: change,
                        onShowTheirs: _showTheirs,
                        onKeepMine: _keepMine,
                        onClose: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // The form at 20, with the title: labels, pills and
                    // fields on one line (the sheet's margin is 20 too).
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ExpenseFormComponent(
                        key: ValueKey(_formGeneration),
                        config: ExpenseFormConfig(
                          initialExpense: _shown,
                          participants: widget.group
                              .getParticipantsByLastUsed(),
                          categories: widget.group.getCategoriesByLastUsed(),
                          tripStartDate: widget.group.startDate,
                          tripEndDate: widget.group.endDate,
                          shouldAutoClose: true,
                          autofocusAmount: widget.autofocusAmount,
                          scrollController: _scroll,
                          fullEdit: true,
                          showGroupHeader: false,
                          showActionsRow: false,
                          currency: widget.group.currency,
                          secondCurrency: widget.group.secondCurrency,
                          defaultSplit: widget.group.defaultSplit,
                          startInSecondCurrency:
                              widget.group.lastExpenseInSecondCurrency,
                          autoLocationEnabled: widget.group.autoLocationEnabled,
                          repeatGroup: widget.group,
                          onRepeatSaved: (edit) => _repeat = edit,
                          onExpenseAdded: (expense) =>
                              widget.onExpenseSaved(expense, _repeat),
                          onCategoryAdded: widget.onCategoryAdded,
                          onParticipantAdded: widget.onParticipantAdded,
                          onDelete: widget.onDelete,
                          onFormValidityChanged: _updateFormValidity,
                          onSaveCallbackChanged: _updateSaveCallback,
                          onVoiceCallbackChanged: _updateVoiceCallback,
                          onScanReceiptCallbackChanged: _updateScanCallback,
                          onScanReceiptFromGalleryCallbackChanged:
                              _updateScanFromGalleryCallback,
                          groupId: widget.group.id,
                          isReadOnly: isReadOnly,
                          editHeader: isEdit,
                          headerGroupName: widget.group.title,
                          kindTitle: formTitle
                              ? ExpenseKindTitleMode.page
                              : ExpenseKindTitleMode.none,
                          onIncomeChanged: (income) =>
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) setState(() => _income = income);
                              }),
                        ),
                      ),
                    ),
                    // Who added it, at the end: details, not the expense.
                    if (isEdit &&
                        syncOrchestrator != null &&
                        widget.group.syncEnabled) ...[
                      const SizedBox(height: 16),
                      ExpenseAuthorshipInfo(
                        orchestrator: syncOrchestrator,
                        group: widget.group,
                        expense: widget.initialExpense!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            StatusBarFade(color: scheme.surfaceContainer),
          ],
        ),
        bottomNavigationBar: isReadOnly
            ? null
            // Toasts rise above the Save bar.
            : ToastClearance(
                child: ColoredBox(
                  // Also under the system navigation bar (edge to edge).
                  color: scheme.surfaceContainer,
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    padding: EdgeInsets.only(bottom: viewInsetsBottom),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: ExpenseFormActionsWidget(
                          onSave: _isFormValid ? _handleSave : null,
                          isFormValid: _isFormValid,
                          isEdit: isEdit,
                          income: _income,
                          showExpandButton: false,
                          showVoiceButton: !isEdit,
                          onVoiceTap: _voiceCallback,
                          onScanReceipt: _scanCallback,
                          onScanReceiptFromGallery: _scanFromGalleryCallback,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// What a sync did to the open expense: [expense] is the other phone's
/// copy, null when it deleted it; [from] its device name.
class _ChangedElsewhere {
  final ExpenseDetails? expense;
  final String? from;

  const _ChangedElsewhere(this.expense, this.from);
}

/// At the top of the form: "Pixel 9 just changed this expense" (Show
/// theirs / Keep mine), or "… deleted this expense" (Close / Keep it).
class _ChangedElsewhereNotice extends StatelessWidget {
  final _ChangedElsewhere change;
  final VoidCallback onShowTheirs;
  final VoidCallback onKeepMine;
  final VoidCallback onClose;

  const _ChangedElsewhereNotice({
    required this.change,
    required this.onShowTheirs,
    required this.onKeepMine,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final from = (change.from == null || change.from!.isEmpty)
        ? gloc.sync_unknown_device
        : change.from!;
    final deleted = change.expense == null;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  deleted ? Icons.delete_outline : Icons.sync_rounded,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    deleted
                        ? gloc.expense_deleted_elsewhere(from)
                        : gloc.expense_changed_elsewhere(from),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                children: deleted
                    ? [
                        TextButton(
                          onPressed: onKeepMine,
                          child: Text(gloc.expense_keep_it),
                        ),
                        TextButton(
                          onPressed: onClose,
                          child: Text(gloc.expense_close_form),
                        ),
                      ]
                    : [
                        TextButton(
                          onPressed: onKeepMine,
                          child: Text(gloc.expense_keep_mine),
                        ),
                        TextButton(
                          onPressed: onShowTheirs,
                          child: Text(gloc.expense_show_theirs),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
