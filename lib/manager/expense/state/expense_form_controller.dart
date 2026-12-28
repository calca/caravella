import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'expense_form_state.dart';
import 'split_entry.dart';
import '../validation/expense_validation_service.dart';

/// Controller for expense form that manages all TextEditingControllers,
/// FocusNodes, and state updates
class ExpenseFormController extends ChangeNotifier {
  // Text editing controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  // Focus nodes
  final FocusNode nameFocus = FocusNode();
  final FocusNode amountFocus = FocusNode();
  final FocusNode locationFocus = FocusNode();
  final FocusNode noteFocus = FocusNode();

  // Keys for scroll coordination
  final GlobalKey amountFieldKey = GlobalKey();
  final GlobalKey nameFieldKey = GlobalKey();
  final GlobalKey locationFieldKey = GlobalKey();
  final GlobalKey noteFieldKey = GlobalKey();

  // Current state
  ExpenseFormState _state;
  List<ExpenseCategory> _categories;
  bool _isInitializing = true;

  /// How the group usually splits its expenses (#878).
  final GroupSplit? defaultSplit;

  ExpenseFormController({
    required ExpenseFormState initialState,
    required List<ExpenseCategory> categories,
    this.defaultSplit,
  }) : _state = initialState,
       _categories = List.from(categories) {
    _initializeFromState();
    _setupListeners();
  }

  // Getters
  ExpenseFormState get state => _state;
  List<ExpenseCategory> get categories => _categories;
  bool get isInitializing => _isInitializing;
  bool get isFormValid =>
      ExpenseValidationService.isFormValid(_state, _categories);

  // Field validation getters
  bool get isAmountValid =>
      ExpenseValidationService.isAmountValid(state.amount);
  bool get isPaidByValid =>
      ExpenseValidationService.isPaidByValid(state.paidBy);
  bool isCategoryValid(bool noCategoriesExist) =>
      ExpenseValidationService.isCategoryValid(
        _state.category,
        noCategoriesExist ? [] : _categories,
      );
  bool get isNameValid => _state.name.trim().isNotEmpty;

  // Touch state getters
  bool get amountTouched => _state.amountTouched;
  bool get nameTouched => _state.nameTouched;
  bool get paidByTouched => _state.paidByTouched;
  bool get categoryTouched => _state.categoryTouched;

  // Expansion state
  bool get isExpanded => _state.isExpanded;

  // Parse amount helper
  double? parseLocalizedAmount(String input) =>
      ExpenseValidationService.parseAmount(input);

  /// [amount] as the amount field shows it: no decimals for whole
  /// amounts, otherwise always two ("54.50", not "54.5").
  static String formatAmountForInput(
    double amount, {
    String decimalSeparator = '.',
  }) => amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2).replaceAll('.', decimalSeparator);

  // Initialize controllers from state
  void _initializeFromState() {
    nameController.text = _state.name;
    amountController.text = _state.amount != null && _state.amount! > 0
        ? formatAmountForInput(_state.amount!)
        : '';
    noteController.text = _state.note;
  }

  // Setup listeners for text changes
  void _setupListeners() {
    nameController.addListener(_onNameChanged);
    amountController.addListener(_onAmountChanged);
    noteController.addListener(_onNoteChanged);

    amountFocus.addListener(_onAmountFocusChanged);
    nameFocus.addListener(_onNameFocusChanged);
  }

  // TextEditingController also notifies on selection/composing-only changes
  // (e.g. the cursor placed by autofocus, or IME composing updates), so each
  // listener only reacts when the field's value actually differs from state —
  // otherwise just opening an existing expense would mark the form dirty.
  void _onNameChanged() {
    if (_isInitializing || nameController.text == _state.name) return;
    _updateState(_state.copyWith(name: nameController.text, isDirty: true));
  }

  void _onAmountChanged() {
    if (_isInitializing) return;
    final amount = ExpenseValidationService.parseAmount(amountController.text);
    if (amount == _state.amount) return;
    final next = _state.copyWith(amount: amount, isDirty: true);
    // Who has no typed part of the split follows the new amount.
    _updateState(next.copyWith(split: next.split?.balanced(next.typedCents)));
  }

  void _onNoteChanged() {
    if (_isInitializing || noteController.text == _state.note) return;
    _updateState(_state.copyWith(note: noteController.text, isDirty: true));
  }

  void _onAmountFocusChanged() {
    // Mark the field as touched only once it loses focus (blur), so the
    // error styling doesn't flash on the initial autofocus before the user
    // has had a chance to enter a value.
    if (!amountFocus.hasFocus && !_state.amountTouched) {
      _updateState(_state.copyWith(amountTouched: true));
    }
  }

  void _onNameFocusChanged() {
    if (!nameFocus.hasFocus && !_state.nameTouched) {
      _updateState(_state.copyWith(nameTouched: true));
    }
  }

  /// Money in (#877) or an expense: the same fields, the amount saved
  /// negative for money in.
  void setIncome(bool income) {
    if (income == _state.income) return;
    _updateState(_state.copyWith(income: income, isDirty: true));
  }

  /// Types the amount in [currency] (the group's second one) or, with
  /// null, in the group's own. The typed number stays as it is.
  void setEntryCurrency(SecondCurrency? currency) {
    if (currency == _state.entryCurrency) return;
    _updateState(_state.copyWith(entryCurrency: currency, isDirty: true));
  }

  // State update methods
  void _updateState(ExpenseFormState newState) {
    _state = newState;
    notifyListeners();
  }

  void updateCategory(ExpenseCategory? category) {
    _updateState(
      _state.copyWith(
        category: category,
        categoryTouched: true,
        isDirty: !_isInitializing,
      ),
    );
  }

  void updatePaidBy(ExpenseParticipant? paidBy) {
    LoggerService.info(
      'Updating paidBy participant: ${paidBy?.name} (ID: ${paidBy?.id})',
      name: 'expense.controller',
    );

    _updateState(
      _state.copyWith(
        paidBy: paidBy,
        paidByTouched: true,
        isDirty: !_isInitializing,
      ),
    );

    LoggerService.info(
      'Updated paidBy successfully. Form now valid: $isFormValid',
      name: 'expense.controller',
    );
  }

  /// Who the expense is split among (ids), null for everyone (#733).
  void updateSharedWith(List<String>? ids) {
    _updateState(_state.copyWith(sharedWith: ids, isDirty: !_isInitializing));
  }

  /// How the expense is split (#878): null for equal shares. The people it
  /// was for, and the parts once they add up, carry over.
  void setSplitMode(SplitMode? mode, List<ExpenseParticipant> participants) {
    final split = _state.split;
    if (mode == split?.mode) return;
    final List<String>? who;
    final SplitEntry? next;
    if (mode == null) {
      final ids = [
        for (final p in participants)
          if (split!.ids.contains(p.id)) p.id,
      ];
      who = ids.isEmpty || ids.length == participants.length ? null : ids;
      next = null;
    } else {
      who = null;
      final among = ExpenseDetails.splitOf(_state.sharedWith, participants);
      // From equal shares, the group's own parts for the people it is for.
      final usual = defaultSplit?.mode == mode
          ? defaultSplit!.among(among)
          : null;
      next = split != null
          ? split.inMode(mode, _state.typedCents)
          : mode == SplitMode.shares
          ? SplitEntry(mode, usual?.parts ?? {for (final p in among) p.id: 100})
          // The rest goes to everyone until a part is typed: it adds up from
          // the start.
          : SplitEntry(
              mode,
              const {},
              usual?.parts ?? {for (final p in among) p.id: 1},
            ).balanced(_state.typedCents);
    }
    _updateState(
      _state.copyWith(sharedWith: who, split: next, isDirty: !_isInitializing),
    );
  }

  /// [id]'s part of the split, in hundredths.
  void updateSplitPart(String id, int part) {
    final split = _state.split;
    if (split == null || (split.parts[id] ?? 0) == part) return;
    _updateState(
      _state.copyWith(
        split: split.withPart(id, part),
        isDirty: !_isInitializing,
      ),
    );
  }

  /// What [id] owes as typed (percent or amounts), null for their part of
  /// the rest. Typed over equal shares it makes them exact amounts.
  void typeSplitPart(
    String id,
    int? part,
    List<ExpenseParticipant> participants,
  ) {
    if (_state.split == null) {
      if (part == null || part <= 0) return;
      setSplitMode(SplitMode.amounts, participants);
    }
    _updateState(
      _state.copyWith(
        split: _state.split!.typed(id, part, _state.typedCents),
        isDirty: !_isInitializing,
      ),
    );
  }

  /// Takes [id] in the split, or out of it; somebody always stays.
  void toggleSplitPerson(String id, List<ExpenseParticipant> participants) {
    final split = _state.split;
    if (split != null) {
      final next = split.toggled(id, _state.typedCents);
      if (identical(next, split)) return;
      _updateState(_state.copyWith(split: next, isDirty: !_isInitializing));
      return;
    }
    final among = {
      for (final p in ExpenseDetails.splitOf(_state.sharedWith, participants))
        p.id,
    };
    if (!among.remove(id)) among.add(id);
    if (among.isEmpty) return;
    updateSharedWith(
      among.length == participants.length
          ? null
          : [
              for (final p in participants)
                if (among.contains(p.id)) p.id,
            ],
    );
  }

  /// Once "For whom" is closed: percent or amounts chosen with nothing typed
  /// are equal shares.
  void settleSplit(List<ExpenseParticipant> participants) {
    if (_state.split?.isEven ?? false) setSplitMode(null, participants);
  }

  /// Several people paid (#879), starting from who paid so far; off, only
  /// the first of them did.
  void setSeveralPayers(bool several) {
    final by = _state.paidBy;
    if (several == (_state.payers != null) || by == null) return;
    _updateState(
      _state.copyWith(
        payers: several ? PayersEntry({by.id: null}) : null,
        // Opening it changes nothing yet.
        isDirty:
            _state.isDirty || (!several && _state.payers!.typed.length > 1),
      ),
    );
  }

  /// Adds [p] to who paid, or takes them off.
  void togglePayer(
    ExpenseParticipant p,
    List<ExpenseParticipant> participants,
  ) {
    final payers = _state.payers?.toggled(p.id);
    if (payers == null || identical(payers, _state.payers)) return;
    _setPayers(payers, participants);
  }

  /// What [id] paid in cents; null for their part of the rest.
  void updatePayerAmount(
    String id,
    int? cents,
    List<ExpenseParticipant> participants,
  ) {
    final payers = _state.payers;
    if (payers == null || payers.typed[id] == cents) return;
    _setPayers(payers.withAmount(id, cents), participants);
  }

  void _setPayers(PayersEntry payers, List<ExpenseParticipant> participants) {
    // Whoever keeps being shown alone is still one of them.
    final by = payers.typed.containsKey(_state.paidBy?.id)
        ? null
        : participants.where((p) => payers.typed.containsKey(p.id)).firstOrNull;
    _updateState(
      _state.copyWith(payers: payers, paidBy: by, isDirty: !_isInitializing),
    );
  }

  /// How often the expense repeats (#602), null for never.
  void updateRepeat(RepeatEvery? every, DateTime? until) {
    if (every == _state.repeat && until == _state.repeatUntil) return;
    _updateState(
      _state.copyWith(
        repeat: every,
        repeatUntil: every == null ? null : until,
        isDirty: !_isInitializing,
      ),
    );
  }

  void updateDate(DateTime date) {
    _updateState(_state.copyWith(date: date, isDirty: !_isInitializing));
  }

  /// [byUser] false for the place filled in automatically on opening: it
  /// is not something the user would lose, so it doesn't ask to discard.
  void updateLocation(ExpenseLocation? location, {bool byUser = true}) {
    _updateState(
      _state.copyWith(
        location: location,
        isDirty: byUser ? !_isInitializing : _state.isDirty,
      ),
    );
  }

  void setLocationRetrieving(bool isRetrieving) {
    _updateState(_state.copyWith(isRetrievingLocation: isRetrieving));
  }

  void updateAssignedTo(List<ExpenseParticipant> assignedTo) {
    _updateState(
      _state.copyWith(assignedTo: assignedTo, isDirty: !_isInitializing),
    );
  }

  void addAttachment(String path) {
    final newAttachments = List<String>.from(_state.attachments)..add(path);
    _updateState(
      _state.copyWith(attachments: newAttachments, isDirty: !_isInitializing),
    );
  }

  void removeAttachment(int index) {
    final newAttachments = List<String>.from(_state.attachments)
      ..removeAt(index);
    _updateState(
      _state.copyWith(attachments: newAttachments, isDirty: !_isInitializing),
    );
  }

  void addCategory(ExpenseCategory category) {
    _categories.add(category);
    _updateState(
      _state.copyWith(category: category, isDirty: !_isInitializing),
    );
  }

  void expandForm() {
    _updateState(_state.copyWith(isExpanded: true));
  }

  void finishInitialization() {
    _isInitializing = false;
    _updateState(_state.copyWith(isDirty: false));
  }

  void markDirty() {
    if (!_isInitializing) {
      _updateState(_state.copyWith(isDirty: true));
    }
  }

  /// Fills the amount (when positive) and the name (when not empty) as if
  /// typed, e.g. from a scanned receipt or a voice note.
  void fillAmountAndName({
    double? amount,
    String? name,
    String decimalSeparator = '.',
  }) {
    if (amount != null && amount > 0) {
      amountController.text = formatAmountForInput(
        amount,
        decimalSeparator: decimalSeparator,
      );
    }
    if (name != null && name.isNotEmpty) nameController.text = name;
  }

  // Reset form state
  void reset({
    required List<ExpenseParticipant> participants,
    required List<ExpenseCategory> categories,
  }) {
    _categories = List.from(categories);
    _state = ExpenseFormState.initial(
      participants: participants,
      categories: categories,
      // The next expense starts in the currency of the last one.
      entryCurrency: _state.entryCurrency,
      defaultSplit: defaultSplit,
    );
    _initializeFromState();
    _isInitializing = false;
    notifyListeners();
  }

  // Load existing expense
  void loadExpense(ExpenseDetails expense) {
    _state = ExpenseFormState.fromExpense(expense, _categories);
    _initializeFromState();
    notifyListeners();
  }

  @override
  void dispose() {
    nameController.removeListener(_onNameChanged);
    amountController.removeListener(_onAmountChanged);
    noteController.removeListener(_onNoteChanged);
    amountFocus.removeListener(_onAmountFocusChanged);
    nameFocus.removeListener(_onNameFocusChanged);

    nameController.dispose();
    amountController.dispose();
    noteController.dispose();

    nameFocus.dispose();
    amountFocus.dispose();
    locationFocus.dispose();
    noteFocus.dispose();

    super.dispose();
  }
}
