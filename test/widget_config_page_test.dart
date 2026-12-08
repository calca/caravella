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

WidgetGroupSummary _summary(String id, String title, String headline) =>
    WidgetGroupSummary(
      groupId: id,
      title: title,
      headline: headline,
      caption: 'they owe you',
      detail: 'Marco owes you',
      tintLight: 0xFFDCEBE6,
      tintDark: 0xFF20302C,
      textLight: 0xFF111111,
      textDark: 0xFFEEEEEE,
      recent: const [
        WidgetRecentExpense(name: 'Pizza', amount: '12,00 €'),
        WidgetRecentExpense(name: 'Ferry', amount: '85,98 €'),
      ],
    );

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

  Future<({List<WidgetConfigChoice> saved, List<bool> cancelled})> pumpSheet(
    WidgetTester tester, {
    String? groupId,
    int opacity = 100,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final saved = <WidgetConfigChoice>[];
    final cancelled = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CaravellaThemes.light,
        home: WidgetConfigPage(
          groupId: groupId,
          opacity: opacity,
          load: () async => [
            (_group('a', 'Lisbon'), _summary('a', 'Lisbon', '+40,00 €')),
            (_group('b', 'Flat 3B'), _summary('b', 'Flat 3B', '−12,40 €')),
          ],
          onSave: (c) async => saved.add(c),
          onCancel: () async => cancelled.add(true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (saved: saved, cancelled: cancelled);
  }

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
  });

  testWidgets('the 4×2 preview lists the latest expenses', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CaravellaThemes.light,
        home: Center(
          child: WidgetPreview(
            summary: _summary('a', 'Lisbon', '+40,00 €'),
            opacity: 100,
            size: const Size(410, 206),
          ),
        ),
      ),
    );
    expect(find.text('Marco owes you'), findsOneWidget);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('85,98 €'), findsOneWidget);
  });
}
