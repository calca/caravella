import 'package:uuid/uuid.dart';
import 'expense_category.dart';
import 'expense_participant.dart';
import 'expense_location.dart';
import 'expense_author.dart';
import 'expense_split.dart';
import 'second_currency.dart';

class ExpenseDetails {
  final String id;
  final ExpenseCategory category;
  final double? amount;
  final ExpenseParticipant paidBy;
  final DateTime date;
  final String? note;
  final String? name;
  final ExpenseLocation? location;
  final List<String>
  attachments; // Relative paths of the attached files (at most 5)
  final ExpenseAuthor? createdBy;
  final ExpenseAuthor? updatedBy;

  /// Money in (#877): a refund, a deposit returned, a cashback that came
  /// back to the group, stored as a negative [amount]. It is the reverse of
  /// an expense: [paidBy] is who received it (their balance goes down by
  /// all of it) and the people in [splitAmong] get their share back. The
  /// group's net total and the budget count it; charts and category
  /// totals, which show spending, leave it out. [original] stays positive.
  bool get isIncome => (amount ?? 0) < 0;

  /// The receipt's amount when the expense was entered in the group's
  /// second currency; null for one in the group's own. [amount] is always
  /// the group-currency one.
  final OriginalAmount? original;

  /// The ids of the people the expense is split among, in equal shares
  /// (#733); null for everyone in the group, as before 2.6. Use [splitAmong]
  /// to read it against the group's people.
  final List<String>? sharedWith;

  /// The unequal parts it is split in (#878, 2.8); null for equal shares,
  /// among [sharedWith]. With it [sharedWith] is null.
  final ExpenseSplit? split;

  /// What each one paid when several people did (#879, 2.8), by id, in
  /// hundredths of the currency the expense was typed in; null when
  /// [paidBy] paid it all. [paidBy] is then the one who paid the most, for
  /// whoever shows a single person. For money in: what each one received.
  final Map<String, int>? payers;

  ExpenseDetails({
    required this.category,
    required this.amount,
    required this.paidBy,
    required this.date,
    this.note,
    this.name,
    this.location,
    List<String>? attachments,
    String? id,
    this.createdBy,
    this.updatedBy,
    this.original,
    List<String>? sharedWith,
    this.split,
    Map<String, int>? payers,
  }) : id = id ?? const Uuid().v4(),
       attachments = attachments != null ? List.from(attachments) : [],
       payers = payers == null || payers.length < 2
           ? null
           : Map.unmodifiable(payers),
       sharedWith = split != null || sharedWith == null || sharedWith.isEmpty
           ? null
           : List.unmodifiable(sharedWith.toSet());

  /// The people of [participants] the expense is split among: those in
  /// [sharedWith], or with a part of [split], still in the group, in the
  /// group's order, or everyone when it is null or names nobody still
  /// there.
  List<ExpenseParticipant> splitAmong(List<ExpenseParticipant> participants) =>
      splitOf(split?.parts.keys.toList() ?? sharedWith, participants);

  /// Each person's share of [amount], by id: equal, or by [split] in whole
  /// cents. Negative for money in.
  Map<String, double> sharesAmong(List<ExpenseParticipant> participants) {
    final total = amount ?? 0;
    final among = splitAmong(participants);
    if (weightedShares(participants) case final cents?) {
      return {for (final p in among) p.id: (cents[p.id] ?? 0) / 100};
    }
    return {for (final p in among) p.id: total / among.length};
  }

  /// The shares of an unequal [split] in cents; null when they are equal
  /// (or nobody with a part is still in the group).
  Map<String, int>? weightedShares(List<ExpenseParticipant> participants) =>
      _allocated(split?.parts, participants);

  /// Who of [participants] paid, in the group's order.
  List<ExpenseParticipant> payersAmong(List<ExpenseParticipant> participants) {
    final cents = _allocated(payers, participants);
    if (cents == null) return [paidBy];
    return [
      for (final p in participants)
        if (cents.containsKey(p.id)) p,
    ];
  }

  /// What each one paid, by id, in cents: [paidBy] all of it, or each of
  /// [payers]. Negative for money in.
  Map<String, int> paidCents(List<ExpenseParticipant> participants) =>
      _allocated(payers, participants) ??
      {paidBy.id: ((amount ?? 0) * 100).round()};

  Map<String, int>? _allocated(
    Map<String, int>? weights,
    List<ExpenseParticipant> participants,
  ) {
    if (weights == null) return null;
    final here = {
      for (final p in participants)
        p.id: ?weights[p.id],
    };
    if (here.isEmpty) return null;
    return allocateCents(((amount ?? 0) * 100).round(), here);
  }

  /// Whether [participantId] can't leave the group because of this expense:
  /// they paid it, or have a part of their own in it.
  bool dependsOn(String participantId) =>
      paidBy.id == participantId ||
      (payers?.containsKey(participantId) ?? false) ||
      (split?.parts.containsKey(participantId) ?? false);

  /// The people of [participants] an expense with [sharedWith] [ids] is
  /// split among (see [splitAmong]).
  static List<ExpenseParticipant> splitOf(
    List<String>? ids,
    List<ExpenseParticipant> participants,
  ) {
    if (ids == null) return participants;
    final some = [
      for (final p in participants)
        if (ids.contains(p.id)) p,
    ];
    return some.isEmpty ? participants : some;
  }

  /// Whether the expense is split among only some of [participants].
  bool isSplitAmongSome(List<ExpenseParticipant> participants) =>
      splitAmong(participants).length < participants.length;

  factory ExpenseDetails.fromJson(Map<String, dynamic> json) {
    return ExpenseDetails(
      id: json['id'],
      category: ExpenseCategory.fromJson(json['category']),
      amount: json['amount'] != null
          ? (json['amount'] as num).toDouble()
          : null,
      paidBy: ExpenseParticipant.fromJson(json['paidBy']),
      date: DateTime.parse(json['date']),
      note: json['note'],
      name: json['name'],
      location: json['location'] != null
          ? ExpenseLocation.fromJson(json['location'])
          : null,
      attachments: json['attachments'] != null
          ? List<String>.from(json['attachments'])
          : null,
      createdBy: json['createdBy'] != null
          ? ExpenseAuthor.fromJson(json['createdBy'])
          : null,
      updatedBy: json['updatedBy'] != null
          ? ExpenseAuthor.fromJson(json['updatedBy'])
          : null,
      original: OriginalAmount.fromJson(json['original']),
      sharedWith: json['sharedWith'] is List
          ? List<String>.from(json['sharedWith'] as List)
          : null,
      split: ExpenseSplit.fromJson(json['split']),
      payers: ExpenseSplit.partsFromJson(json['payers']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.toJson(),
    if (amount != null) 'amount': amount,
    'paidBy': paidBy.toJson(),
    'date': date.toIso8601String(),
    if (note != null) 'note': note,
    if (name != null) 'name': name,
    if (location != null) 'location': location!.toJson(),
    if (attachments.isNotEmpty) 'attachments': attachments,
    if (createdBy != null) 'createdBy': createdBy!.toJson(),
    if (updatedBy != null) 'updatedBy': updatedBy!.toJson(),
    if (original != null) 'original': original!.toJson(),
    if (sharedWith != null) 'sharedWith': sharedWith,
    if (split != null) 'split': split!.toJson(),
    if (payers != null) 'payers': payers,
  };

  ExpenseDetails copyWith({
    String? id,
    ExpenseCategory? category,
    double? amount,
    ExpenseParticipant? paidBy,
    DateTime? date,
    String? note,
    String? name,
    ExpenseLocation? location,
    List<String>? attachments,
    ExpenseAuthor? createdBy,
    ExpenseAuthor? updatedBy,
    Object? original = _notProvided,
    Object? sharedWith = _notProvided,
    Object? split = _notProvided,
    Object? payers = _notProvided,
  }) {
    return ExpenseDetails(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      date: date ?? this.date,
      note: note ?? this.note,
      name: name ?? this.name,
      location: location ?? this.location,
      attachments: attachments ?? List.from(this.attachments),
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      original: original == _notProvided
          ? this.original
          : original as OriginalAmount?,
      sharedWith: sharedWith == _notProvided
          ? this.sharedWith
          : sharedWith as List<String>?,
      split: split == _notProvided ? this.split : split as ExpenseSplit?,
      payers: payers == _notProvided
          ? this.payers
          : payers as Map<String, int>?,
    );
  }

  // Sentinel value to distinguish between null and not provided
  static const Object _notProvided = Object();
}
