import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';

import '../../manager/details/pages/expense_group_detail_page.dart';
import '../../services/notification_manager.dart';
import 'widget_summaries.dart';

/// Service for initializing and managing platform shortcuts
/// This provides the UI-specific implementation for the core shortcuts navigation service
class ShortcutsInitialization {
  /// Initialize shortcuts with the UI-specific navigation callbacks
  static Future<void> initialize() async {
    // Configure the navigation service with UI-specific callbacks
    ShortcutsNavigationService.configure(
      onNavigateToGroup: _navigateToGroup,
      onShowError: _showError,
    );

    // Initialize platform shortcuts manager
    await PlatformShortcutsManager.initialize(
      ShortcutsNavigationService.handleShortcutTap,
    );
    await PlatformHomeWidgetManager.initializeTapHandling(_handleHomeWidgetTap);
    // What each group's widget shows (#863), saved with every refresh.
    PlatformHomeWidgetManager.summaries = WidgetSummaries.build;
    // The shortcuts themselves are refreshed by Home once its groups are
    // loaded: doing it here read every group and waited for Android before
    // the first frame.
  }

  /// Navigate to the group detail page (UI implementation)
  static Future<void> _navigateToGroup(
    BuildContext context,
    ExpenseGroup group,
  ) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    await navigator.push(
      MaterialPageRoute(builder: (ctx) => ExpenseGroupDetailPage(trip: group)),
    );
  }

  /// Show error message using app toast (UI implementation)
  static void _showError(BuildContext context, String message) {
    AppToast.show(context, message, type: ToastType.error);
  }

  static void _handleHomeWidgetTap(
    HomeWidgetTapAction action,
    String groupId,
    String groupTitle,
  ) {
    switch (action) {
      case HomeWidgetTapAction.addExpense:
        NotificationManager.handleAddExpenseAction(groupId);
        break;
      case HomeWidgetTapAction.openGroup:
        ShortcutsNavigationService.handleShortcutTap(groupId, groupTitle);
        break;
    }
  }
}
