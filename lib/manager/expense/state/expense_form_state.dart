import 'package:caravella_core/caravella_core.dart';

import 'split_entry.dart';

/// Immutable state class for expense form
/// Contains all form field values and computed validation state
class ExpenseFormState {
  // Form field values
  final ExpenseCategory? category;
  final double? amount;
  final ExpenseParticipant? paidBy;
  final DateTime date;
  final ExpenseLocation? location;
  final String name;
  final String note;
  final List<String> attachments;
  final List<ExpenseParticipant> assignedTo;

  /// Who the expense is split among (ids), null for everyone (#733).
  final List<String>? sharedWith;

  /// The unequal parts being typed (#878), null for equal shares.
  final SplitEntry? split;

  /// Who paid what when several people did (#879), null for [paidBy] alone.
  final PayersEntry? payers;

  /// The group's second currency when [amount] is typed in it; null when
  /// it is in the group's own currency.
  final SecondCurrency? entryCurrency;

  /// Money in (#877): [amount] is typed positive and saved negative.
  final bool income;

  /// How often it repeats (#602), null for never, and its last day.
  final RepeatEvery? repeat;
  final DateTime? repeatUntil;

  // UI state
  final bool isDirty;
  final bool isExpanded;
  final bool isRetrievingLocation;

  // Touched state for validation feedback
  final bool amountTouched;
  final bool nameTouched;
  final bool paidByTouched;
  final bool categoryTouched;

  const ExpenseFormState({
    this.category,
    this.amount,
    this.paidBy,
    required this.date,
    this.location,
    this.name = '',
    this.note = '',
    this.attachments = const [],
    this.assignedTo = const [],
    this.sharedWith,
    this.split,
    this.payers,
    this.entryCurrency,
    this.income = false,
    this.repeat,
    this.repeatUntil,
    this.isDirty = false,
    this.isExpanded = false,
    this.isRetrievingLocation = false,
    this.amountTouched = false,
    this.nameTouched = false,
    this.paidByTouched = false,
    this.categoryTouched = false,
  });

  /// [amount] in the group's currency, which totals and balances count.
  double? get groupAmount => switch ((amount, entryCurrency)) {
    (final a?, final c?) => c.toGroup(a),
    (final a, _) => a,
  };

  /// [groupAmount] as saved: negative for money in (#877).
  double? get signedGroupAmount => switch (groupAmount) {
    final a? when income => -a,
    final a => a,
  };

  /// What the receipt said, when [amount] is in the second currency.
  OriginalAmount? get original => switch ((amount, entryCurrency)) {
    (final a?, final c?) when a > 0 => OriginalAmount(
      amount: a,
      code: c.code,
      symbol: c.symbol,
      rate: c.rate,
    ),
    _ => null,
  };

  /// [amount] in cents of the currency it is typed in, which exact amounts
  /// and payers add up to.
  int get typedCents => ((amount ?? 0) * 100).round();

  bool get isSplitValid => split?.isComplete(typedCents) ?? true;
  bool get arePayersValid => payers?.isComplete(typedCents) ?? true;

  /// Who it is split among and in which parts, as saved. Parts that are all
  /// the same are equal shares, which an app before 2.8 can read too.
  (List<String>?, ExpenseSplit?) splitFor(
    List<ExpenseParticipant> participants,
  ) {
    final split = this.split;
    if (split == null || !isSplitValid) return (sharedWith, null);
    if (!split.isEven && split.parts.values.toSet().length > 1) {
      return (null, ExpenseSplit(split.mode, split.parts));
    }
    final ids = [
      for (final p in participants)
        if (split.parts.containsKey(p.id)) p.id,
    ];
    return (ids.length == participants.length ? null : ids, null);
  }

  /// What each one paid, as saved; null when it is one person.
  Map<String, int>? get payersToSave =>
      (payers?.typed.length ?? 0) < 2 || !arePayersValid
      ? null
      : payers!.amounts(typedCents);

  /// The expense as it stands, to say each one's part before it is saved.
  /// Null until there is an amount and who paid.
  ExpenseDetails? preview(List<ExpenseParticipant> participants) {
    final by = paidBy;
    if (by == null || !isAmountValid) return null;
    final (who, parts) = splitFor(participants);
    return ExpenseDetails(
      id: '',
      category: category ?? ExpenseCategory(name: ''),
      amount: signedGroupAmount,
      paidBy: by,
      date: date,
      sharedWith: who,
      split: parts,
      payers: payersToSave,
    );
  }

  // Computed validation state
  bool get isNameValid => name.trim().isNotEmpty;
  bool get isAmountValid => amount != null && amount! > 0;
  bool get isPaidByValid => paidBy != null;
  bool isCategoryValid(List<ExpenseCategory> categories) =>
      categories.isEmpty || category != null;

  bool isFormValid(List<ExpenseCategory> categories) =>
      isNameValid &&
      isAmountValid &&
      isPaidByValid &&
      isSplitValid &&
      arePayersValid &&
      isCategoryValid(categories);

  // Factory for creating initial state
  factory ExpenseFormState.initial({
    required List<ExpenseParticipant> participants,
    required List<ExpenseCategory> categories,
    SecondCurrency? entryCurrency,
    GroupSplit? defaultSplit,
  }) {
    final split = defaultSplit?.among(participants);
    return ExpenseFormState(
      date: DateTime.now(),
      entryCurrency: entryCurrency,
      split: split == null ? null : SplitEntry(split.mode, split.parts),
      paidBy: participants.isNotEmpty ? participants.first : null,
      category: categories.isNotEmpty ? categories.first : null,
    );
  }

  // Factory for creating state from existing expense
  factory ExpenseFormState.fromExpense(
    ExpenseDetails expense,
    List<ExpenseCategory> categories, {
    RecurringExpense? recurring,
  }) {
    final typed =
        ((expense.original?.amount ?? expense.amount?.abs() ?? 0) * 100)
            .round();
    return ExpenseFormState(
      category: categories.firstWhere(
        (c) => c.id == expense.category.id,
        orElse: () => categories.isNotEmpty
            ? categories.first
            : ExpenseCategory(name: '', id: '', createdAt: DateTime(2000)),
      ),
      // An expense entered in the second currency is edited in it, at the
      // rate it was entered with.
      // Money in is stored negative and typed positive (#877).
      amount: expense.original?.amount ?? expense.amount?.abs(),
      entryCurrency: expense.original?.currency,
      income: expense.isIncome,
      repeat: recurring?.every,
      repeatUntil: recurring?.until,
      paidBy: expense.paidBy,
      date: expense.date,
      location: expense.location,
      name: expense.name ?? '',
      note: expense.note ?? '',
      attachments: List.from(expense.attachments),
      sharedWith: expense.sharedWith,
      split: switch (expense.split) {
        final split? => SplitEntry.of(split, typed),
        null => null,
      },
      // Brought to the total, as for SplitEntry.of.
      payers: switch (expense.payers) {
        final payers? => PayersEntry(
          typed > 0 ? allocateCents(typed, payers) : payers,
        ),
        null => null,
      },
    );
  }

  // CopyWith method for immutable updates
  ExpenseFormState copyWith({
    ExpenseCategory? category,
    double? amount,
    ExpenseParticipant? paidBy,
    DateTime? date,
    ExpenseLocation? location,
    String? name,
    String? note,
    List<String>? attachments,
    List<ExpenseParticipant>? assignedTo,
    Object? sharedWith = _notProvided,
    Object? split = _notProvided,
    Object? payers = _notProvided,
    Object? entryCurrency = _notProvided,
    bool? income,
    Object? repeat = _notProvided,
    Object? repeatUntil = _notProvided,
    bool? isDirty,
    bool? isExpanded,
    bool? isRetrievingLocation,
    bool? amountTouched,
    bool? nameTouched,
    bool? paidByTouched,
    bool? categoryTouched,
  }) {
    return ExpenseFormState(
      category: category ?? this.category,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      date: date ?? this.date,
      location: location ?? this.location,
      name: name ?? this.name,
      note: note ?? this.note,
      attachments: attachments ?? this.attachments,
      assignedTo: assignedTo ?? this.assignedTo,
      sharedWith: sharedWith == _notProvided
          ? this.sharedWith
          : sharedWith as List<String>?,
      split: split == _notProvided ? this.split : split as SplitEntry?,
      payers: payers == _notProvided ? this.payers : payers as PayersEntry?,
      entryCurrency: entryCurrency == _notProvided
          ? this.entryCurrency
          : entryCurrency as SecondCurrency?,
      income: income ?? this.income,
      repeat: repeat == _notProvided ? this.repeat : repeat as RepeatEvery?,
      repeatUntil: repeatUntil == _notProvided
          ? this.repeatUntil
          : repeatUntil as DateTime?,
      isDirty: isDirty ?? this.isDirty,
      isExpanded: isExpanded ?? this.isExpanded,
      isRetrievingLocation: isRetrievingLocation ?? this.isRetrievingLocation,
      amountTouched: amountTouched ?? this.amountTouched,
      nameTouched: nameTouched ?? this.nameTouched,
      paidByTouched: paidByTouched ?? this.paidByTouched,
      categoryTouched: categoryTouched ?? this.categoryTouched,
    );
  }

  static const Object _notProvided = Object();
}
