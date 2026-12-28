import '../../model/expense_details.dart';
import '../../model/expense_group.dart';
import '../../model/group_settlements.dart';
import '../../model/settle_payment.dart';

/// The days a report covers: the whole group, or from [from] to [to],
/// both days included.
class ReportPeriod {
  /// The first day, or null for the whole group.
  final DateTime? from;

  /// The last day, included; null for the whole group.
  final DateTime? to;

  const ReportPeriod.all() : from = null, to = null;

  ReportPeriod.range(DateTime from, DateTime to)
    : from = DateTime(from.year, from.month, from.day),
      to = DateTime(to.year, to.month, to.day);

  /// The calendar month [month] of [year].
  ReportPeriod.month(int year, int month)
    : from = DateTime(year, month),
      to = DateTime(year, month + 1, 0);

  bool get isAll => from == null;

  /// Whether this is one whole calendar month.
  bool get isMonth =>
      from != null &&
      from!.day == 1 &&
      to == DateTime(from!.year, from!.month + 1, 0);

  bool contains(DateTime date) {
    if (from == null || to == null) return true;
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(from!) && !day.isAfter(to!);
  }

  /// The months [group] has expenses or payments in, oldest first, each
  /// as the first day of the month.
  static List<DateTime> monthsOf(ExpenseGroup group) {
    final months = <DateTime>{
      for (final e in group.expenses) DateTime(e.date.year, e.date.month),
      for (final p in group.payments) DateTime(p.date.year, p.date.month),
    };
    return months.toList()..sort();
  }

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// One person's line in a report's summary.
class ReportPerson {
  final String id;
  final String name;

  /// What they paid for expenses in the period.
  final double paid;

  /// Their share of the period's expenses.
  final double share;

  /// What they still get back (positive) or owe (negative) for the
  /// period, payments made counted, to the cent as in Settle up.
  final double balance;

  const ReportPerson({
    required this.id,
    required this.name,
    required this.paid,
    required this.share,
    required this.balance,
  });
}

/// A category's total in a report.
class ReportCategory {
  final String name;
  final double total;

  const ReportCategory(this.name, this.total);
}

/// What a group's PDF report says (#870), for the expenses and payments in
/// [period]: totals, each person's part, who pays whom, the expenses and
/// the categories. Balances and Settle up count only that period.
class GroupReport {
  /// The group with only the period's expenses and payments.
  final ExpenseGroup group;
  final ReportPeriod period;

  /// The period's expenses, oldest first.
  final List<ExpenseDetails> expenses;

  /// The period's payments made in Settle up, oldest first.
  final List<SettlePayment> payments;

  /// Everyone with an expense, a share or a payment in the period, in the
  /// group's order.
  final List<ReportPerson> people;

  /// The payments still to make, as in Settle up.
  final List<Settlement> settleUp;

  /// Per category, largest first.
  final List<ReportCategory> categories;

  const GroupReport._({
    required this.group,
    required this.period,
    required this.expenses,
    required this.payments,
    required this.people,
    required this.settleUp,
    required this.categories,
  });

  factory GroupReport.build(ExpenseGroup source, ReportPeriod period) {
    final expenses = [
      for (final e in source.expenses)
        if (period.contains(e.date)) e,
    ]..sort((a, b) => a.date.compareTo(b.date));
    final payments = [
      for (final p in source.payments)
        if (period.contains(p.date)) p,
    ]..sort((a, b) => a.date.compareTo(b.date));
    final group = source.copyWith(expenses: expenses, payments: payments);

    final paid = <String, double>{};
    final share = <String, double>{};
    final byCategory = <String, double>{};
    final names = <String, String>{};
    for (final e in expenses) {
      final amount = e.amount;
      if (amount == null) continue;
      for (final p in e.paidCents(group.participants).entries) {
        paid[p.key] = (paid[p.key] ?? 0) + p.value / 100;
      }
      for (final p in e.sharesAmong(group.participants).entries) {
        share[p.key] = (share[p.key] ?? 0) + p.value;
      }
      // Categories count spending only, as the statistics do (#877).
      if (e.isIncome) continue;
      byCategory[e.category.id] = (byCategory[e.category.id] ?? 0) + amount;
      names[e.category.id] = e.category.name;
    }
    final paying = {
      for (final p in payments) ...[p.fromId, p.toId],
    };
    final balances = outstandingBalances(group);
    final people = [
      for (final p in group.participants)
        if (paid.containsKey(p.id) ||
            share.containsKey(p.id) ||
            paying.contains(p.id))
          ReportPerson(
            id: p.id,
            name: p.name,
            paid: paid[p.id] ?? 0,
            share: share[p.id] ?? 0,
            balance: balances[p.id] ?? 0,
          ),
    ];
    final categories = [
      for (final e in byCategory.entries)
        ReportCategory(names[e.key]!, e.value),
    ]..sort((a, b) => b.total.compareTo(a.total));

    return GroupReport._(
      group: group,
      period: period,
      expenses: expenses,
      payments: payments,
      people: people,
      settleUp: computeSettlements(group),
      categories: categories,
    );
  }

  /// What the period's expenses add up to, money in (#877) taken off: the
  /// group's Total.
  double get total => group.getTotalExpenses();

  /// What was spent in the period: money in left out, so it matches the
  /// categories.
  double get spent =>
      expenses.fold(0.0, (sum, e) => e.isIncome ? sum : sum + (e.amount ?? 0));

  /// The money that came back in the period (#877), as a positive amount.
  double get moneyIn =>
      expenses.fold(0.0, (sum, e) => e.isIncome ? sum - e.amount! : sum);

  /// Whether nothing happened in the period.
  bool get isEmpty => expenses.isEmpty && payments.isEmpty;

  /// The period's attachments (receipts, photos, PDFs), all expenses.
  int get attachmentCount =>
      expenses.fold(0, (n, e) => n + e.attachments.length);

  /// The name of the participant [id], or [id] when they left the group.
  String nameOf(String id) {
    for (final p in group.participants) {
      if (p.id == id) return p.name;
    }
    return id;
  }
}
