import 'package:uuid/uuid.dart';
import 'expense_details.dart';
import 'expense_participant.dart';
import 'expense_category.dart';
import 'expense_group_type.dart';
import 'group_budget.dart';
import 'group_split.dart';
import 'payout.dart';
import 'recurring_expense.dart';
import 'second_currency.dart';
import 'settle_payment.dart';

class ExpenseGroup {
  final String id;
  final String title;
  final List<ExpenseDetails> expenses;
  final List<ExpenseParticipant> participants;
  final DateTime? startDate;
  final DateTime? endDate;
  final String currency;
  final List<ExpenseCategory> categories;
  final DateTime timestamp;
  final bool pinned;
  final bool archived;
  final String? file;
  final int? color; // Color.value
  final bool notificationEnabled; // Shows the persistent notification
  final ExpenseGroupType? groupType; // Trip, personal, family or other
  final bool autoLocationEnabled;
  final bool
  syncEnabled; // Whether this group is shared/synced with other devices

  /// Payments ticked as paid in Settle up. Not expenses: they only move
  /// balances (see `computeBalances`).
  final List<SettlePayment> payments;

  /// How much the group means to spend, or null for no budget.
  final GroupBudget? budget;

  /// A currency the group also takes expenses in, with its rate to
  /// [currency]; null for one currency only.
  final SecondCurrency? secondCurrency;

  /// [currency]'s ISO code ("USD"), since 2.6: the symbol alone ("\$") is
  /// shared by several currencies. Null for groups made before, whose code
  /// is guessed from the symbol.
  final String? currencyCode;

  /// How each person gets paid (#876), by participant id: PayPal, Revolut,
  /// Satispay, IBAN. Shown in Settle up and added to the reminders.
  final Map<String, List<Payout>> payouts;

  /// How new expenses start split (#878); null for equally among everyone.
  final GroupSplit? defaultSplit;

  /// The expenses that repeat (#602), the ones that ended included.
  final List<RecurringExpense> recurring;

  ExpenseGroup({
    required this.title,
    required this.expenses,
    required this.participants,
    this.startDate,
    this.endDate,
    required this.currency,
    this.categories = const [],
    DateTime? timestamp,
    String? id,
    this.pinned = false,
    this.archived = false,
    this.file,
    this.color,
    this.notificationEnabled = false,
    this.groupType,
    this.autoLocationEnabled = false,
    this.syncEnabled = false,
    this.payments = const [],
    this.budget,
    this.secondCurrency,
    this.currencyCode,
    this.payouts = const {},
    this.defaultSplit,
    this.recurring = const [],
  }) : timestamp = timestamp ?? DateTime.now(),
       id = id ?? const Uuid().v4();

  factory ExpenseGroup.fromJson(Map<String, dynamic> json) {
    return ExpenseGroup(
      id: json['id'],
      title: json['title'],
      expenses:
          (json['expenses'] as List<dynamic>?)
              ?.map((e) => ExpenseDetails.fromJson(e))
              .toList() ??
          [],
      participants:
          (json['participants'] as List<dynamic>?)
              ?.map(
                (p) => ExpenseParticipant.fromJson(p as Map<String, dynamic>),
              )
              .toList() ??
          [],
      startDate: json['startDate'] != null
          ? DateTime.parse(json['startDate'])
          : null,
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
      currency: json['currency'] ?? '€', // Euro when missing
      categories:
          (json['categories'] as List<dynamic>?)
              ?.map((c) => ExpenseCategory.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      pinned: json['pinned'] ?? false,
      archived: json['archived'] ?? false,
      file: json['file'],
      color: json['color'],
      notificationEnabled: json['notificationEnabled'] ?? false,
      groupType: ExpenseGroupType.fromJson(json['groupType']),
      autoLocationEnabled: json['autoLocationEnabled'] ?? false,
      syncEnabled: json['syncEnabled'] ?? false,
      payments:
          (json['payments'] as List<dynamic>?)
              ?.map((p) => SettlePayment.fromJson(p as Map<String, dynamic>))
              .toList() ??
          const [],
      budget: GroupBudget.fromJson(json['budget']),
      secondCurrency: SecondCurrency.fromJson(json['secondCurrency']),
      currencyCode: json['currencyCode'] as String?,
      payouts: payoutsFromJson(json['payouts']),
      defaultSplit: GroupSplit.fromJson(json['defaultSplit']),
      recurring: RecurringExpense.listFromJson(json['recurring']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'participants': participants.map((p) => p.toJson()).toList(),
    'startDate': startDate?.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'currency': currency,
    if (currencyCode != null) 'currencyCode': currencyCode,
    'categories': categories.map((c) => c.toJson()).toList(),
    'timestamp': timestamp.toIso8601String(),
    'pinned': pinned,
    'archived': archived,
    'file': file,
    'color': color,
    'notificationEnabled': notificationEnabled,
    'groupType': groupType?.toJson(),
    'autoLocationEnabled': autoLocationEnabled,
    'syncEnabled': syncEnabled,
    'payments': payments.map((p) => p.toJson()).toList(),
    'budget': budget?.toJson(),
    'secondCurrency': secondCurrency?.toJson(),
    // Always there, even empty: a group without the key comes from an app
    // before 2.7, which doesn't know them (see ConflictResolver).
    'payouts': payoutsToJson(payouts),
    if (defaultSplit != null) 'defaultSplit': defaultSplit!.toJson(),
    if (recurring.isNotEmpty)
      'recurring': [for (final r in recurring) r.toJson()],
  };

  /// The rule [expenseId] repeats with (#602); null when it doesn't, or not
  /// any more. One set on that expense comes before the one that added it.
  RecurringExpense? recurringOf(String expenseId) {
    final rules = activeRecurring;
    return rules.where((r) => r.firstId == expenseId).firstOrNull ??
        rules.where((r) => r.expenseIds.contains(expenseId)).firstOrNull;
  }

  /// The rules that will still add expenses. Of two set on the same expense
  /// (on two phones) only the newer counts.
  late final List<RecurringExpense> activeRecurring = [
    for (final r in recurring)
      if (r.isActive &&
          !recurring.any(
            (o) =>
                o.firstId == r.firstId &&
                o.id != r.id &&
                (o.changedAt > r.changedAt ||
                    (o.changedAt == r.changedAt && o.id.compareTo(r.id) > 0)),
          ))
        r,
  ];

  /// The ids of the expenses that repeat, to mark them in a list.
  late final Set<String> repeatingIds = {
    for (final r in activeRecurring) ...r.expenseIds,
  };

  /// Whether [participantId] can't leave the group: an expense, or one that
  /// repeats, depends on them.
  bool dependsOn(String participantId) =>
      expenses.any((e) => e.dependsOn(participantId)) ||
      activeRecurring.any((r) => r.template.dependsOn(participantId));

  /// Whether [categoryId] is of an expense, or of one that repeats.
  bool usesCategory(String categoryId) =>
      expenses.any((e) => e.category.id == categoryId) ||
      activeRecurring.any((r) => r.template.category.id == categoryId);

  /// How [participantId] gets paid; empty when they haven't said.
  List<Payout> payoutsOf(String participantId) =>
      payouts[participantId] ?? const [];

  ExpenseGroup copyWith({
    String? id,
    String? title,
    List<ExpenseDetails>? expenses,
    List<ExpenseParticipant>? participants,
    DateTime? startDate,
    DateTime? endDate,
    String? currency,
    List<ExpenseCategory>? categories,
    DateTime? timestamp,
    bool? pinned,
    bool? archived,
    bool? notificationEnabled,
    // Special handling for nullable fields that need to support explicit null
    Object? file = _notProvided,
    Object? color = _notProvided,
    Object? groupType = _notProvided,
    bool? autoLocationEnabled,
    bool? syncEnabled,
    List<SettlePayment>? payments,
    Object? budget = _notProvided,
    Object? secondCurrency = _notProvided,
    Object? currencyCode = _notProvided,
    Map<String, List<Payout>>? payouts,
    Object? defaultSplit = _notProvided,
    List<RecurringExpense>? recurring,
  }) {
    return ExpenseGroup(
      id: id ?? this.id,
      title: title ?? this.title,
      expenses: expenses ?? this.expenses,
      participants: participants ?? this.participants,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currency: currency ?? this.currency,
      categories: categories ?? this.categories,
      timestamp: timestamp ?? this.timestamp,
      pinned: pinned ?? this.pinned,
      archived: archived ?? this.archived,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      // Fix: Handle explicit null values correctly for nullable fields
      file: file == _notProvided ? this.file : file as String?,
      color: color == _notProvided ? this.color : color as int?,
      groupType: groupType == _notProvided
          ? this.groupType
          : groupType as ExpenseGroupType?,
      autoLocationEnabled: autoLocationEnabled ?? this.autoLocationEnabled,
      syncEnabled: syncEnabled ?? this.syncEnabled,
      payments: payments ?? this.payments,
      budget: budget == _notProvided ? this.budget : budget as GroupBudget?,
      secondCurrency: secondCurrency == _notProvided
          ? this.secondCurrency
          : secondCurrency as SecondCurrency?,
      currencyCode: currencyCode == _notProvided
          ? this.currencyCode
          : currencyCode as String?,
      payouts: payouts ?? this.payouts,
      defaultSplit: defaultSplit == _notProvided
          ? this.defaultSplit
          : defaultSplit as GroupSplit?,
      recurring: recurring ?? this.recurring,
    );
  }

  // Sentinel value to distinguish between null and not provided
  static const Object _notProvided = Object();

  /// Whether the latest expense (by date) was entered in [secondCurrency]:
  /// the expense form then starts in it.
  bool get lastExpenseInSecondCurrency {
    final second = secondCurrency;
    if (second == null || expenses.isEmpty) return false;
    final latest = expenses.reduce((a, b) => b.date.isAfter(a.date) ? b : a);
    return latest.original?.code == second.code;
  }

  /// Total of the group's expenses, net of any money in (#877, negative
  /// amounts): what the group actually spent.
  double getTotalExpenses() {
    return expenses.fold<double>(
      0,
      (sum, expense) => sum + (expense.amount ?? 0),
    );
  }

  /// The money in of the group (#877), as a positive total: what came back.
  double getIncomeTotal() => expenses
      .where((e) => e.isIncome)
      .fold<double>(0, (sum, e) => sum - e.amount!);

  /// Total per category of the group, keyed by category. Spending only:
  /// money in (#877) has no category of its own.
  Map<ExpenseCategory, double> getCategoryTotals() {
    final totals = <ExpenseCategory, double>{};
    for (final category in categories) {
      totals[category] = expenses
          .where((e) => e.category.id == category.id && !e.isIncome)
          .fold<double>(0.0, (sum, e) => sum + (e.amount ?? 0.0));
    }
    return totals;
  }

  /// Total paid by each participant (keyed by participant id).
  Map<String, double> getParticipantTotals() {
    final totals = <String, double>{};
    for (final p in participants) {
      totals[p.id] = 0.0;
    }
    for (final e in expenses) {
      for (final MapEntry(key: id, value: cents)
          in e.paidCents(participants).entries) {
        totals[id] = (totals[id] ?? 0.0) + cents / 100;
      }
    }
    return totals;
  }

  /// Returns the number of expenses paid by each participant (keyed by participant id).
  Map<String, int> getParticipantActivityCounts() {
    final counts = <String, int>{};
    for (final e in expenses) {
      for (final id in e.payers?.keys ?? [e.paidBy.id]) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Returns the total amount of expenses not associated with any group category.
  double getUncategorizedTotal() {
    final categoryIds = {for (final c in categories) c.id};
    return expenses
        .where((e) => !categoryIds.contains(e.category.id) && !e.isIncome)
        .fold<double>(0.0, (sum, e) => sum + (e.amount ?? 0.0));
  }

  /// Returns the total amount spent today (local date): spending only,
  /// money in (#877) is not spent.
  /// Accepts an optional [reference] date (defaults to [DateTime.now()]) to aid testability.
  double getTodaySpendingSync([DateTime? reference]) {
    if (expenses.isEmpty) return 0.0;
    final now = reference ?? DateTime.now();
    return expenses
        .where(
          (e) =>
              !e.isIncome &&
              e.date.year == now.year &&
              e.date.month == now.month &&
              e.date.day == now.day,
        )
        .fold<double>(0.0, (sum, e) => sum + (e.amount ?? 0.0));
  }

  /// Returns the average amount spent per participant.
  /// Returns 0.0 if there are no participants.
  double getAveragePerParticipant() {
    if (participants.isEmpty) return 0.0;
    return getTotalExpenses() / participants.length;
  }

  /// Returns participants sorted by number of expenses paid (descending).
  /// Participants with zero activity are included at the end.
  List<ExpenseParticipantCount> getParticipantsByActivity() {
    final counts = getParticipantActivityCounts();
    final items = <ExpenseParticipantCount>[];
    final seenIds = <String>{};
    for (final entry in counts.entries) {
      final p = participants.firstWhere(
        (p) => p.id == entry.key,
        orElse: () => ExpenseParticipant(id: entry.key, name: ''),
      );
      if (p.name.isNotEmpty) {
        items.add(ExpenseParticipantCount(p, entry.value));
        seenIds.add(p.id);
      }
    }
    for (final p in participants) {
      if (!seenIds.contains(p.id)) {
        items.add(ExpenseParticipantCount(p, 0));
      }
    }
    items.sort((a, b) => b.count.compareTo(a.count));
    return items;
  }

  /// Returns [participants] ordered by most-recently-used first, based on
  /// the date of the most recent expense each one paid. Participants who
  /// have never paid an expense are appended at the end, in their original
  /// order.
  List<ExpenseParticipant> getParticipantsByLastUsed() {
    final lastUsed = <String, DateTime>{};
    for (final e in expenses) {
      for (final id in e.payers?.keys ?? [e.paidBy.id]) {
        final current = lastUsed[id];
        if (current == null || e.date.isAfter(current)) {
          lastUsed[id] = e.date;
        }
      }
    }
    return _sortByLastUsed(participants, (p) => p.id, lastUsed);
  }

  /// Returns [categories] ordered by most-recently-used first, based on the
  /// date of the most recent expense in that category. Categories never
  /// used are appended at the end, in their original order.
  List<ExpenseCategory> getCategoriesByLastUsed() {
    final lastUsed = <String, DateTime>{};
    for (final e in expenses) {
      final id = e.category.id;
      final current = lastUsed[id];
      if (current == null || e.date.isAfter(current)) {
        lastUsed[id] = e.date;
      }
    }
    return _sortByLastUsed(categories, (c) => c.id, lastUsed);
  }

  /// Sorts [items] by descending [lastUsed] date, keeping never-used items
  /// at the end in their original relative order.
  static List<T> _sortByLastUsed<T>(
    List<T> items,
    String Function(T) idOf,
    Map<String, DateTime> lastUsed,
  ) {
    final indexed = items.asMap().entries.toList();
    indexed.sort((a, b) {
      final aDate = lastUsed[idOf(a.value)];
      final bDate = lastUsed[idOf(b.value)];
      if (aDate != null && bDate != null) {
        final cmp = bDate.compareTo(aDate);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      }
      if (aDate != null) return -1;
      if (bDate != null) return 1;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  static ExpenseGroup empty() {
    return ExpenseGroup(
      title: '',
      expenses: const [],
      participants: const <ExpenseParticipant>[],
      startDate: null,
      endDate: null,
      currency: '€',
      categories: const <ExpenseCategory>[],
      timestamp: DateTime.now(),
      id: const Uuid().v4(),
      pinned: false,
      archived: false,
      file: null,
      color: null,
      notificationEnabled: false,
      groupType: null,
      autoLocationEnabled: false,
      syncEnabled: false,
    );
  }
}

/// Associates an [ExpenseParticipant] with a count of expenses they have paid.
class ExpenseParticipantCount {
  final ExpenseParticipant participant;
  final int count;
  ExpenseParticipantCount(this.participant, this.count);
}
