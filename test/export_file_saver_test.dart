import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/main/caravella_app.dart';
import 'package:io_caravella_egm/services/export_file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zentoast/zentoast.dart';

class _Picker extends FilePickerPlatform {
  _Picker(this.answer);

  final Uri? Function() answer;
  String? name;
  Uint8List? saved;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    name = fileName;
    saved = bytes;
    return answer();
  }
}

void main() {
  const storage = 'content://com.android.externalstorage.documents/document';

  test('the name and folder of the saved file, when its address says them', () {
    (String, String?) place(String uri) =>
        savedPlace(Uri.parse(uri), 'trip.csv');
    expect(place('$storage/primary%3ADocuments%2FTrips%2Fnorway.csv'), (
      'norway.csv',
      'Trips',
    ));
    expect(place('$storage/primary%3Atrip%20(1).csv'), ('trip (1).csv', null));
    expect(
      place(
        'content://com.android.providers.downloads.documents/document/'
        'raw%3A%2Fstorage%2Femulated%2F0%2FDownload%2Ftrip.csv',
      ),
      ('trip.csv', 'Download'),
    );
    expect(place('file:///home/anna/Documents/trip.csv'), (
      'trip.csv',
      'Documents',
    ));
    // Only a code: the proposed name.
    expect(
      place('content://com.google.android.apps.docs.storage/document/acc%3D1'),
      ('trip.csv', null),
    );
    expect(place('content://some.provider'), ('trip.csv', null));
  });

  Future<bool> save(WidgetTester tester, _Picker picker) async {
    FilePickerPlatform.instance = picker;
    late BuildContext context;
    await tester.pumpWidget(
      ToastProvider.create(
        child: MaterialApp(
          builder: (context, child) => AppFrame(child: child),
          localizationsDelegates: gen.AppLocalizations.localizationsDelegates,
          supportedLocales: gen.AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (c) {
                context = c;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    final saved = await saveExportFile(
      context,
      filename: 'trip.csv',
      bytes: Uint8List.fromList([1, 2, 3]),
      mimeType: 'text/csv',
      errorText: 'Not saved',
    );
    await tester.pump(const Duration(milliseconds: 400));
    return saved;
  }

  testWidgets('saved: the toast says where', (tester) async {
    final picker = _Picker(
      () => Uri.parse('$storage/primary%3ADocuments%2Ftrip.csv'),
    );
    expect(await save(tester, picker), isTrue);
    expect(picker.name, 'trip.csv');
    expect(picker.saved, [1, 2, 3]);
    expect(find.text('“trip.csv” saved in Documents'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('gone back: nothing said', (tester) async {
    expect(await save(tester, _Picker(() => null)), isFalse);
    expect(find.textContaining('saved'), findsNothing);
  });

  testWidgets('failed: the error', (tester) async {
    expect(
      await save(tester, _Picker(() => throw Exception('disk full'))),
      isFalse,
    );
    expect(find.text('Not saved'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });
}
