import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// #863: any group change refreshes the home-screen widgets (they show the
/// balance), once, a second after the last change.
void main() {
  testWidgets('several changes in a row: one refresh, after the last', (
    tester,
  ) async {
    final notifier = ExpenseGroupNotifier();
    var refreshes = 0;
    notifier.setWidgetsUpdateCallback(() => refreshes++);

    notifier.notifyGroupUpdated('a');
    await tester.pump(const Duration(milliseconds: 500));
    notifier.notifyGroupUpdated('b');
    notifier.notifyGroupUpdated('a');
    await tester.pump(const Duration(milliseconds: 900));
    expect(refreshes, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(refreshes, 1);

    notifier.notifyGroupUpdated('c');
    await tester.pump(ExpenseGroupNotifier.widgetsDelay);
    expect(refreshes, 2);
    notifier.dispose();
  });

  testWidgets('dispose cancels a pending refresh', (tester) async {
    final notifier = ExpenseGroupNotifier();
    var refreshes = 0;
    notifier.setWidgetsUpdateCallback(() => refreshes++);
    notifier.notifyGroupUpdated('a');
    notifier.dispose();
    await tester.pump(const Duration(seconds: 2));
    expect(refreshes, 0);
  });
}
