import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/sync/expense_fingerprint.dart';

/// Two reads of the same expense have the same fingerprint, though their
/// payer and category get a new `createdAt` each time; a real change
/// gives another one.
void main() {
  ExpenseDetails read({double amount = 42}) => ExpenseDetails(
    id: 'e1',
    name: 'Pizza',
    amount: amount,
    paidBy: ExpenseParticipant(id: 'a', name: 'Anna'),
    category: ExpenseCategory(id: 'f', name: 'Food'),
    date: DateTime(2026, 11, 17),
  );

  test('the same expense read twice', () async {
    final first = read();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(expenseFingerprint(read()), expenseFingerprint(first));
  });

  test('a changed amount', () {
    expect(
      expenseFingerprint(read(amount: 50)),
      isNot(expenseFingerprint(read())),
    );
  });
}
