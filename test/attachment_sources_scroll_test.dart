import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/widgets/attachment_input_widget.dart';
import 'package:material_ui/material_ui.dart';

/// With several details above, the attachment pill sits at the bottom of
/// the page: its menu (photo, video, gallery, file) must open
/// on screen, not under the bottom edge (2.6 rc.4 test).
void main() {
  testWidgets('the attachment sources open on screen', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          gen.AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('en')],
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The details already there, filling the page.
                const SizedBox(height: 730),
                AttachmentInputWidget(
                  asPill: true,
                  groupId: 'g1',
                  groupName: 'Trip',
                  attachments: const [],
                  onAttachmentAdded: (_) {},
                  onAttachmentRemoved: (_) {},
                  onAttachmentTapped: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final l10n = gen.AppLocalizations.of(
      tester.element(find.byType(AttachmentInputWidget)),
    );

    await tester.tap(find.widgetWithText(FormPill, l10n.attachment_source));
    await tester.pumpAndSettle();

    final file = find.text(l10n.from_files);
    expect(file, findsOneWidget);
    expect(
      tester.getRect(file).bottom,
      lessThanOrEqualTo(800),
      reason: 'the last source is on screen',
    );

    // Back closes the menu, not the page.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(file, findsNothing);
    expect(find.byType(AttachmentInputWidget), findsOneWidget);
  });
}
