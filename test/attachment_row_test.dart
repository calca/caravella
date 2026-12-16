import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/widgets/attachments/attachment_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

void main() {
  late Directory dir;
  late File pdf;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('attachment_row');
    pdf = File('${dir.path}/1793101035787_Ricevuta_hotel.pdf')
      ..writeAsBytesSync(List.filled(2048, 0));
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> pump(WidgetTester tester, {VoidCallback? onRemove}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: gen.AppLocalizations.localizationsDelegates,
          supportedLocales: gen.AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AttachmentRow(
              filePath: pdf.path,
              onTap: () {},
              onRemove: onRemove,
            ),
          ),
        ),
      );

  testWidgets('shows name, type and size, with a monochrome icon', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Ricevuta_hotel.pdf'), findsOneWidget);
    expect(find.text('PDF · 2 kB'), findsOneWidget);
    expect(find.byIcon(Icons.description_outlined), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf), findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('remove button is labelled and 48 dp', (tester) async {
    var removed = false;
    await pump(tester, onRemove: () => removed = true);
    final button = find.byTooltip('Remove Ricevuta_hotel.pdf');
    expect(button, findsOneWidget);
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await tester.tap(button);
    expect(removed, isTrue);
  });

  group('a file on another phone (#813)', () {
    late SqliteExpenseGroupRepository repo;
    const sha =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    setUp(() => repo = useTestDatabase());
    tearDown(() => repo.close());

    Future<String> remote(WidgetTester tester, String name, int size) async {
      final ref = FileRef(
        sha256: sha,
        size: size,
        name: name,
        ownerId: 'pixel',
        ownerName: 'Anna',
      );
      await tester.runAsync(
        () async => FileRefs.rememberRemote(await repo.database, ref),
      );
      return FileRefs.placeholder(ref);
    }

    Future<void> show(
      WidgetTester tester,
      String path, {
      SyncOrchestrator? sync,
    }) async {
      await tester.pumpWidget(
        Provider<SyncOrchestrator?>.value(
          value: sync,
          child: ToastProvider.create(
            child: MaterialApp(
              localizationsDelegates:
                  gen.AppLocalizations.localizationsDelegates,
              supportedLocales: gen.AppLocalizations.supportedLocales,
              // As in the app: toasts show in a ToastViewer above the page.
              builder: (context, child) => Stack(
                children: [
                  ?child,
                  const ToastViewer(alignment: Alignment.bottomCenter),
                ],
              ),
              home: Scaffold(
                body: AttachmentRow(
                  filePath: path,
                  onTap: () => fail('opened'),
                ),
              ),
            ),
          ),
        ),
      );
      // The row reads the file's owner from the database: wait for it
      // (up to 5 s, so a slow CI machine doesn't fail the test).
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        if (find.textContaining('phone').evaluate().isNotEmpty) break;
      }
    }

    testWidgets('says whose phone has it, and when it arrives', (tester) async {
      await show(tester, await remote(tester, 'menu.jpg', 900 * 1024));

      expect(find.text('menu.jpg'), findsOneWidget);
      expect(find.text("JPG · 900 kB · on Anna's phone"), findsOneWidget);
      expect(find.byIcon(Icons.smartphone_outlined), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);

      await tester.tap(find.text('menu.jpg'));
      await tester.pump();
      expect(
        find.text('It arrives the next time your phones sync.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('while it arrives, the row says so', (tester) async {
      final sync = SyncOrchestrator(
        lanChannel: LanSyncChannel(mdns: false),
        syncManager: SyncManager(repository: repo),
      );
      await show(
        tester,
        await remote(tester, 'menu.jpg', 900 * 1024),
        sync: sync,
      );
      expect(find.text("JPG · 900 kB · on Anna's phone"), findsOneWidget);

      sync.arrivingFiles.value = {sha};
      await tester.pump();
      expect(find.text('JPG · 900 kB · arriving…'), findsOneWidget);
      expect(find.byIcon(Icons.download_outlined), findsOneWidget);
      await tester.tap(find.text('menu.jpg'));
      await tester.pump();
      expect(
        find.text("It’s on its way: it shows here in a moment."),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));

      // The attempt ended without it: whose phone has it, again.
      sync.arrivingFiles.value = const {};
      await tester.pump();
      expect(find.text("JPG · 900 kB · on Anna's phone"), findsOneWidget);
    });

    testWidgets('a video stays there, fainter', (tester) async {
      await show(tester, await remote(tester, 'cheers.mp4', 20 << 20));

      expect(find.text("MP4 · stays on Anna's phone"), findsOneWidget);
      expect(find.byType(Opacity), findsOneWidget);

      await tester.tap(find.text('cheers.mp4'));
      await tester.pump();
      expect(
        find.text('Videos stay on the phone they were added on.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));
    });
  });
}
