import '../../model/expense_category.dart';
import '../../model/expense_details.dart';
import '../../model/expense_group.dart';
import '../../model/expense_participant.dart';
import '../../model/settle_payment.dart';

/// A group read from another app's file, before it is created (#818): its
/// people, categories, expenses and repayments, and what couldn't be taken
/// as it was, for the preview to say.
class ImportDraft {
  final List<ExpenseParticipant> participants;
  final List<ExpenseCategory> categories;
  final List<ExpenseDetails> expenses;
  final List<SettlePayment> payments;

  /// The currency the file is in, as a code ("EUR"), when it says.
  final String? currencyCode;

  /// Rows left out: no amount or date, or not an expense.
  final int skippedRows;

  /// Rows in another currency than [currencyCode], left out: the file
  /// doesn't convert them.
  final int otherCurrencyRows;

  /// Expenses shared unequally, each made into one expense per person
  /// (balances stay the same).
  final int splitIntoParts;

  /// Expenses paid by more than one person: balances stay the same, the
  /// total may not.
  final int severalPayers;

  /// Rows that came in as money in (#877): a refund, a deposit back.
  final int incomeRows;

  const ImportDraft({
    required this.participants,
    required this.categories,
    required this.expenses,
    this.payments = const [],
    this.currencyCode,
    this.skippedRows = 0,
    this.otherCurrencyRows = 0,
    this.splitIntoParts = 0,
    this.severalPayers = 0,
    this.incomeRows = 0,
  });

  /// The total of the expenses, net of money in.
  double get total => expenses.fold(0, (sum, e) => sum + (e.amount ?? 0));

  /// The first and last day of the expenses, or null without any.
  (DateTime, DateTime)? get dates {
    if (expenses.isEmpty) return null;
    final days = [for (final e in expenses) e.date]..sort();
    return (days.first, days.last);
  }

  /// The group to create, titled [title], in [currency] (a symbol, as
  /// groups keep it) with its [currencyCode]. No start and end dates: the
  /// group may go on.
  ExpenseGroup toGroup({
    required String title,
    required String currency,
    String? currencyCode,
  }) {
    return ExpenseGroup(
      title: title,
      currency: currency,
      currencyCode: currencyCode,
      participants: participants,
      categories: categories,
      expenses: [...expenses]..sort((a, b) => a.date.compareTo(b.date)),
      payments: payments,
      timestamp: DateTime.now(),
    );
  }
}

/// Builds the people and categories of a draft by name, once each.
class ImportNames {
  final _people = <String, ExpenseParticipant>{};
  final _categories = <String, ExpenseCategory>{};

  /// The person called [name] (trimmed; the same name gives the same one).
  ExpenseParticipant person(String name) => _people.putIfAbsent(
    name.trim(),
    () => ExpenseParticipant(name: name.trim()),
  );

  /// The category called [name], or [fallback] when it is empty.
  ExpenseCategory category(String name, {required String fallback}) {
    final n = name.trim().isEmpty ? fallback : name.trim();
    return _categories.putIfAbsent(n, () => ExpenseCategory(name: n));
  }

  List<ExpenseParticipant> get people => _people.values.toList();
  List<ExpenseCategory> get categories => _categories.values.toList();
}
