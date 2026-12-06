import 'dart:io';
import 'dart:isolate';

import 'package:cryptography/dart.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/services/storage/preferences_service.dart';
import 'package:caravella_core/sync/device_identity.dart';

/// A file of a group (its photo, an expense's attachment) as sync knows it
/// (#813, phase 1): its content's SHA-256, size and name, and the phone
/// that has it. Two phones that have the same file agree on [sha256],
/// whatever their paths.
class FileRef {
  final String sha256;
  final int size;

  /// The name the user sees ("menu.jpg"), without the timestamp the app
  /// puts in front when it saves a file.
  final String name;

  /// The phone that has the file, and its user's name (or the phone's).
  final String ownerId;
  final String? ownerName;

  const FileRef({
    required this.sha256,
    required this.size,
    required this.name,
    required this.ownerId,
    this.ownerName,
  });

  /// The ref a delta carries (`_files`), or null if [json] isn't one.
  static FileRef? tryParse(Object? json) {
    if (json is! Map) return null;
    final sha = json['sha256'];
    final size = json['size'];
    final name = json['name'];
    if (sha is! String || !_hex64.hasMatch(sha)) return null;
    if (size is! int || name is! String || name.isEmpty) return null;
    return FileRef(
      sha256: sha,
      size: size,
      name: p.basename(name),
      ownerId: json['owner_id'] as String? ?? '',
      ownerName: json['owner_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'sha256': sha256,
    'size': size,
    'name': name,
    'owner_id': ownerId,
    if (ownerName != null) 'owner_name': ownerName,
  };

  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');
}

/// The `file_refs` table (schema v17): the hash of each file on this phone
/// (cached by path, size and modification time, so a file is read once),
/// and the files other phones have and this one doesn't yet.
///
/// A file another phone has stands in a group as a placeholder path,
/// `caravella-file:<sha256>/<name>`, in place of the sender's path: the
/// app shows it as "on Anna's phone" (see [isRemote]), and the next phone
/// it goes to learns the same.
class FileRefs {
  const FileRefs._();

  static const _tag = 'sync.files';
  static const _scheme = 'caravella-file:';

  /// Whether [path] is a file another phone has (a placeholder).
  static bool isRemote(String? path) =>
      path != null && path.startsWith(_scheme);

  /// The placeholder for [ref].
  static String placeholder(FileRef ref) => '$_scheme${ref.sha256}/${ref.name}';

  /// The hash of the placeholder [path], or null if it isn't one.
  static String? hashOf(String path) {
    if (!isRemote(path)) return null;
    final rest = path.substring(_scheme.length);
    final slash = rest.indexOf('/');
    return slash == 64 ? rest.substring(0, 64) : null;
  }

  /// The file name the user sees: [path]'s, without the timestamp the app
  /// puts in front when saving it (`AttachmentsStorageService`).
  static String displayName(String path) =>
      p.basename(path).replaceFirst(RegExp(r'^\d{10,}_'), '');

  /// The ref of the file at [path] on this phone, hashing it unless its
  /// size and modification time are those of the last time; null if it
  /// can't be read. A placeholder gives the ref it was made from.
  static Future<FileRef?> of(DatabaseExecutor db, String path) async {
    final hash = hashOf(path);
    if (hash != null) return remote(db, hash);
    try {
      final file = File(path);
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) return null;
      final stamp = stat.modified.millisecondsSinceEpoch;
      final rows = await db.query(
        kTableFileRefs,
        where: 'local_path = ?',
        whereArgs: [path],
        limit: 1,
      );
      final owner = _me();
      if (rows.isNotEmpty &&
          rows.first['size'] == stat.size &&
          rows.first['local_stamp'] == stamp) {
        return FileRef(
          sha256: rows.first['sha256'] as String,
          size: stat.size,
          name: rows.first['name'] as String,
          ownerId: owner.$1,
          ownerName: owner.$2,
        );
      }
      final sha = await Isolate.run(() async {
        final bytes = await File(path).readAsBytes();
        final hash = const DartSha256().hashSync(bytes).bytes;
        return [for (final b in hash) b.toRadixString(16).padLeft(2, '0')]
            .join();
      });
      final ref = FileRef(
        sha256: sha,
        size: stat.size,
        name: displayName(path),
        ownerId: owner.$1,
        ownerName: owner.$2,
      );
      await db.delete(
        kTableFileRefs,
        where: 'local_path = ?',
        whereArgs: [path],
      );
      await db.insert(kTableFileRefs, {
        'sha256': sha,
        'size': stat.size,
        'name': ref.name,
        'local_path': path,
        'local_stamp': stamp,
        'owner_id': owner.$1,
        'owner_name': owner.$2,
      });
      return ref;
    } catch (e) {
      LoggerService.warning('Cannot hash $path: $e', name: _tag);
      return null;
    }
  }

  /// The file another phone has with this [sha256], or null if this phone
  /// has never heard of it.
  static Future<FileRef?> remote(DatabaseExecutor db, String sha256) async {
    final rows = await db.query(
      kTableFileRefs,
      where: 'sha256 = ?',
      whereArgs: [sha256],
      orderBy: 'local_path IS NULL DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return FileRef(
      sha256: sha256,
      size: row['size'] as int,
      name: row['name'] as String,
      ownerId: row['owner_id'] as String? ?? '',
      ownerName: row['owner_name'] as String?,
    );
  }

  /// Where this phone has the file with [ref]'s content, if it has it
  /// (and [exists] says it's still there).
  static Future<String?> localPath(
    DatabaseExecutor db,
    String sha256, {
    required bool Function(String path) exists,
  }) async {
    final rows = await db.query(
      kTableFileRefs,
      columns: ['local_path'],
      where: 'sha256 = ? AND local_path IS NOT NULL',
      whereArgs: [sha256],
    );
    for (final row in rows) {
      final path = row['local_path'] as String;
      if (exists(path)) return path;
    }
    return null;
  }

  /// Remembers that another phone has [ref], unless this phone has the
  /// file itself.
  static Future<void> rememberRemote(DatabaseExecutor db, FileRef ref) async {
    final updated = await db.update(
      kTableFileRefs,
      {
        'size': ref.size,
        'name': ref.name,
        'owner_id': ref.ownerId,
        'owner_name': ref.ownerName,
      },
      where: 'sha256 = ? AND local_path IS NULL',
      whereArgs: [ref.sha256],
    );
    if (updated > 0) return;
    final known = await db.query(
      kTableFileRefs,
      columns: ['sha256'],
      where: 'sha256 = ?',
      whereArgs: [ref.sha256],
      limit: 1,
    );
    if (known.isNotEmpty) return;
    await db.insert(kTableFileRefs, {
      'sha256': ref.sha256,
      'size': ref.size,
      'name': ref.name,
      'owner_id': ref.ownerId,
      'owner_name': ref.ownerName,
    });
  }

  /// Remembers that the file at [path], just arrived from another phone,
  /// stands for the content [sha256] (#813, phase 2): a photo may have come
  /// smaller than the original, so its own hash would differ. While the
  /// file isn't changed, [of] gives [sha256] for it.
  static Future<void> rememberArrived(
    DatabaseExecutor db,
    String sha256,
    String path,
  ) async {
    final stat = await File(path).stat();
    final owner = _me();
    await db.insert(kTableFileRefs, {
      'sha256': sha256,
      'size': stat.size,
      'name': displayName(path),
      'local_path': path,
      'local_stamp': stat.modified.millisecondsSinceEpoch,
      'owner_id': owner.$1,
      'owner_name': owner.$2,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// This phone's id and its user's name (or the phone's).
  static (String, String?) _me() {
    final id = DeviceIdentity.isInitialized
        ? DeviceIdentity.instance.deviceId
        : '';
    final user = PreferencesService.isInitialized
        ? PreferencesService.instance.user.getName()
        : null;
    if (user != null && user.isNotEmpty) return (id, user);
    return (
      id,
      DeviceIdentity.isInitialized ? DeviceIdentity.instance.deviceName : null,
    );
  }
}
