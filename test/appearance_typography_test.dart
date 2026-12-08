import 'dart:io';
import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/settings/pages/appearance_settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/src/pdf/font/ttf_parser.dart';

/// #874: Settings › Appearance › Font.
void main() {
  testWidgets('the font tiles change the choice', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final fonts = <AppFont>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CaravellaThemes.light,
        home: TypographyNotifier(
          font: AppFont.caravella,
          changeFont: fonts.add,
          child: const AppearanceSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('FONT'), findsOneWidget);
    expect(find.text('NUMBERS'), findsNothing);
    // Each "Aa" in its own font.
    final samples = tester
        .widgetList<Text>(find.text('Aa'))
        .map((t) => t.style?.fontFamily)
        .toList();
    expect(samples.take(2), ['Montserrat', 'AtkinsonHyperlegibleNext']);

    await tester.tap(find.text('Readable'));
    await tester.pump();
    expect(fonts, [AppFont.readable]);
    // The picked one isn't picked again.
    await tester.tap(find.text('Caravella'));
    expect(fonts, [AppFont.readable]);
  });

  // No "→" in Atkinson: the app falls back to the system's, the PDF to
  // Montserrat (PdfReportExporter.build).
  test('the bundled fonts have the € and the signs of amounts', () {
    for (final file in [
      'AtkinsonHyperlegibleNext-Regular',
      'AtkinsonHyperlegibleNext-Bold',
    ]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      final ttf = TtfParser(ByteData.view(Uint8List.fromList(bytes).buffer));
      for (final ch in '€£−–·0123456789,.+'.runes) {
        expect(
          ttf.charToGlyphIndexMap.containsKey(ch),
          isTrue,
          reason: '$file: ${String.fromCharCode(ch)}',
        );
      }
    }
  });
}
