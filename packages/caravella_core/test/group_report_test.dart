import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// #870: what the PDF report says, for the whole group or a period.
void main() {
  final anna = ExpenseParticipant(name: 'Anna', id: 'anna');
  final luca = ExpenseParticipant(name: 'Luca', id: 'luca');
  final marco = ExpenseParticipant(name: 'Marco', id: 'marco');
  final sara = ExpenseParticipant(name: 'Sara', id: 'sara');
  final food = ExpenseCategory(name: 'Food', id: 'food');
  final stay = ExpenseCategory(name: 'Stay', id: 'stay');

  ExpenseDetails expense(
    String id,
    double amount,
    ExpenseParticipant paidBy,
    DateTime date, {
    ExpenseCategory? category,
    List<String>? sharedWith,
    List<String>? attachments,
  }) => ExpenseDetails(
    id: id,
    name: id,
    category: category ?? food,
    amount: amount,
    paidBy: paidBy,
    date: date,
    sharedWith: sharedWith,
    attachments: attachments,
  );

  ExpenseGroup trip(
    List<ExpenseDetails> expenses, {
    List<SettlePayment> payments = const [],
  }) => ExpenseGroup(
    id: 'trip',
    title: 'Trip',
    currency: '€',
    participants: [anna, luca, marco, sara],
    categories: [food, stay],
    expenses: expenses,
    payments: payments,
    timestamp: DateTime(2026, 7, 1),
  );

  final sample = trip(
    [
      expense('hotel', 300, anna, DateTime(2026, 8, 2), category: stay),
      expense('dinner', 90, marco, DateTime(2026, 8, 3, 21, 30)),
      // Only for Anna and Luca (#733).
      expense(
        'kayak',
        60,
        luca,
        DateTime(2026, 8, 31, 23),
        sharedWith: ['anna', 'luca'],
        attachments: ['/a.jpg', '/b.pdf'],
      ),
      expense('fuel', 40, sara, DateTime(2026, 9, 1)),
    ],
    payments: [
      SettlePayment(
        fromId: 'marco',
        toId: 'anna',
        amount: 50,
        date: DateTime(2026, 8, 20),
      ),
      SettlePayment(
        fromId: 'luca',
        toId: 'anna',
        amount: 10,
        date: DateTime(2026, 9, 2),
      ),
    ],
  );

  group('period', () {
    test('a month covers its first and last day, whole days', () {
      final august = ReportPeriod.month(2026, 8);
      expect(august.isMonth, isTrue);
      expect(august.contains(DateTime(2026, 8, 1)), isTrue);
      expect(august.contains(DateTime(2026, 8, 31, 23, 59)), isTrue);
      expect(august.contains(DateTime(2026, 9, 1)), isFalse);
      expect(august.contains(DateTime(2026, 7, 31, 23, 59)), isFalse);
      expect(ReportPeriod.month(2026, 12).to, DateTime(2026, 12, 31));
    });

    test('a range includes both ends; all includes everything', () {
      final r = ReportPeriod.range(
        DateTime(2026, 8, 3, 15),
        DateTime(2026, 8, 5, 8),
      );
      expect(r.isMonth, isFalse);
      expect(r.contains(DateTime(2026, 8, 3)), isTrue);
      expect(r.contains(DateTime(2026, 8, 5, 22)), isTrue);
      expect(r.contains(DateTime(2026, 8, 6)), isFalse);
      expect(const ReportPeriod.all().contains(DateTime(1990)), isTrue);
    });

    test('the months with expenses or payments, oldest first', () {
      expect(ReportPeriod.monthsOf(sample), [
        DateTime(2026, 8),
        DateTime(2026, 9),
      ]);
    });
  });

  group('whole group', () {
    final r = GroupReport.build(sample, const ReportPeriod.all());

    test('totals and expenses by date', () {
      expect(r.total, 490);
      expect(r.expenses.map((e) => e.id), ['hotel', 'dinner', 'kayak', 'fuel']);
      expect(r.payments, hasLength(2));
      expect(r.attachmentCount, 2);
    });

    test('paid and share per person, "for whom" counted', () {
      final by = {for (final p in r.people) p.id: p};
      // Everyone: (300 + 90 + 40) / 4 = 107.5; the kayak only Anna, Luca.
      expect(by['anna']!.paid, 300);
      expect(by['anna']!.share, closeTo(137.5, 1e-9));
      expect(by['luca']!.share, closeTo(137.5, 1e-9));
      expect(by['marco']!.share, closeTo(107.5, 1e-9));
      expect(by['sara']!.paid, 40);
    });

    test('balances and settle up count the payments made, as Balances', () {
      final by = {for (final p in r.people) p.id: p.balance};
      // Anna 300 − 137.5 − 60 received = 102.5; Marco 90 − 107.5 + 50.
      expect(by['anna'], 102.5);
      expect(by['marco'], 32.5);
      expect(by['luca'], -67.5);
      expect(by['sara'], -67.5);
      expect(r.settleUp, computeSettlements(sample));
      expect(by.values.fold<double>(0, (a, b) => a + b), closeTo(0, 1e-9));
    });

    test('categories, largest first', () {
      expect(r.categories.map((c) => (c.name, c.total)), [
        ('Stay', 300.0),
        ('Food', 190.0),
      ]);
    });
  });

  group('one month', () {
    final r = GroupReport.build(sample, ReportPeriod.month(2026, 8));

    test('only its expenses and payments count', () {
      expect(r.expenses.map((e) => e.id), ['hotel', 'dinner', 'kayak']);
      expect(r.payments.single.fromId, 'marco');
      expect(r.total, 450);
    });

    test('balances and settle up are the month\'s', () {
      final by = {for (final p in r.people) p.id: p};
      // Everyone (300 + 90) / 4 = 97.5; kayak 30 each for Anna and Luca.
      expect(by['anna']!.share, closeTo(127.5, 1e-9));
      expect(by['anna']!.balance, 122.5); // 300 − 127.5 − 50
      expect(by['marco']!.balance, 42.5); // 90 − 97.5 + 50
      expect(by['luca']!.balance, -67.5); // 60 − 127.5
      expect(by['sara']!.balance, -97.5);
      final total = r.settleUp.fold<double>(0, (a, s) => a + s.amount);
      expect(total, 165);
    });

    test('someone with nothing in the period is left out', () {
      final r = GroupReport.build(sample, ReportPeriod.month(2026, 9));
      // Fuel by Sara for everyone: all four have a share.
      expect(r.people, hasLength(4));
      final only = GroupReport.build(
        trip([
          expense(
            'kayak',
            60,
            luca,
            DateTime(2026, 8, 1),
            sharedWith: ['anna', 'luca'],
          ),
        ]),
        const ReportPeriod.all(),
      );
      expect(only.people.map((p) => p.name), ['Anna', 'Luca']);
    });

    test('an empty period', () {
      final r = GroupReport.build(sample, ReportPeriod.month(2026, 10));
      expect(r.isEmpty, isTrue);
      expect(r.total, 0);
      expect(r.people, isEmpty);
      expect(r.settleUp, isEmpty);
    });
  });
}
