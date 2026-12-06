import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:caravella_core/data/sqlite_tables.dart';
import 'package:caravella_core/services/logging/logger_service.dart';
import 'package:caravella_core/services/storage/attachments_storage_service.dart';
import 'package:caravella_core/sync/file_refs.dart';
import 'package:caravella_core/sync/sync_dao.dart';

/// Makes a photo smaller before it goes to another phone: its bytes as a
/// JPEG at most [FileTransfer.maxPhotoSide] pixels on its longer side, or
/// null to send it as it is. The app gives one (`image` lives there).
typedef PhotoShrinker = Future<Uint8List?> Function(File photo);

/// Where a file arriving for the group [groupId] (titled [groupTitle]) is
/// saved, given its [name]. By default the group's attachment folder.
typedef ArrivedFilePath = Future<String> Function(
  String groupId,
  String groupTitle,
  String name,
);

/// A file a group here has only as a placeholder (#813, see [FileRefs]):
/// one to ask the other phones for.
class WantedFile {
  final String sha256;
  final String name;

  /// A group that uses it: the file is saved in its folder.
  final String groupId;
  final String groupTitle;

  const WantedFile({
    required this.sha256,
    required this.name,
    required this.groupId,
    required this.groupTitle,
  });

  @override
  String toString() => 'WantedFile($name, $sha256)';
}

/// The files of a group going from phone to phone (#813, phase 2).
///
/// A phone that has a group's file only as a placeholder asks a paired
/// phone for it by its content's hash, after each Wi-Fi exchange
/// ([wanted]). The other phone gives it only if the file is in a group
/// that phone was granted ([serve]): never a video, nothing over
/// [maxBytes], and photos at most [maxPhotoSide] pixels. When it arrives
/// ([store]) it's saved in the group's folder and takes the placeholder's
/// place in every group here, without counting as a change to sync: the
/// other phones already know the file by its hash.
class FileTransfer {
  static const _tag = 'sync.files';

  /// The largest file that goes: a PDF of a few pages, a photo.
  static const int maxBytes = 10 * 1024 * 1024;

  /// A photo's longer side once it has gone (pixels).
  static const int maxPhotoSide = 1600;

  static const _videos = {'.mp4', '.mov', '.m4v', '.3gp', '.mkv', '.webm'};
  static const _photos = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
  static const _scheme = 'caravella-file:';

  final PhotoShrinker? _shrink;
  final ArrivedFilePath _pathFor;

  FileTransfer({PhotoShrinker? shrinkPhoto, ArrivedFilePath? pathFor})
    : _shrink = shrinkPhoto,
      _pathFor =
          pathFor ??
          ((id, title, name) =>
              AttachmentsStorageService.getAttachmentPath(title, id, name));

  /// Whether [name] is a video: videos stay on the phone that has them.
  static bool isVideo(String name) =>
      _videos.contains(p.extension(name).toLowerCase());

  /// Whether [name] is a photo: over Bluetooth only photos go.
  static bool isPhoto(String name) =>
      _photos.contains(p.extension(name).toLowerCase());

  /// The files the groups shared with [peerId] have here only as
  /// placeholders, covers first, one per hash; videos left out.
  Future<List<WantedFile>> wanted(Database db, String peerId) async {
    final granted = await SyncDao(db).getGrantedGroupIds(peerId);
    if (granted.isEmpty) return const [];
    final ids = List.filled(granted.length, '?').join(',');
    final rows = await db.rawQuery(
      '''
      SELECT g.id AS group_id, g.title AS title, g.file AS path, 0 AS rank
        FROM $kTableGroups g
       WHERE g.deleted = 0 AND g.id IN ($ids)
         AND substr(g.file, 1, ${_scheme.length}) = ?
      UNION ALL
      SELECT g.id, g.title, a.file_path, 1
        FROM $kTableAttachments a
        JOIN $kTableExpenses e ON e.id = a.expense_id
        JOIN $kTableGroups g ON g.id = e.group_id
       WHERE g.deleted = 0 AND g.id IN ($ids)
         AND substr(a.file_path, 1, ${_scheme.length}) = ?
       ORDER BY rank
      ''',
      [...granted, _scheme, ...granted, _scheme],
    );
    final seen = <String>{};
    return [
      for (final row in rows)
        if (FileRefs.hashOf(row['path'] as String) case final sha?
            when !isVideo(row['path'] as String) && seen.add(sha))
          WantedFile(
            sha256: sha,
            name: FileRefs.displayName(row['path'] as String),
            groupId: row['group_id'] as String,
            groupTitle: row['title'] as String? ?? '',
          ),
    ];
  }

  /// The bytes to send [peerId], which asks for the file [sha256]: null
  /// unless that file is here, unchanged, in a group [peerId] was granted,
  /// and not a video nor over [maxBytes]; with [photosOnly] (Bluetooth),
  /// a photo. A photo goes smaller.
  Future<Uint8List?> serve(
    Database db,
    String peerId,
    String sha256, {
    bool photosOnly = false,
  }) async {
    final granted = await SyncDao(db).getGrantedGroupIds(peerId);
    if (granted.isEmpty) return null;
    final rows = await db.query(
      kTableFileRefs,
      columns: ['local_path'],
      where: 'sha256 = ? AND local_path IS NOT NULL',
      whereArgs: [sha256],
    );
    for (final row in rows) {
      final path = row['local_path'] as String;
      if (isVideo(path) || (photosOnly && !isPhoto(path))) continue;
      if (!await _usedIn(db, path, granted)) continue;
      final ref = await FileRefs.of(db, path);
      if (ref == null || ref.sha256 != sha256) continue;
      try {
        final file = File(path);
        final bytes = isPhoto(path) && _shrink != null
            ? await _shrink(file) ?? await _readUpTo(file)
            : await _readUpTo(file);
        if (bytes != null && bytes.length <= maxBytes) return bytes;
      } catch (e) {
        LoggerService.warning('Cannot read $path: $e', name: _tag);
      }
    }
    return null;
  }

  static Future<Uint8List?> _readUpTo(File file) async =>
      await file.length() > maxBytes ? null : await file.readAsBytes();

  /// Whether [path] is the cover or an attachment of one of [groupIds].
  static Future<bool> _usedIn(
    Database db,
    String path,
    List<String> groupIds,
  ) async {
    final ids = List.filled(groupIds.length, '?').join(',');
    final rows = await db.rawQuery(
      '''
      SELECT 1 FROM $kTableGroups
       WHERE deleted = 0 AND file = ? AND id IN ($ids)
      UNION ALL
      SELECT 1 FROM $kTableAttachments a
        JOIN $kTableExpenses e ON e.id = a.expense_id
        JOIN $kTableGroups g ON g.id = e.group_id
       WHERE g.deleted = 0 AND a.file_path = ? AND g.id IN ($ids)
       LIMIT 1
      ''',
      [path, ...groupIds, path, ...groupIds],
    );
    return rows.isNotEmpty;
  }

  /// Saves [bytes], the file [file] stands for, and puts it in place of
  /// its placeholder. Returns the groups that changed.
  Future<Set<String>> store(
    Database db,
    WantedFile file,
    List<int> bytes,
  ) async {
    var name = file.name;
    // A photo that came smaller is a JPEG, whatever it was.
    final jpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
    if (jpeg && !{'.jpg', '.jpeg'}.contains(p.extension(name).toLowerCase())) {
      name = '${p.basenameWithoutExtension(name)}.jpg';
    }
    final path = await _pathFor(file.groupId, file.groupTitle, name);
    final saved = File(path);
    await saved.parent.create(recursive: true);
    await saved.writeAsBytes(bytes, flush: true);
    await FileRefs.rememberArrived(db, file.sha256, path);
    LoggerService.info('Arrived: ${file.name}', name: _tag);
    return place(db, file.sha256, path);
  }

  /// Puts [path] in place of the placeholders of [sha256] in every group
  /// here: the group's cover, the expenses' attachments. Not a change to
  /// sync (the other phones know the file by its hash), so no sync time
  /// moves. Returns the groups that changed.
  static Future<Set<String>> place(
    Database db,
    String sha256,
    String path,
  ) async {
    final prefix = '$_scheme$sha256/';
    final at = 'substr(%s, 1, ${prefix.length}) = ?';
    return db.transaction((txn) async {
      final covers = await txn.query(
        kTableGroups,
        columns: ['id'],
        where: at.replaceFirst('%s', 'file'),
        whereArgs: [prefix],
      );
      final attachments = await txn.rawQuery(
        '''
        SELECT DISTINCT e.group_id AS id
          FROM $kTableAttachments a
          JOIN $kTableExpenses e ON e.id = a.expense_id
         WHERE ${at.replaceFirst('%s', 'a.file_path')}
        ''',
        [prefix],
      );
      await txn.update(
        kTableGroups,
        {'file': path},
        where: at.replaceFirst('%s', 'file'),
        whereArgs: [prefix],
      );
      await txn.update(
        kTableAttachments,
        {'file_path': path},
        where: at.replaceFirst('%s', 'file_path'),
        whereArgs: [prefix],
      );
      return {
        for (final row in [...covers, ...attachments]) row['id'] as String,
      };
    });
  }
}
