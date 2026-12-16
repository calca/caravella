import 'dart:async';
import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../logging/logger_service.dart';
import 'widget_group_summary.dart';

/// Callback invoked when a home widget action is tapped.
typedef HomeWidgetTapCallback =
    void Function(
      HomeWidgetTapAction action,
      String groupId,
      String groupTitle,
    );

/// Supported actions emitted by the home widget.
enum HomeWidgetTapAction { addExpense, openGroup }

/// Service to manage Android home widget refresh.
///
/// Note: Platform checks are handled by [PlatformHomeWidgetManager].
class AppHomeWidgetService {
  // Must match the provider class in
  // android/app/src/main/kotlin/io/caravella/egm/HomeWidgetProvider.kt
  // and the receiver declared in AndroidManifest.xml.
  static const String _androidWidgetProvider =
      'io.caravella.egm.HomeWidgetProvider';
  static const String _tapScheme = 'caravella';
  static const String _tapHost = 'home_widget';
  static const String _addExpensePath = '/add_expense';
  static const String _openGroupPath = '/open_group';

  static StreamSubscription<Uri?>? _widgetTapSubscription;

  /// Serializes repeated initialize calls to avoid overlapping subscriptions.
  static Future<void> _tapInitializationFuture = Future.value();

  /// Saves what each group's widget shows (read natively by
  /// `HomeWidgetProvider`).
  ///
  /// [summaries] are all the active groups: the ones saved before and no
  /// longer there (archived, deleted) are removed, and the list of active
  /// ids lets a widget left on such a group say so instead of showing its
  /// last totals.
  static Future<void> saveSummaries(List<WidgetGroupSummary> summaries) async {
    final ids = {for (final s in summaries) s.groupId};
    final before = await HomeWidget.getWidgetData<String>(activeGroupsKey);
    for (final id in before?.split(',') ?? const <String>[]) {
      if (id.isNotEmpty && !ids.contains(id)) {
        await HomeWidget.saveWidgetData<String>(
          WidgetGroupSummary.keyFor(id),
          null,
        );
      }
    }
    for (final s in summaries) {
      await HomeWidget.saveWidgetData<String>(
        WidgetGroupSummary.keyFor(s.groupId),
        jsonEncode(s.toJson()),
      );
    }
    await HomeWidget.saveWidgetData<String>(activeGroupsKey, ids.join(','));
  }

  /// The active groups' ids, comma separated (read by `HomeWidgetProvider`).
  static const String activeGroupsKey = 'widget_active_groups';

  /// Requests Android to refresh all Caravella widgets.
  static Future<void> updateWidgets() async {
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: _androidWidgetProvider,
      );
    } catch (e) {
      LoggerService.error(
        'Unable to refresh Android home widget',
        name: 'widget',
        error: e,
      );
    }
  }

  /// Handles home widget tap deep-links and forwards them to [onTap].
  static Future<void> initializeTapHandling(HomeWidgetTapCallback onTap) async {
    final previousInitialization = _tapInitializationFuture;
    final currentInitialization = Completer<void>();
    _tapInitializationFuture = currentInitialization.future;
    try {
      try {
        await previousInitialization;
      } catch (_) {
        // Continue with latest initialization request.
      }
      await _initializeTapHandlingInternal(onTap);
      currentInitialization.complete();
    } catch (e, st) {
      currentInitialization.completeError(e, st);
      rethrow;
    }
  }

  static Future<void> _initializeTapHandlingInternal(
    HomeWidgetTapCallback onTap,
  ) async {
    try {
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      _forwardTapIfValid(initialUri, onTap);
    } catch (e) {
      LoggerService.error(
        'Unable to read initial home widget launch data',
        name: 'widget',
        error: e,
      );
    }

    final previousSubscription = _widgetTapSubscription;
    _widgetTapSubscription = HomeWidget.widgetClicked.listen(
      (uri) => _forwardTapIfValid(uri, onTap),
      onError: (Object e) {
        LoggerService.error(
          'Unable to receive home widget tap updates',
          name: 'widget',
          error: e,
        );
      },
    );
    await previousSubscription?.cancel();
  }

  /// Cancels tap handling subscription.
  static Future<void> disposeTapHandling() async {
    await _widgetTapSubscription?.cancel();
    _widgetTapSubscription = null;
  }

  static void _forwardTapIfValid(Uri? uri, HomeWidgetTapCallback onTap) {
    if (uri == null) return;
    if (uri.scheme != _tapScheme || uri.host != _tapHost) {
      return;
    }

    final action = switch (uri.path) {
      _addExpensePath => HomeWidgetTapAction.addExpense,
      _openGroupPath => HomeWidgetTapAction.openGroup,
      _ => null,
    };
    if (action == null) return;

    final groupId = uri.queryParameters['groupId'];
    final groupTitle = uri.queryParameters['groupTitle'];
    if (groupId == null ||
        groupId.isEmpty ||
        groupTitle == null ||
        groupTitle.isEmpty) {
      return;
    }
    onTap(action, groupId, groupTitle);
  }
}
