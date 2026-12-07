import 'dart:io';

import '../../config/app_config.dart';
import '../logging/logger_service.dart';
import 'app_home_widget_service.dart';
import 'widget_group_summary.dart';

/// Platform-specific home widget manager.
class PlatformHomeWidgetManager {
  /// Set by the app: what each group's widget shows (#863). Without it the
  /// widgets are only asked to redraw.
  static Future<List<WidgetGroupSummary>> Function()? summaries;

  /// Refresh home widgets if platform supports them: first what they show,
  /// then the redraw.
  static Future<void> updateHomeWidgets() async {
    if (!Platform.isAndroid || !AppConfig.enableAndroidWidget) return;
    final build = summaries;
    if (build != null) {
      try {
        await AppHomeWidgetService.saveSummaries(await build());
      } catch (e, st) {
        LoggerService.error(
          'Widget summaries not saved',
          name: 'widget',
          error: e,
          stackTrace: st,
        );
      }
    }
    await AppHomeWidgetService.updateWidgets();
  }

  /// Initialize widget tap handling if platform supports it.
  static Future<void> initializeTapHandling(
    HomeWidgetTapCallback callback,
  ) async {
    if (!Platform.isAndroid || !AppConfig.enableAndroidWidget) return;
    await AppHomeWidgetService.initializeTapHandling(callback);
  }

  /// Dispose widget tap handling if platform supports it.
  static Future<void> disposeTapHandling() async {
    if (!Platform.isAndroid || !AppConfig.enableAndroidWidget) return;
    await AppHomeWidgetService.disposeTapHandling();
  }
}
