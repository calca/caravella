import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:material_ui/material_ui.dart';

import 'main/app_initialization.dart';
import 'main/caravella_app.dart';
import 'main/expected_errors.dart';
import 'home/services/shortcuts_initialization.dart';
import 'home/services/app_functions_initialization.dart';
import 'quick_add/quick_add_app.dart';
import 'widget_config/widget_config_page.dart';

// Re-export routeObserver for backward compatibility
export 'main/route_observer.dart';

void main() async {
  // Initialize Talker logging backend before app initialization
  LoggerService.initialize(
    useHistory: AppConfig.environment != Environment.prod,
    maxHistoryItems: AppConfig.environment == Environment.dev ? 1000 : 100,
    minLevel: AppConfig.environment == Environment.prod
        ? LogLevel.warning
        : LogLevel.debug,
  );

  runZonedGuarded(
    () async {
      await AppInitialization.initialize();

      // Initialize shortcuts after app initialization
      await ShortcutsInitialization.initialize();

      // Initialize Android App Functions (no-op on non-Android platforms)
      AppFunctionsInitialization.initialize();

      runApp(const CaravellaApp());
    },
    (error, stackTrace) {
      // Uncaught async errors: an expected network failure (a map tile, a
      // remote image) is dropped, anything else is logged as an error.
      if (isExpectedNetworkError(error, stackTrace)) return;
      LoggerService.error(
        'Uncaught async error: $error',
        name: 'app.error',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}

/// The home widget's "+" (#863): `QuickAddActivity` starts this instead of
/// [main], with the group's id, for the quick-add sheet over the launcher.
@pragma('vm:entry-point')
void quickAddMain(List<String> args) {
  LoggerService.initialize(
    useHistory: false,
    minLevel: AppConfig.environment == Environment.prod
        ? LogLevel.warning
        : LogLevel.debug,
  );
  runZonedGuarded(() => runQuickAdd(args), (error, stackTrace) {
    if (isExpectedNetworkError(error, stackTrace)) return;
    LoggerService.error(
      'Uncaught async error in quick add: $error',
      name: 'app.error',
      error: error,
      stackTrace: stackTrace,
    );
  });
}

/// The home widget's setup (#863): `HomeWidgetConfigureActivity` starts
/// this, with the widget's group, background and size, for the setup sheet
/// over the launcher.
@pragma('vm:entry-point')
void widgetConfigMain(List<String> args) {
  LoggerService.initialize(
    useHistory: false,
    minLevel: AppConfig.environment == Environment.prod
        ? LogLevel.warning
        : LogLevel.debug,
  );
  runZonedGuarded(() => runWidgetConfig(args), (error, stackTrace) {
    if (isExpectedNetworkError(error, stackTrace)) return;
    LoggerService.error(
      'Uncaught async error in widget setup: $error',
      name: 'app.error',
      error: error,
      stackTrace: stackTrace,
    );
  });
}

/// Test entrypoint (avoids async flag secure wait & system chrome constraints in tests)
@visibleForTesting
Widget createAppForTest() {
  // Initialize environment (prod) for tests
  AppConfig.setEnvironment(Environment.prod);
  return const CaravellaApp();
}
