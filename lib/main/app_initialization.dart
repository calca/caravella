import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:caravella_gms/caravella_gms.dart';

import '../settings/backup/drive_backup_service.dart';
import '../settings/flag_secure_android.dart';
import 'expected_errors.dart';

/// Initializes the app: platform-specific setup, orientation, system UI, and image cache.
class AppInitialization {
  /// Configures error handling for errors nothing else caught: an expected
  /// network failure ([isExpectedNetworkError]) is dropped, anything else is
  /// logged as an error with its stack trace.
  static void configureErrorHandling() {
    // Flutter framework errors (e.g. a widget failing to build).
    FlutterError.onError = (details) {
      if (isExpectedNetworkError(details.exception, details.stack)) return;
      LoggerService.error(
        'Flutter error: ${details.exceptionAsString()}',
        name: 'app.error',
        error: details.exception,
        stackTrace: details.stack,
      );
      FlutterError.presentError(details);
    };

    // Errors outside the framework (other isolates, platform callbacks).
    PlatformDispatcher.instance.onError = (error, stack) {
      if (!isExpectedNetworkError(error, stack)) {
        LoggerService.error(
          'Uncaught error: $error',
          name: 'app.error',
          error: error,
          stackTrace: stack,
        );
      }
      return true; // Handled: logged, and the app keeps running.
    };
  }

  /// Configures Android-specific image picker to use the native photo picker.
  static void configureImagePicker() {
    if (Platform.isAndroid) {
      final androidPicker = ImagePickerAndroid();
      androidPicker.useAndroidPhotoPicker = true;
      ImagePickerPlatform.instance = androidPicker;
    }
  }

  /// Sets the app environment based on the FLAVOR compile-time define.
  static void configureEnvironment() {
    const flavorString = String.fromEnvironment('FLAVOR', defaultValue: 'prod');
    switch (flavorString) {
      case 'dev':
        AppConfig.setEnvironment(Environment.dev);
        break;
      case 'staging':
        AppConfig.setEnvironment(Environment.staging);
        break;
      default:
        AppConfig.setEnvironment(Environment.prod);
    }
  }

  /// Locks the app to portrait orientation.
  static void lockOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  /// Enables edge-to-edge mode on Android and sets transparent system bars.
  static void configureSystemUI() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    // Android 15+ compatible: transparent system bars.
    // Icon brightness is managed per-screen by AppSystemUI (caravella_core_ui).
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }

  /// Optimizes image cache for memory management.
  static void configureImageCache() {
    PaintingBinding.instance.imageCache.maximumSize = 100;
    PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20; // 50MB
  }

  /// Initializes FLAG_SECURE on Android based on user preference.
  static Future<void> initFlagSecure() async {
    await PreferencesService.initialize();
    final enabled = PreferencesService.instance.security.getFlagSecureEnabled();
    await FlagSecureAndroid.setFlagSecure(enabled);
  }

  /// Initializes storage backend and performs migration if needed.
  static Future<void> initStorage() async {
    ExpenseGroupRepositoryFactory.getRepository();

    // Using SQLite backend - check if migration is needed
    LoggerService.info('Initializing SQLite backend', name: 'storage');

    final migrationCompleted =
        await StorageMigrationService.isMigrationCompleted();
    if (!migrationCompleted) {
      LoggerService.info(
        'Starting storage migration from JSON to SQLite',
        name: 'storage',
      );
      final result = await StorageMigrationService.migrateToSqlite();

      if (result.isFailure) {
        LoggerService.warning(
          'Migration failed: ${result.error?.message}',
          name: 'storage',
        );
        // Don't fail app startup - just log the error
        // The app will start with an empty SQLite database
      } else {
        LoggerService.info(
          'Storage migration completed successfully',
          name: 'storage',
        );
      }
    } else {
      LoggerService.info(
        'Storage migration already completed',
        name: 'storage',
      );
    }
  }

  /// Installs the Google Mobile Services integrations compiled into this
  /// build — the real ones, or none in the F-Droid build (see
  /// `docs/PACKAGE_CARAVELLA_GMS.md`).
  static void configureGmsIntegrations() {
    GmsIntegrations.instance = gmsIntegrations;
    LoggerService.info(
      'GMS integrations: ${gmsIntegrations.isAvailable ? 'enabled' : 'none (FOSS build)'}',
      name: 'app.init',
    );
  }

  /// The bundled fonts' OFL licenses, listed in Settings › Licenses (#874).
  static void registerFontLicenses() {
    LicenseRegistry.addLicense(() async* {
      for (final (name, file) in const [
        ('Atkinson Hyperlegible Next', 'OFL-AtkinsonHyperlegibleNext.txt'),
        ('Space Mono', 'OFL-SpaceMono.txt'),
      ]) {
        yield LicenseEntryWithLineBreaks([
          name,
        ], await rootBundle.loadString('assets/fonts/$file'));
      }
    });
  }

  /// Runs all initialization steps in the correct order.
  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    configureGmsIntegrations();
    configureErrorHandling();
    configureImagePicker();
    configureEnvironment();
    lockOrientation();
    configureSystemUI();
    configureImageCache();
    registerFontLicenses();
    await initFlagSecure();
    // Photo tones of the group cards, measured on earlier launches.
    PhotoTone.seed(PreferencesService.instance.theme.getPhotoTones());
    PhotoTone.onChanged = PreferencesService.instance.theme.setPhotoTones;
    await initStorage();
    // warmPhotoTones() runs once Home has drawn its first frame (HomePage):
    // here it read every group alongside Home's own load.
    scheduleWeeklyDriveBackup();
  }

  /// Tones are measured when a photo is set; this catches the photos set
  /// before that (once each) and forgets unused ones, in the background.
  /// Started by Home after its first frame, so it doesn't compete with it.
  static void warmPhotoTones() {
    unawaited(() async {
      try {
        final groups = await ExpenseGroupStorageV2.getAllGroups();
        // First the active groups' photos, decoded ahead so their cards and
        // pages show them at once (local files: they must never arrive
        // late); then the tones of photos set before 2.5.
        await PhotoBand.precache([
          for (final g in groups)
            if (!g.archived) ?GroupLook.photoOf(g),
        ]);
        await PhotoTone.warmUp([for (final g in groups) ?GroupLook.photoOf(g)]);
      } catch (e) {
        LoggerService.warning('Photo tones not warmed: $e', name: 'ui.card');
      }
    }());
  }

  /// The weekly Google Drive backup, if the user turned it on: shortly
  /// after start, in the background, never blocking or failing startup.
  static void scheduleWeeklyDriveBackup() {
    if (DriveBackupService.store == null) return;
    Future<void>.delayed(
      const Duration(seconds: 20),
      DriveBackupService.runIfDue,
    );
  }
}
