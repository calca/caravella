import 'dart:typed_data';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// Saves [bytes] where the user chooses, in the system's "Save as" screen,
/// which proposes [filename] and numbers a second file with the same name
/// (#917). A toast says where it went, or [errorText].
///
/// True once saved; false when the user went back or it failed.
Future<bool> saveExportFile(
  BuildContext context, {
  required String filename,
  required Uint8List bytes,
  required String mimeType,
  required String errorText,
}) async {
  try {
    final uri = await FilePicker.saveFile(
      fileName: filename,
      bytes: bytes,
      mimeType: mimeType,
    );
    if (uri == null) return false;
    if (context.mounted) {
      final gloc = gen.AppLocalizations.of(context);
      final (name, folder) = savedPlace(uri, filename);
      AppToast.show(
        context,
        folder == null
            ? gloc.file_saved(name)
            : gloc.file_saved_in(name, folder),
        type: ToastType.success,
      );
    }
    return true;
  } catch (e, st) {
    LoggerService.error(
      'Export not saved',
      name: 'manager.export',
      error: e,
      stackTrace: st,
    );
    if (context.mounted) {
      AppToast.show(context, errorText, type: ToastType.error);
    }
    return false;
  }
}

/// The name of the file saved at [uri], which the user may have changed, and
/// its folder. Android's own storage has both in the address
/// (`primary:Documents/trip.csv`); others, as Drive, only a code: then
/// [filename] and no folder.
@visibleForTesting
(String, String?) savedPlace(Uri uri, String filename) {
  final String path;
  try {
    path = uri.isScheme('file')
        ? uri.pathSegments.join('/')
        : uri.pathSegments.last;
  } catch (_) {
    return (filename, null);
  }
  final dot = filename.lastIndexOf('.');
  if (dot < 0 || !path.endsWith(filename.substring(dot))) {
    return (filename, null);
  }
  final parts = path.substring(path.indexOf(':') + 1).split('/');
  final folder = parts.length > 1 ? parts[parts.length - 2] : '';
  return (parts.last, folder.isEmpty ? null : folder);
}
