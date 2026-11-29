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
import 'package:zentoast/zentoast.dart';

import 'helpers/test_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('group_page_deleted_elsewhere')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

ExpenseGroup _group(String id) {
  final anna = ExpenseParticipant(id: '$id-a', name: 'Anna');
  final food = ExpenseCategory(id: '$id-f', name: 'Food');
  return ExpenseGroup(
    id: id,
    title: 'Weekend',
    participants: [anna],
    categories: [food],
    currency: '€',
    expenses: [
      ExpenseDetails(
        id: '$id-e1',
        name: 'Dinner',
        amount: 20,
        paidBy: anna,
        category: food,
        date: DateTime(2026, 11, 1),
      ),
    ],
  );
}

/// A shared group deleted by another phone while its page is open here:
/// the sync reports it updated, the page finds it gone and closes (#825).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.reset();
    await PreferencesService.initialize();
    ExpenseGroupRepositoryFactory.reset();
    useTestDatabase();
  });

  /// Home, with the group's page pushed on it.
  Future<ExpenseGroupNotifier> openGroup(
    WidgetTester tester,
    ExpenseGroup group,
  ) async {
    await tester.runAsync(() => ExpenseGroupStorageV2.addExpenseGroup(group));
    final notifier = ExpenseGroupNotifier();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: notifier,
        child: ToastProvider.create(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            theme: CaravellaThemes.light,
            // As in the app: toasts show in a ToastViewer above the page.
            builder: (context, child) => Stack(
              children: [
                ?child,
                const ToastViewer(alignment: Alignment.bottomCenter),
              ],
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ExpenseGroupDetailPage(trip: group),
                      ),
                    ),
                    child: const Text('Home'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(ExpenseGroupDetailPage), findsOneWidget);
    return notifier;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }
  }

  testWidgets('deleted by another phone: the page closes', (tester) async {
    final group = _group('elsewhere');
    final notifier = await openGroup(tester, group);

    // What a sync does: deletes it, then reports it updated.
    await tester.runAsync(() => ExpenseGroupStorageV2.deleteGroup(group.id));
    notifier.notifyGroupUpdated(group.id);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.textContaining('was deleted on another device'),
      findsOneWidget,
    );
    await settle(tester);

    expect(find.byType(ExpenseGroupDetailPage), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('deleted here: left to the flow that deleted it', (tester) async {
    final group = _group('here');
    final notifier = await openGroup(tester, group);

    await tester.runAsync(() => ExpenseGroupStorageV2.deleteGroup(group.id));
    notifier.notifyGroupDeleted(group.id);
    await settle(tester);

    // Not closed by the page itself (the settings flow pops it).
    expect(find.byType(ExpenseGroupDetailPage), findsOneWidget);
  });
}
