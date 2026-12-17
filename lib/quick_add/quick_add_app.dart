import 'dart:async';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localization_delegates.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zentoast/zentoast.dart';

import '../home/cards/widgets/add_expense_controller.dart';
import '../home/services/widget_summaries.dart';
import '../main/app_initialization.dart';
import '../main/caravella_app.dart' show AppFrame;
import '../main/provider_setup.dart';
import '../settings/state/group_type_templates_notifier.dart';

/// The channel between the widget's quick add (`QuickAddActivity`, its own
/// Flutter engine) and Android, and between Android and the app's engine.
abstract final class QuickAddChannel {
  static const _channel = MethodChannel('io.caravella.egm/quick_add');

  /// Closes the quick add. With [savedGroupId], the app reloads that group
  /// when it comes back and the widgets redraw; [message] shows as a toast
  /// over the launcher.
  static Future<void> close({String? savedGroupId, String? message}) =>
      _channel.invokeMethod('close', {
        'savedGroupId': savedGroupId,
        'message': message,
      });

  /// Opens the app instead (the group is gone or archived).
  static Future<void> openApp() => _channel.invokeMethod('openApp');

  /// In the app's engine: [notifier] hears of the groups the quick add
  /// changed while the app was in the background.
  static void listen(ExpenseGroupNotifier notifier) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'groupsChanged') return null;
      for (final id in (call.arguments as List).cast<String>()) {
        notifier.notifyGroupUpdated(id);
      }
      return null;
    });
  }
}

/// What the app's start does that a sheet over the launcher needs (the
/// widget's quick add and its setup, each on its own engine): storage,
/// secure screen, the widget summaries. No sync, shortcuts or App Functions.
Future<void> initOverlay() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppInitialization.configureGmsIntegrations();
  AppInitialization.configureErrorHandling();
  AppInitialization.configureImagePicker();
  AppInitialization.configureEnvironment();
  AppInitialization.configureSystemUI();
  await AppInitialization.initFlagSecure();
  await AppInitialization.initStorage();
  // What the widgets show, redrawn after a change.
  PlatformHomeWidgetManager.summaries = WidgetSummaries.build;
}

/// Runs [home] as an [OverlayApp] in the app's language and theme.
Future<void> runOverlay(
  Widget home, {
  List<NavigatorObserver>? observers,
}) async {
  final prefs = await SharedPreferences.getInstance();
  runApp(
    OverlayApp(
      locale:
          prefs.getString('selected_locale') ??
          LocalePreferences.deviceDefault(),
      themeMode: switch (prefs.getString('theme_mode')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      dynamicColor: prefs.getBool('dynamic_color_enabled') ?? false,
      font: TypographyPreferences.from(prefs).font,
      observers: observers ?? const [],
      home: home,
    ),
  );
}

/// The `quickAddMain` entrypoint (#863): only the quick-add sheet for the
/// group in [args], over the launcher.
Future<void> runQuickAdd(List<String> args) async {
  await initOverlay();
  final group = args.isEmpty
      ? null
      : await ExpenseGroupStorageV2.getTripById(args.first);
  if (group == null || group.archived) {
    LoggerService.info(
      'Quick add: group ${args.firstOrNull} not active, opening the app',
      name: 'widget',
    );
    await QuickAddChannel.openApp();
    return;
  }
  await runOverlay(QuickAddPage(group: group), observers: [quickAddRoutes]);
}

/// An app for a sheet over the launcher: the providers the expense sheet
/// reads (no sync: this engine doesn't start one), the app's theme, font
/// and language, and [home], a see-through page.
class OverlayApp extends StatelessWidget {
  final String locale;
  final ThemeMode themeMode;
  final bool dynamicColor;

  /// The font chosen in Settings › Appearance (#874).
  final AppFont font;
  final List<NavigatorObserver> observers;
  final Widget home;

  const OverlayApp({
    super.key,
    required this.locale,
    required this.themeMode,
    required this.dynamicColor,
    required this.home,
    this.font = AppFont.caravella,
    this.observers = const [],
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ExpenseGroupNotifier()),
        ChangeNotifierProvider(create: (_) => UserNameNotifier()),
        ChangeNotifierProvider(create: (_) => GroupTypeTemplatesNotifier()),
        Provider<SyncOrchestrator?>.value(value: null),
      ],
      child: DynamicColorBuilder(
        builder: (lightDynamic, darkDynamic) => ProviderSetup.wrapWithNotifiers(
          locale: locale,
          onLocaleChange: (_) {},
          themeMode: themeMode,
          onThemeChange: (_) {},
          dynamicColorEnabled: dynamicColor,
          onDynamicColorChange: (_) {},
          typography: TypographyPreferences(font: font),
          child: ToastProvider.create(
            child: MaterialApp(
              title: AppConfig.appName,
              debugShowCheckedModeBanner: false,
              color: Colors.transparent,
              theme: CaravellaThemes.createLightTheme(
                dynamicColorScheme: dynamicColor ? lightDynamic : null,
                font: font,
              ),
              darkTheme: CaravellaThemes.createDarkTheme(
                dynamicColorScheme: dynamicColor ? darkDynamic : null,
                font: font,
              ),
              themeMode: themeMode,
              locale: Locale(locale),
              supportedLocales: gen.AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              builder: (context, child) => AppFrame(child: child),
              navigatorObservers: observers,
              home: home,
            ),
          ),
        ),
      ),
    );
  }
}

/// The quick add's routes, so its page knows when the sheet (or the full
/// page it grew into) is gone.
final RouteObserver<ModalRoute<void>> quickAddRoutes =
    RouteObserver<ModalRoute<void>>();

/// Nothing of its own: it opens the quick-add sheet at once and closes the
/// activity when nothing is left over it (the sheet dismissed or saved, or
/// the full page it grew into closed: the sheet goes from under that page
/// without uncovering this one).
class QuickAddPage extends StatefulWidget {
  final ExpenseGroup group;

  /// How the page closes; the activity by default, replaced in tests.
  final Future<void> Function({String? savedGroupId, String? message}) close;

  const QuickAddPage({
    super.key,
    required this.group,
    this.close = QuickAddChannel.close,
  });

  @override
  State<QuickAddPage> createState() => _QuickAddPageState();
}

class _QuickAddPageState extends State<QuickAddPage> with RouteAware {
  bool _saved = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) quickAddRoutes.subscribe(this, route);
  }

  @override
  void dispose() {
    quickAddRoutes.unsubscribe(this);
    super.dispose();
  }

  void _open() {
    if (!mounted) return;
    AddExpenseController(
      group: widget.group,
      askForRating: false,
      onExpenseAdded: () => _saved = true,
    ).showAddExpenseSheet(context, widget.group);
  }

  @override
  void didPopNext() {
    // Checked once the pop has settled: still on top, nothing left.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closing) return;
      if (ModalRoute.of(context)?.isCurrent ?? false) unawaited(_finish());
    });
  }

  Future<void> _finish() async {
    _closing = true;
    String? message;
    if (_saved) {
      message = gen.AppLocalizations.of(context).expense_added_success;
      // The widgets show the new balance at once.
      await PlatformHomeWidgetManager.updateHomeWidgets();
    }
    await widget.close(
      savedGroupId: _saved ? widget.group.id : null,
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: Colors.transparent);
  }
}
