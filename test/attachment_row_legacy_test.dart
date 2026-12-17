import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/expense/widgets/attachments/attachment_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

/// An attachment a phone before 2.6 sent: the path of the file on that
/// phone, not here. It shows where it is instead of looking like a file
/// that won't open (found on the phones, 2026-12-09).
void main() {
  testWidgets('a 2.5 path not on this phone: on another phone', (tester) async {
    await tester.pumpWidget(
      ToastProvider.create(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          home: Scaffold(
            body: AttachmentRow(
              filePath: '/data/user/0/io.caravella.egm/files/1000000123.jpg',
              onTap: () => fail('opened a file that is not here'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('JPG · on another phone'), findsOneWidget);
    await tester.tap(find.text('1000000123.jpg'));
    await tester.pump();
    // It says where the file is (a toast) instead of opening it.
    await tester.pump(const Duration(seconds: 5));
  });
}
