import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import '../state/expense_form_state.dart';
import '../widgets/expense_kind.dart';

/// Everything [ExpenseFormComponent] needs: the expense and group, the
/// callbacks and how the form shows.
class ExpenseFormConfig {
  // Core data
  final ExpenseDetails? initialExpense;
  final List<ExpenseParticipant> participants;
  final List<ExpenseCategory> categories;
  final String groupId;

  // Callbacks
  final Function(ExpenseDetails) onExpenseAdded;
  final Function(String) onCategoryAdded;
  final Function(String)? onParticipantAdded;
  final VoidCallback? onDelete;

  /// Called right before [onExpenseAdded] with how the expense repeats
  /// (#602), null when that didn't change.
  final void Function(RepeatEdit?)? onRepeatSaved;
  final void Function(ExpenseFormState)? onExpand;
  final void Function(bool)? onFormValidityChanged;
  final void Function(VoidCallback?)? onSaveCallbackChanged;
  final void Function(VoidCallback?)? onVoiceCallbackChanged;
  final void Function(VoidCallback?)? onScanReceiptCallbackChanged;
  final void Function(VoidCallback?)? onScanReceiptFromGalleryCallbackChanged;

  // Display options
  final bool fullEdit;
  final bool showGroupHeader;
  final bool showActionsRow;
  final bool shouldAutoClose;

  /// Whether a new expense starts with the keyboard on the amount. Off when
  /// the page opens from the quick-add sheet's "More details": the amount is
  /// already there and the user came for the date, place or note.
  final bool autofocusAmount;

  /// The expense page's header (an expense being edited or looked at): the
  /// group and date on a line, the description as the title, the amount at
  /// the start with its currency after, who paid and each one's share; and
  /// Save only once something changed ([onFormValidityChanged] reports the
  /// form valid only then).
  final bool editHeader;

  /// The group's name on [editHeader]'s first line. Not [groupTitle], which
  /// also names the folder new attachments are saved in.
  final String? headerGroupName;

  /// Where a new expense shows "New expense ▾", which turns it into money
  /// in (#877).
  final ExpenseKindTitleMode kindTitle;

  /// Whether the form is money in, each time it changes: the Add button
  /// outside the form says so.
  final void Function(bool income)? onIncomeChanged;

  // Group context
  final String? groupTitle;
  final String? currency;

  /// The group's second currency: the amount can be typed in it ("in kr"
  /// under the amount). Null for a group with one currency.
  final SecondCurrency? secondCurrency;

  /// Whether a new expense starts in [secondCurrency]: the group's latest
  /// expense was entered in it.
  final bool startInSecondCurrency;

  /// How the group usually splits its expenses: a new one starts from it
  /// (#878); null for equally.
  final GroupSplit? defaultSplit;

  /// The group, where an expense can be made to repeat (#602); null where
  /// it can't (the quick-add sheet).
  final ExpenseGroup? repeatGroup;
  final DateTime? tripStartDate;
  final DateTime? tripEndDate;
  final String? newlyAddedCategory;

  // Settings
  final bool autoLocationEnabled;
  final bool isReadOnly;

  // Controllers
  final ScrollController? scrollController;

  const ExpenseFormConfig({
    // Core data
    this.initialExpense,
    required this.participants,
    required this.categories,
    required this.groupId,

    // Callbacks
    required this.onExpenseAdded,
    required this.onCategoryAdded,
    this.onParticipantAdded,
    this.onDelete,
    this.onRepeatSaved,
    this.onExpand,
    this.onFormValidityChanged,
    this.onSaveCallbackChanged,
    this.onVoiceCallbackChanged,
    this.onScanReceiptCallbackChanged,
    this.onScanReceiptFromGalleryCallbackChanged,

    // Display options
    this.fullEdit = false,
    this.showGroupHeader = true,
    this.showActionsRow = true,
    this.shouldAutoClose = true,
    this.autofocusAmount = true,
    this.editHeader = false,
    this.headerGroupName,
    this.kindTitle = ExpenseKindTitleMode.none,
    this.onIncomeChanged,

    // Group context
    this.groupTitle,
    this.currency,
    this.secondCurrency,
    this.startInSecondCurrency = false,
    this.defaultSplit,
    this.repeatGroup,
    this.tripStartDate,
    this.tripEndDate,
    this.newlyAddedCategory,

    // Settings
    required this.autoLocationEnabled,
    this.isReadOnly = false,

    // Controllers
    this.scrollController,
  });

  /// Creates a config for creating a new expense
  factory ExpenseFormConfig.create({
    required List<ExpenseParticipant> participants,
    required List<ExpenseCategory> categories,
    required String groupId,
    required Function(ExpenseDetails) onExpenseAdded,
    required Function(String) onCategoryAdded,
    Function(String)? onParticipantAdded,
    required bool autoLocationEnabled,
    String? groupTitle,
    String? currency,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
    String? newlyAddedCategory,
    bool fullEdit = false,
    bool isReadOnly = false,
    ScrollController? scrollController,
    void Function(ExpenseFormState)? onExpand,
    bool showGroupHeader = true,
    bool showActionsRow = true,
    void Function(bool)? onFormValidityChanged,
    void Function(VoidCallback?)? onSaveCallbackChanged,
    void Function(VoidCallback?)? onVoiceCallbackChanged,
    void Function(VoidCallback?)? onScanReceiptCallbackChanged,
    void Function(VoidCallback?)? onScanReceiptFromGalleryCallbackChanged,
  }) {
    return ExpenseFormConfig(
      participants: participants,
      categories: categories,
      groupId: groupId,
      onExpenseAdded: onExpenseAdded,
      onCategoryAdded: onCategoryAdded,
      onParticipantAdded: onParticipantAdded,
      autoLocationEnabled: autoLocationEnabled,
      groupTitle: groupTitle,
      currency: currency,
      tripStartDate: tripStartDate,
      tripEndDate: tripEndDate,
      newlyAddedCategory: newlyAddedCategory,
      fullEdit: fullEdit,
      scrollController: scrollController,
      onExpand: onExpand,
      showGroupHeader: showGroupHeader,
      showActionsRow: showActionsRow,
      onFormValidityChanged: onFormValidityChanged,
      onSaveCallbackChanged: onSaveCallbackChanged,
      onVoiceCallbackChanged: onVoiceCallbackChanged,
      onScanReceiptCallbackChanged: onScanReceiptCallbackChanged,
      onScanReceiptFromGalleryCallbackChanged:
          onScanReceiptFromGalleryCallbackChanged,
      isReadOnly: isReadOnly,
    );
  }

  /// Creates a config for editing an existing expense
  factory ExpenseFormConfig.edit({
    required ExpenseDetails initialExpense,
    required List<ExpenseParticipant> participants,
    required List<ExpenseCategory> categories,
    required String groupId,
    required Function(ExpenseDetails) onExpenseAdded,
    required Function(String) onCategoryAdded,
    Function(String)? onParticipantAdded,
    required bool autoLocationEnabled,
    VoidCallback? onDelete,
    String? groupTitle,
    String? currency,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
    bool shouldAutoClose = true,
    bool isReadOnly = false,
    ScrollController? scrollController,
  }) {
    return ExpenseFormConfig(
      initialExpense: initialExpense,
      participants: participants,
      categories: categories,
      groupId: groupId,
      onExpenseAdded: onExpenseAdded,
      onCategoryAdded: onCategoryAdded,
      onParticipantAdded: onParticipantAdded,
      autoLocationEnabled: autoLocationEnabled,
      onDelete: onDelete,
      groupTitle: groupTitle,
      currency: currency,
      tripStartDate: tripStartDate,
      tripEndDate: tripEndDate,
      shouldAutoClose: shouldAutoClose,
      scrollController: scrollController,
      fullEdit: true,
      showGroupHeader: false,
      isReadOnly: isReadOnly,
    );
  }

  /// How the expense being edited repeats now; null when it doesn't.
  RecurringExpense? get recurring =>
      isEditMode ? repeatGroup?.recurringOf(initialExpense!.id) : null;

  bool get isEditMode =>
      initialExpense?.id != null && initialExpense!.id.isNotEmpty;
  bool get isCreateMode =>
      initialExpense?.id == null || initialExpense!.id.isEmpty;
  bool get hasDeleteAction => onDelete != null;
}
