import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_entry_sheet.dart';
import 'package:io_caravella_egm/manager/expense/pages/expense_form_page.dart';
import 'package:io_caravella_egm/quick_add/quick_add_app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/test_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('quick_add_page')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

final _group = ExpenseGroup(
  id: 'quick-add-group',
  title: 'Weekend',
  participants: [ExpenseParticipant(id: 'a', name: 'Anna')],
  categories: [ExpenseCategory(id: 'f', name: 'Food')],
  currency: '€',
  expenses: const [],
);

/// The widget's quick add (#863): the sheet opens at once, and the
/// activity closes when nothing is left over the see-through page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.reset();
    await PreferencesService.initialize();
    ExpenseGroupRepositoryFactory.reset();
    useTestDatabase();
    await ExpenseGroupStorageV2.addExpenseGroup(_group);
  });

  Future<List<String?>> pumpQuickAdd(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final closed = <String?>[];
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
          Provider<SyncOrchestrator?>.value(value: null),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          navigatorObservers: [quickAddRoutes],
          home: QuickAddPage(
            group: _group,
            close: ({savedGroupId, message}) async => closed.add(savedGroupId),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    return closed;
  }

  testWidgets('the sheet opens at once; dismissed, it closes unsaved', (
    tester,
  ) async {
    final closed = await pumpQuickAdd(tester);
    expect(find.byType(ExpenseEntrySheet), findsOneWidget);
    expect(closed, isEmpty);

    // A tap on the launcher above the sheet.
    await tester.tapAt(const Offset(200, 40));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(ExpenseEntrySheet), findsNothing);
    expect(closed, [null]);
  });

  testWidgets('More details: stays open until the full page is closed', (
    tester,
  ) async {
    final closed = await pumpQuickAdd(tester);
    tester
        .widget<FormPill>(find.widgetWithText(FormPill, 'More details'))
        .onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ExpenseFormPage), findsOneWidget);
    expect(find.byType(ExpenseEntrySheet, skipOffstage: false), findsNothing);
    expect(closed, isEmpty);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(ExpenseFormPage), findsNothing);
    expect(closed, [null]);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('with the keyboard up the form fades out where it goes on', (
    tester,
  ) async {
    await pumpQuickAdd(tester);
    ExpenseEntrySheetState sheet() =>
        tester.state<ExpenseEntrySheetState>(find.byType(ExpenseEntrySheet));
    expect(sheet().fadesBottom, isFalse);

    // A keyboard tall enough to leave room for less than the whole form:
    // its edge fades instead of cutting a row in half.
    tester.view.viewInsets = const FakeViewPadding(bottom: 2400 * .6);
    await tester.pump();
    await tester.pump();
    expect(sheet().fadesBottom, isTrue);

    // Scrolled to the end, nothing more below: no fade.
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -2000),
    );
    await tester.pump();
    await tester.pump();
    expect(sheet().fadesBottom, isFalse);
    tester.view.resetViewInsets();
    await tester.pump(const Duration(seconds: 1));
  });
}
