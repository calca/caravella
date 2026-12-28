import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:io_caravella_egm/manager/expense/pages/expense_form_page.dart';
import 'package:io_caravella_egm/sync/sync_activity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('expense_changed_elsewhere')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

/// An expense open in the form while a sync brings another phone's copy of
/// it, or deletes it: the form says so (#826).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  // Ids are unique across groups in the database: one set per group.
  ExpenseGroup groupWith(String id) {
    final anna = ExpenseParticipant(id: '$id-a', name: 'Anna');
    final food = ExpenseCategory(id: '$id-f', name: 'Food');
    return ExpenseGroup(
      id: id,
      title: 'Norway',
      expenses: [
        ExpenseDetails(
          id: '$id-e1',
          name: 'Pizza',
          amount: 42,
          paidBy: anna,
          category: food,
          date: DateTime(2026, 11, 17),
        ),
      ],
      participants: [anna],
      categories: [food],
      currency: '€',
    );
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.reset();
    await PreferencesService.initialize();
    ExpenseGroupRepositoryFactory.reset();
    useTestDatabase();
  });

  Future<(ExpenseGroupNotifier, SyncActivity)> open(
    WidgetTester tester,
    ExpenseGroup group,
  ) async {
    await tester.runAsync(() => ExpenseGroupStorageV2.addExpenseGroup(group));
    final groups = ExpenseGroupNotifier();
    final activity = SyncActivity(groups);
    addTearDown(activity.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: groups),
          ChangeNotifierProvider.value(value: activity),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            gen.AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('en')],
          locale: const Locale('en'),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ExpenseFormPage(
                      group: group,
                      initialExpense: group.expenses.single,
                      onExpenseSaved: (_, _) {},
                      onCategoryAdded: (_) {},
                    ),
                  ),
                ),
                child: const Text('Group'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Group'));
    await tester.pumpAndSettle();
    return (groups, activity);
  }

  /// What a sync from "Pixel 9" does once it has saved its copy.
  void sync(SyncActivity activity, String groupId) => activity.handle(
    SyncCompleted(
      SyncResult(
        applied: 1,
        skipped: 0,
        errors: 0,
        channel: 'lan',
        peerId: 'p9',
        syncedAt: DateTime(2026, 11, 29),
        groupIds: {groupId},
        peerName: 'Pixel 9',
      ),
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('changed on another phone: Show theirs loads it', (tester) async {
    final group = groupWith('changed');
    final (_, activity) = await open(tester, group);

    await tester.runAsync(
      () => ExpenseGroupStorageV2.updateExpenseToGroup(
        group.id,
        group.expenses.single.copyWith(amount: 50),
      ),
    );
    sync(activity, group.id);
    await settle(tester);

    expect(find.text('Pixel 9 just changed this expense'), findsOneWidget);
    await tester.tap(find.text('Show theirs'));
    await tester.pumpAndSettle();

    expect(find.text('Pixel 9 just changed this expense'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is EditableText && w.controller.text == '50',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a sync that left it as it was says nothing', (tester) async {
    final group = groupWith('same');
    final (_, activity) = await open(tester, group);

    sync(activity, group.id);
    await settle(tester);

    expect(find.textContaining('Pixel 9'), findsNothing);
  });

  testWidgets('deleted on another phone: Close leaves the form', (
    tester,
  ) async {
    final group = groupWith('deleted');
    final (_, activity) = await open(tester, group);

    await tester.runAsync(
      () => ExpenseGroupStorageV2.removeExpenseFromGroup(
        group.id,
        group.expenses.single.id,
      ),
    );
    sync(activity, group.id);
    await settle(tester);

    expect(
      find.text('Pixel 9 deleted this expense. Saving it brings it back.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormPage), findsNothing);
  });
}
