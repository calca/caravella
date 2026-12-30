import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_day_row.dart';
import 'package:io_caravella_egm/manager/details/widgets/expense_entry_sheet.dart';
import 'package:io_caravella_egm/manager/expense/pages/expense_form_page.dart';
import 'package:io_caravella_egm/manager/expense/widgets/voice_capture_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePathProvider extends PathProviderPlatform {
  late final String _dir = Directory.systemTemp
      .createTempSync('income_form')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _dir;
  @override
  Future<String?> getTemporaryPath() async => _dir;
}

/// #877, canvas In877A4S/A4E: on the full page "New expense ▾" turns the
/// form into money in; the quick-add sheet has no such title.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  final people = [
    for (final n in ['Anna', 'Luca', 'Marco', 'Sara'])
      ExpenseParticipant(id: n.toLowerCase(), name: n),
  ];
  final home = ExpenseCategory(id: 'h', name: 'Home');
  final group = ExpenseGroup(
    id: 'norway',
    title: 'Norway',
    participants: people,
    categories: [home],
    currency: '€',
    expenses: const [],
  );

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    PreferencesService.reset();
    await PreferencesService.initialize();
  });

  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    theme: CaravellaThemes.light,
    home: Scaffold(body: child),
  );

  Widget page({void Function(ExpenseDetails)? saved}) => ExpenseFormPage(
    group: group,
    onExpenseSaved: (expense, _) => saved?.call(expense),
    onCategoryAdded: (_) {},
  );

  testWidgets('the page title switches to money in, saved negative', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final saved = <ExpenseDetails>[];
    await tester.pumpWidget(app(page(saved: saved.add)));
    await tester.pumpAndSettle();
    expect(find.text('New expense'), findsOneWidget);
    expect(find.text('Paid by'), findsOneWidget);

    await tester.tap(find.text('New expense'));
    await tester.pumpAndSettle();
    expect(find.text('What are you adding?'), findsOneWidget);
    expect(find.text('Payment'), findsNothing);
    await tester.tap(find.text('Money in'));
    await tester.pumpAndSettle();

    expect(find.text('New money in'), findsOneWidget);
    expect(find.text('Received by'), findsOneWidget);
    expect(find.text('Paid by'), findsNothing);
    expect(find.text('+'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '120');
    await tester.enterText(find.byType(TextFormField).at(1), 'Deposit back');
    await tester.pumpAndSettle();
    expect(
      find.text('Anna holds it: in Balances they owe €90.00 to the others.'),
      findsOneWidget,
    );

    expect(find.text('Add money in'), findsOneWidget);
    await tester.tap(find.text('Add money in'));
    await tester.pumpAndSettle();
    expect(saved.single.amount, -120);
    expect(saved.single.isIncome, isTrue);
    expect(saved.single.paidBy.id, 'anna');
  });

  testWidgets('the quick-add sheet has no kind title (no sheet on a sheet)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        ExpenseEntrySheet(
          group: group,
          fullEdit: false,
          showGroupHeader: false,
          onExpenseSaved: (_) {},
          onCategoryAdded: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New expense'), findsNothing);
    expect(find.text('Add expense'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the voice button opens its panel, in the sheet and the page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    for (final child in [
      ExpenseEntrySheet(
        group: group,
        fullEdit: false,
        showGroupHeader: false,
        onExpenseSaved: (_) {},
        onCategoryAdded: (_) {},
      ),
      page(),
    ]) {
      await tester.pumpWidget(app(child));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(VoiceCaptureBottomSheet), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('in the list: +, green, "Money in"', (tester) async {
    final deposit = ExpenseDetails(
      id: 'd',
      name: 'Deposit back',
      category: home,
      amount: -120,
      paidBy: people.first,
      date: DateTime(2026, 8, 12),
    );
    await tester.pumpWidget(
      app(ExpenseDayRow(expense: deposit, currency: '€', participants: people)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Anna · Money in'), findsOneWidget);
    // English: the sign and the symbol small together, then the figure.
    expect(find.text('+€'), findsOneWidget);
    expect(find.text('120.00', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'\+€120\.00')), findsOneWidget);
  });
}
