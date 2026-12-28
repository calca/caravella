import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/home/home_page.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/main/app_shell.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_entry_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('home_new_person')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

/// A person or category added in Home's quick-add sheet is saved at once,
/// also when the sheet is then closed without an expense. Home kept its old
/// copy of the group: opened again, the sheet didn't show them, and adding
/// another one from that copy deleted the first.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  for (final pinned in [true, false]) {
    testWidgets('people and categories added in the sheet are there when it '
        'opens again (${pinned ? 'favorite' : 'first'} group)', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);

      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({'is_first_start': false});
        PreferencesService.reset();
        await PreferencesService.initialize();
        ExpenseGroupRepositoryFactory.reset();
        useTestDatabase();
        await ExpenseGroupStorageV2.addExpenseGroup(
          ExpenseGroup(
            id: 'weekend',
            title: 'Weekend',
            currency: '€',
            participants: [ExpenseParticipant(id: 'a', name: 'Anna')],
            categories: [ExpenseCategory(id: 'f', name: 'Food')],
            expenses: const [],
            pinned: pinned,
          ),
        );
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => UserNameNotifier()),
            ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            theme: CaravellaThemes.light,
            home: const AppShell(home: HomePage(), groups: SizedBox()),
          ),
        ),
      );
      await settle();

      Future<ExpenseEntrySheet> open() async {
        await tester.tap(
          find.descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byIcon(Icons.add_rounded),
          ),
        );
        await settle();
        return tester.widget(find.byType(ExpenseEntrySheet));
      }

      Future<void> close() async {
        Navigator.of(tester.element(find.byType(ExpenseEntrySheet))).pop();
        await settle();
        expect(find.byType(ExpenseEntrySheet), findsNothing);
      }

      var sheet = await open();
      sheet.onParticipantAdded!('Bruno');
      await settle();
      await close();

      sheet = await open();
      expect(sheet.group.participants.map((p) => p.name), ['Anna', 'Bruno']);
      sheet.onCategoryAdded('Taxi');
      await settle();
      await close();

      sheet = await open();
      expect(sheet.group.categories.map((c) => c.name), ['Food', 'Taxi']);
      sheet.onParticipantAdded!('Carla');
      await settle();
      await close();

      final stored = await tester.runAsync(
        () => ExpenseGroupStorageV2.getTripById('weekend'),
      );
      expect(stored!.participants.map((p) => p.name).toSet(), {
        'Anna',
        'Bruno',
        'Carla',
      });
      expect(stored.categories.map((c) => c.name).toSet(), {'Food', 'Taxi'});

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
