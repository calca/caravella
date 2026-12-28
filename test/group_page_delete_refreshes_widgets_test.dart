import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/pages/expense_group_detail_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/test_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('group_page_delete')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

final _anna = ExpenseParticipant(id: 'a', name: 'Anna');
final _food = ExpenseCategory(id: 'f', name: 'Food');

/// An expense deleted from the group page left the home-screen widgets on
/// the old total until the app was opened again.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  testWidgets('deleting an expense refreshes the home-screen widgets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final group = ExpenseGroup(
      id: 'delete-group',
      title: 'Weekend',
      participants: [_anna],
      categories: [_food],
      currency: '€',
      expenses: [
        ExpenseDetails(
          id: 'taxi',
          name: 'Taxi',
          amount: 20,
          paidBy: _anna,
          category: _food,
          date: DateTime.now(),
        ),
      ],
    );
    final notifier = ExpenseGroupNotifier();
    var refreshes = 0;
    notifier.setWidgetsUpdateCallback(() => refreshes++);

    /// Lets the storage's real I/O and the page's animations go on.
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      PreferencesService.reset();
      await PreferencesService.initialize();
      ExpenseGroupRepositoryFactory.reset();
      useTestDatabase();
      await ExpenseGroupStorageV2.addExpenseGroup(group);
    });
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: notifier,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CaravellaThemes.light,
          home: ExpenseGroupDetailPage(trip: group),
        ),
      ),
    );
    await settle();

    await tester.tap(find.textContaining('Taxi').first);
    await settle();
    await tester.tap(find.byTooltip('More options').last);
    await settle();
    await tester.tap(find.text('Delete expense').last);
    await settle();
    refreshes = 0;
    await tester.tap(find.text('Delete').last);
    // As long as the storage takes: a busy CI machine is slower.
    for (var i = 0; i < 20 && refreshes == 0; i++) {
      await settle();
      await tester.pump(ExpenseGroupNotifier.widgetsDelay);
    }
    await tester.pump(ExpenseGroupNotifier.widgetsDelay);

    final saved = await tester.runAsync(
      () => ExpenseGroupStorageV2.getTripById(group.id),
    );
    expect(saved!.expenses, isEmpty);
    expect(refreshes, 1);

    await tester.pumpWidget(const SizedBox());
    notifier.dispose();
  });
}
