import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The round action button opening into two actions (Groups: new group,
/// join one): the choice comes back; a tap outside closes with none.
void main() {
  String? chosen;
  var closed = false;

  Future<void> open(WidgetTester tester) async {
    chosen = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                chosen = await showFloatingActionMenu<String>(
                  context: context,
                  items: const [
                    FloatingActionMenuItem(
                      icon: Icons.qr_code_scanner,
                      label: 'Join a group',
                      value: 'join',
                    ),
                    FloatingActionMenuItem(
                      icon: Icons.add,
                      label: 'New group',
                      value: 'new',
                    ),
                  ],
                );
                closed = true;
              },
              child: const Text('+'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    expect(find.text('Join a group'), findsOneWidget);
    expect(find.text('New group'), findsOneWidget);
  }

  testWidgets('every item is as wide as the widest', (tester) async {
    await open(tester);
    double width(String label) => tester
        .getSize(
          find
              .ancestor(of: find.text(label), matching: find.byType(Material))
              .first,
        )
        .width;
    final widths = {width('Join a group'), width('New group')};
    expect(widths, hasLength(1));
  });

  testWidgets('a choice comes back', (tester) async {
    await open(tester);
    await tester.tap(find.text('Join a group'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(chosen, 'join');
    expect(find.text('Join a group'), findsNothing);
  });

  testWidgets('a tap outside closes it with none', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(chosen, isNull);
  });
}
