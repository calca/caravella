import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/sync/invite_group_page.dart';
import 'package:material_ui/material_ui.dart';

/// Settings › Synchronization › Invite a device (2.6 after rc.2): the groups
/// as on the Groups page, the pinned one first; a tap picks one.
void main() {
  ExpenseGroup group(String id, String title, {bool pinned = false}) =>
      ExpenseGroup(
        id: id,
        title: title,
        currency: '€',
        participants: const [],
        categories: const [],
        expenses: const [],
        pinned: pinned,
      );

  testWidgets('pinned first; a tap pops with the group', (tester) async {
    ExpenseGroup? picked;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                picked = await Navigator.of(context).push<ExpenseGroup>(
                  MaterialPageRoute(
                    builder: (_) => InviteGroupPage(
                      groups: [
                        group('a', 'Home'),
                        group('b', 'Norway', pinned: true),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Which group?'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Norway')).dx,
      lessThan(tester.getTopLeft(find.text('Home')).dx),
    );

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(picked?.id, 'a');
  });
}
