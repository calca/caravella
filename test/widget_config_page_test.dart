import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart';
import 'package:io_caravella_egm/widget_config/widget_config_page.dart';
import 'package:io_caravella_egm/widget_config/widget_preview.dart';
import 'package:material_ui/material_ui.dart';

ExpenseGroup _group(String id, String title) => ExpenseGroup(
  id: id,
  title: title,
  participants: const [],
  categories: const [],
  currency: '€',
  expenses: const [],
);

WidgetGroupSummary _summary(
  String id,
  String title,
  String whole, {
  String today = '24,00 €',
}) => WidgetGroupSummary(
  groupId: id,
  title: title,
  totalWhole: whole,
  totalFraction: ',40 €',
  totalShort: '$whole €',
  today: today,
  todayCaption: 'Today',
  todayDate: _today(),
  tintLight: 0xFFDCEBE6,
  tintDark: 0xFF20302C,
  textLight: 0xFF111111,
  textDark: 0xFFEEEEEE,
  recent: const [
    WidgetRecentExpense(name: 'Pizza', amount: '12,00 €'),
    WidgetRecentExpense(name: 'Ferry', amount: '85,98 €'),
  ],
);

String _today() {
  final d = DateTime.now();
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// The widget's setup sheet (#863, canvas WidgetConfA).
void main() {
  group('layout from the size, as the Glance widget', () {
    test('1×1, one row, 2×2, 4×2', () {
      expect(WidgetLayout.of(const Size(90, 90)), WidgetLayout.tiny);
      expect(WidgetLayout.of(const Size(206, 103)), WidgetLayout.row);
      expect(WidgetLayout.of(const Size(410, 103)), WidgetLayout.row);
      expect(WidgetLayout.of(const Size(170, 186)), WidgetLayout.square);
      expect(WidgetLayout.of(const Size(410, 206)), WidgetLayout.large);
    });
  });

  Future<
    ({
      List<WidgetConfigChoice> saved,
      List<bool> cancelled,
      List<String> summaries,
    })
  >
  pumpSheet(
    WidgetTester tester, {
    String? groupId,
    int opacity = 100,
    Size size = WidgetConfigPage.defaultSize,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final saved = <WidgetConfigChoice>[];
    final cancelled = <bool>[];
    final summaries = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CaravellaThemes.light,
        home: WidgetConfigPage(
          groupId: groupId,
          opacity: opacity,
          size: size,
          load: () async => [
            (_group('a', 'Lisbon'), _summary('a', 'Lisbon', '1354')),
            (
              _group('b', 'Flat 3B'),
              _summary('b', 'Flat 3B', '812', today: ''),
            ),
          ],
          onSave: (c) async => saved.add(c),
          onCancel: () async => cancelled.add(true),
          saveSummaries: (list) async =>
              summaries.addAll(list.map((s) => s.groupId)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (saved: saved, cancelled: cancelled, summaries: summaries);
  }

  testWidgets('a big widget\'s preview is shown smaller: the groups fit', (
    tester,
  ) async {
    // A 4×3 on a phone: at its real size it left room for one group.
    await pumpSheet(tester, size: const Size(330, 420));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final shown = tester.getSize(
      find
          .ancestor(
            of: find.byType(WidgetPreview),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(
      shown.height,
      lessThanOrEqualTo(screen.height * WidgetConfigPage.maxPreviewShare + .5),
    );
    // Laid out at its real size, only drawn smaller.
    expect(
      tester.widget<WidgetPreview>(find.byType(WidgetPreview)).size,
      const Size(330, 420),
    );
    expect(find.text('Done'), findsOneWidget);
    expect(find.textContaining('Flat 3B'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the widget\'s group is picked, the preview follows the choice', (
    tester,
  ) async {
    final r = await pumpSheet(tester, groupId: 'b', opacity: 60);
    // The preview shows the chosen group.
    final preview = tester.widget<WidgetPreview>(find.byType(WidgetPreview));
    expect(preview.summary.groupId, 'b');
    expect(preview.opacity, 60);
    expect(find.text('60 %'), findsOneWidget);

    await tester.tap(find.text('Lisbon').last);
    await tester.pump();
    expect(
      tester.widget<WidgetPreview>(find.byType(WidgetPreview)).summary.groupId,
      'a',
    );

    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(r.saved.single.groupId, 'a');
    expect(r.saved.single.groupTitle, 'Lisbon');
    expect(r.saved.single.opacity, 60);
    // A widget added before the app ran since an update has its data at once.
    expect(r.summaries, ['a', 'b']);
    expect(r.cancelled, isEmpty);
  });

  testWidgets('the slider sets the background, in steps of 10 %', (
    tester,
  ) async {
    final r = await pumpSheet(tester);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.divisions, 10);
    slider.onChanged!(30);
    await tester.pump();
    expect(find.text('30 %'), findsOneWidget);
    expect(
      tester.widget<WidgetPreview>(find.byType(WidgetPreview)).opacity,
      30,
    );
    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(r.saved.single.opacity, 30);
    // A new widget starts on the first group.
    expect(r.saved.single.groupId, 'a');
  });

  testWidgets('a tap on the launcher closes without saving', (tester) async {
    final r = await pumpSheet(tester);
    await tester.tapAt(const Offset(380, 20));
    await tester.pump();
    expect(r.cancelled, [true]);
    expect(r.saved, isEmpty);
    expect(r.summaries, isEmpty);
  });

  Future<void> pumpPreview(
    WidgetTester tester,
    WidgetGroupSummary summary,
    Size size,
  ) => tester.pumpWidget(
    MaterialApp(
      theme: CaravellaThemes.light,
      home: Center(
        child: WidgetPreview(summary: summary, opacity: 100, size: size),
      ),
    ),
  );

  String shown(WidgetTester tester) => tester
      .widgetList<RichText>(find.byType(RichText))
      .map((t) => t.text.toPlainText())
      .join(' | ');

  testWidgets('2×2: the total big with its decimals, today under it', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      _summary('a', 'Lisbon', '1354'),
      const Size(170, 186),
    );
    expect(shown(tester), contains('1354,40 €'));
    expect(find.text('Today  24,00 €'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the "+" takes the system palette the widget has', (
    tester,
  ) async {
    const fill = Color(0xFF9C2A4E);
    await tester.pumpWidget(
      MaterialApp(
        theme: CaravellaThemes.light,
        home: Center(
          child: WidgetPreview(
            summary: _summary('a', 'Lisbon', '1354'),
            opacity: 100,
            size: const Size(170, 186),
            accent: (fill, Colors.white),
          ),
        ),
      ),
    );
    final plus = tester.widget<Container>(
      find.ancestor(of: find.text('+'), matching: find.byType(Container)).first,
    );
    expect((plus.decoration! as BoxDecoration).color, fill);
  });

  testWidgets('nothing spent today: a dash after Today', (tester) async {
    await pumpPreview(
      tester,
      _summary('a', 'Lisbon', '1354', today: ''),
      const Size(170, 186),
    );
    expect(find.text('Today  —'), findsOneWidget);
  });

  testWidgets('today from another day reads as nothing today', (tester) async {
    final old = WidgetGroupSummary(
      groupId: 'a',
      title: 'Lisbon',
      totalWhole: '1354',
      totalFraction: ',40 €',
      totalShort: '1354 €',
      today: '24,00 €',
      todayCaption: 'Today',
      todayDate: '2020-01-01',
      tintLight: 0xFFDCEBE6,
      tintDark: 0xFF20302C,
      textLight: 0xFF111111,
      textDark: 0xFFEEEEEE,
    );
    await pumpPreview(tester, old, const Size(170, 186));
    expect(find.text('Today  —'), findsOneWidget);
    expect(find.text('Today  24,00 €'), findsNothing);
  });

  testWidgets('1×1: the rounded total and the name', (tester) async {
    await pumpPreview(
      tester,
      _summary('a', 'Lisbon', '1354'),
      const Size(90, 90),
    );
    expect(find.text('1354 €'), findsOneWidget);
    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text('Today  24,00 €'), findsNothing);
  });

  testWidgets('one row: today under the total when tall enough', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      _summary('a', 'Lisbon', '1354'),
      const Size(260, 64),
    );
    expect(find.text('Today  24,00 €'), findsNothing);
    expect(tester.takeException(), isNull);
    for (final width in [170.0, 260.0, 410.0]) {
      await pumpPreview(
        tester,
        _summary('a', 'Lisbon', '1354'),
        Size(width, 80),
      );
      expect(find.text('Today  24,00 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('4×2: total, today and the latest expenses', (tester) async {
    await pumpPreview(
      tester,
      _summary('a', 'Lisbon', '1354'),
      const Size(410, 206),
    );
    expect(find.text('Today  24,00 €'), findsOneWidget);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('85,98 €'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a long total steps down instead of being cut', () {
    expect(widgetAmountSize('1354', ',80 €', 138, 30), 30);
    expect(widgetAmountSize('1234567', ',80 €', 138, 30), lessThan(30));
    expect(widgetAmountSize('1234567890', ',80 €', 60, 30), 15);
  });
}
