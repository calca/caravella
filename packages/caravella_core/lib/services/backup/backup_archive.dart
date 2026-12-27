import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:archive/archive_io.dart'
    show InputFileStream, OutputFileStream, ZipFileEncoder;
import 'package:path/path.dart' as p;

import '../../data/expense_group_storage_v2.dart';
import '../../data/newer_format_exception.dart';
import '../../model/expense_group.dart';
import '../../sync/delta_builder.dart';
import '../../sync/file_refs.dart';
import '../../sync/file_transfer.dart';
import '../logging/logger_service.dart';
import '../media/photo_metadata.dart';
import '../storage/attachments_storage_service.dart';

/// Where a file restored for the group [groupId] (titled [groupTitle]) is
/// saved, given its [name]. By default the group's attachment folder.
typedef RestoredFilePath =
    Future<String> Function(String groupId, String groupTitle, String name);

/// What a backup holds: the groups, and their files by the path the
/// groups had for them on the phone that made it (#715).
///
/// Read from a file ([BackupArchive.readFile]) the files stay in it, read
/// only as each is restored: [close] releases it.
class BackupContents {
  final List<ExpenseGroup> groups;
  final Map<String, ArchiveFile> files;
  final Future<void> Function()? _close;

  const BackupContents(
    this.groups, [
    this.files = const {},
    Future<void> Function()? close,
  ]) : _close = close;

  /// Releases the backup file it reads from, if any.
  Future<void> close() async => _close?.call();
}

/// The backup file: every group as JSON in a zip (one entry named
/// [ExpenseGroupStorageV2.fileName]). Used by the file export / import in
/// Settings and by the cloud backup (Google Drive).
///
/// Since 2.6 (#715) the zip also holds the groups' files: their photos and
/// the expenses' attachments, videos left out, each under `files/<n>/<name>`
/// once, stored as they are; the JSON's `files` maps each path the groups
/// use to its entry. A restore saves them in the groups' folders and points
/// the groups at them. An app before 2.6 reads the same zip and ignores
/// them (still format 2).
///
/// The JSON is `{"format": 2, "groups": [...]}`. Format 1 (up to 2.4.1) is
/// a bare list of groups, or the same object with `"format": 1`; [decode]
/// reads both and refuses a higher format, whose fields it would drop.
/// Format 2 added the groups' `payments`, `budget` and `secondCurrency`
/// and the expenses' `original`; 2.4.1 refuses it
/// rather than restoring the groups without them.
class BackupArchive {
  BackupArchive._();

  /// Version of the backup format this app writes and can read.
  ///
  /// 3 (2.6): an expense may be split among only some people
  /// (`sharedWith`, #733). A backup is format 3 only when it holds such an
  /// expense, so 2.5 refuses it rather than splitting it among everyone;
  /// any other backup stays format 2.
  ///
  /// 4 (2.7): money in (#877), an expense with a negative `amount`; only a
  /// backup holding one is format 4, which 2.6 refuses.
  ///
  /// 5 (2.8): unequal parts (#878) or several payers (#879); only a backup
  /// holding one is format 5, which 2.7 refuses.
  static const int formatVersion = 5;

  /// The format a backup of [groups] (as JSON) is written with: the same
  /// rule as the sync's ([DeltaBuilder.schemaFor]).
  static int _formatFor(List<Map<String, dynamic>> groups) =>
      DeltaBuilder.schemaFor(groups);

  /// `caravella_backup_20261019_213000.zip`
  static String fileNameFor(DateTime time) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'caravella_backup_${time.year.toString().padLeft(4, '0')}'
        '${two(time.month)}${two(time.day)}_'
        '${two(time.hour)}${two(time.minute)}${two(time.second)}.zip';
  }

  /// The zip bytes for [groups] and their [files] (by the path the groups
  /// use).
  static List<int> encode(
    List<ExpenseGroup> groups, {
    Map<String, List<int>> files = const {},
  }) => _zip(groups.map((g) => g.toJson()).toList(), files);

  static List<int> _zip(
    List<Map<String, dynamic>> groups,
    Map<String, List<int>> files,
  ) {
    final entries = <String, String>{};
    final archive = Archive();
    var n = 0;
    for (final MapEntry(key: path, value: bytes) in files.entries) {
      final entry = 'files/${n++}/${FileRefs.displayName(path)}';
      entries[path] = entry;
      // Photos and PDFs are compressed already.
      archive.addFile(ArchiveFile.noCompress(entry, bytes.length, bytes));
    }
    final jsonBytes = utf8.encode(
      jsonEncode({
        'format': _formatFor(groups),
        'groups': groups,
        if (entries.isNotEmpty) 'files': entries,
      }),
    );
    archive.addFile(
      ArchiveFile(ExpenseGroupStorageV2.fileName, jsonBytes.length, jsonBytes),
    );
    return ZipEncoder().encode(archive);
  }

  /// Writes the backup of every stored group and its files to [zipPath].
  /// `false` when there are no groups (nothing is written).
  static Future<bool> writeFromStorage(String zipPath) async {
    final groups = await ExpenseGroupStorageV2.getAllGroups();
    if (groups.isEmpty) return false;
    await write(zipPath, groups, await filePathsOf(groups));
    return true;
  }

  /// Writes the zip of [groups] and the files at [paths] to [zipPath],
  /// in another isolate. The files are copied into it a piece at a time,
  /// photos one by one (without their metadata, #921): memory stays small
  /// however much they weigh in all (#715; building the zip in memory took
  /// about three times their size). Same content as [encode].
  static Future<void> write(
    String zipPath,
    List<ExpenseGroup> groups,
    List<String> paths,
  ) async {
    final json = groups.map((g) => g.toJson()).toList();
    final skipped = await Isolate.run(() => _writeZip(zipPath, json, paths));
    for (final reason in skipped) {
      LoggerService.warning(
        'File left out of the backup: $reason',
        name: 'settings.backup',
      );
    }
  }

  /// Returns why each file left out was (logged by the caller: the logger
  /// lives in the main isolate).
  static Future<List<String>> _writeZip(
    String zipPath,
    List<Map<String, dynamic>> groups,
    List<String> paths,
  ) async {
    final encoder = ZipFileEncoder()
      // Photos and PDFs are compressed already.
      ..create(zipPath, level: ZipFileEncoder.store);
    final skipped = <String>[];
    try {
      final entries = <String, String>{};
      var n = 0;
      for (final path in paths) {
        final entry = 'files/$n/${FileRefs.displayName(path)}';
        try {
          if (FileTransfer.isPhoto(path)) {
            // Without where it was taken, if saved before #921.
            final bytes = PhotoMetadata.strip(await File(path).readAsBytes());
            encoder.addArchiveFile(
              ArchiveFile.noCompress(entry, bytes.length, bytes),
            );
          } else {
            await encoder.addFile(File(path), entry, ZipFileEncoder.store);
          }
        } on FileSystemException catch (e) {
          // Gone since it was listed: the backup goes on without it.
          skipped.add('$e');
          continue;
        }
        entries[path] = entry;
        n++;
      }
      final jsonBytes = utf8.encode(
        jsonEncode({
          'format': _formatFor(groups),
          'groups': groups,
          if (entries.isNotEmpty) 'files': entries,
        }),
      );
      encoder.addArchiveFile(
        ArchiveFile(ExpenseGroupStorageV2.fileName, jsonBytes.length, jsonBytes)
          ..compression = CompressionType.deflate,
      );
    } finally {
      await encoder.close();
    }
    return skipped;
  }

  /// The paths of the files of [groups] this phone has, each once: their
  /// photos and attachments, not videos nor placeholders of files on
  /// another phone.
  static Future<List<String>> filePathsOf(List<ExpenseGroup> groups) async {
    final paths = <String>{};
    for (final group in groups) {
      for (final path in [
        ?group.file,
        for (final expense in group.expenses) ...expense.attachments,
      ]) {
        if (paths.contains(path) ||
            FileRefs.isRemote(path) ||
            FileTransfer.isVideo(path)) {
          continue;
        }
        try {
          if (await File(path).exists()) paths.add(path);
        } catch (e) {
          LoggerService.warning(
            'File left out of the backup: $e',
            name: 'settings.backup',
          );
        }
      }
    }
    return paths.toList();
  }

  /// The files of [groups] this phone has (see [filePathsOf]), read, by
  /// path: for [encode]. A real backup uses [write].
  static Future<Map<String, List<int>>> filesOf(
    List<ExpenseGroup> groups,
  ) async => {
    for (final path in await filePathsOf(groups))
      path: await File(path).readAsBytes(),
  };

  /// The groups in a backup: a zip from [encode] or, when [isZip] is false,
  /// the bare JSON file. Throws [FormatException] if there are none, and
  /// [NewerFormatException] if a newer app made it.
  static List<ExpenseGroup> decode(List<int> bytes, {bool isZip = true}) =>
      read(bytes, isZip: isZip).groups;

  /// The groups in a backup and, from a zip made since 2.6, their files.
  /// Throws as [decode].
  static BackupContents read(List<int> bytes, {bool isZip = true}) {
    if (!isZip) return _parse(utf8.decode(bytes), null);
    final archive = ZipDecoder().decodeBytes(bytes);
    return _parse(_json(archive), archive);
  }

  /// [read] for a backup file at [path], without loading it: the zip is
  /// read a piece at a time, and its files only when restored (see
  /// [BackupContents.close]). Throws as [decode].
  static Future<BackupContents> readFile(
    String path, {
    bool isZip = true,
  }) async {
    if (!isZip) return _parse(await File(path).readAsString(), null);
    final input = InputFileStream(path);
    try {
      final archive = ZipDecoder().decodeStream(input);
      return _parse(_json(archive), archive, input.close);
    } catch (_) {
      await input.close();
      rethrow;
    }
  }

  static String _json(Archive archive) {
    final entry = archive.findFile(ExpenseGroupStorageV2.fileName);
    if (entry == null) {
      throw const FormatException('Backup file not found in archive');
    }
    return utf8.decode(entry.content as List<int>);
  }

  static BackupContents _parse(
    String json,
    Archive? archive, [
    Future<void> Function()? close,
  ]) {
    final files = <String, ArchiveFile>{};
    final decoded = jsonDecode(json);
    final List<dynamic> list;
    if (decoded is List<dynamic>) {
      list = decoded;
    } else if (decoded is Map<String, dynamic>) {
      final format = decoded['format'];
      if (format is! int || decoded['groups'] is! List<dynamic>) {
        throw const FormatException('Unrecognized backup file');
      }
      if (format > formatVersion) {
        throw NewerFormatException('Backup', format);
      }
      list = decoded['groups'] as List<dynamic>;
      final entries = decoded['files'];
      if (archive != null && entries is Map<String, dynamic>) {
        for (final MapEntry(key: path, value: name) in entries.entries) {
          final entry = name is String ? archive.findFile(name) : null;
          if (entry != null) files[path] = entry;
        }
      }
    } else {
      throw const FormatException('Unrecognized backup file');
    }
    final groups = list
        .map((j) => ExpenseGroup.fromJson(j as Map<String, dynamic>))
        .toList();
    if (groups.isEmpty) {
      throw const FormatException('No groups found in backup');
    }
    return BackupContents(groups, files, close);
  }

  /// Saves [groups] in one go: all of them or, if one fails, none (it
  /// used to stop half way, keeping the groups saved before the failure).
  /// Returns the groups saved and, if it failed, why.
  ///
  /// [files] (by the path the groups had for them) are saved first, in
  /// each group's folder, and the groups point at them; a path that still
  /// exists here stays as it is. If the groups can't be saved, the files
  /// saved for them go too.
  static Future<({List<ExpenseGroup> saved, String? error})> restore(
    List<ExpenseGroup> groups, {
    Map<String, ArchiveFile> files = const {},
    RestoredFilePath? pathFor,
  }) async {
    final written = <String, String>{};
    final placed = <ExpenseGroup>[];
    try {
      for (final group in groups) {
        placed.add(await _withFiles(group, files, written, pathFor));
      }
    } catch (e) {
      await _delete(written.values);
      return (
        saved: const <ExpenseGroup>[],
        error: 'Failed to restore the backup files: $e',
      );
    }
    final result = await ExpenseGroupStorageV2.repository.saveGroups(placed);
    if (!result.isSuccess) {
      await _delete(written.values);
      return (
        saved: const <ExpenseGroup>[],
        error: 'Failed to restore the backup: ${result.error?.message}',
      );
    }
    return (saved: placed, error: null);
  }

  /// [group] pointing at its [files], saved here; [written] maps each
  /// backup path to where it was saved (a file two groups use is saved
  /// once).
  static Future<ExpenseGroup> _withFiles(
    ExpenseGroup group,
    Map<String, ArchiveFile> files,
    Map<String, String> written,
    RestoredFilePath? pathFor,
  ) async {
    if (files.isEmpty) return group;
    Future<String> place(String path) async {
      final entry = files[path];
      if (entry == null || await File(path).exists()) return path;
      if (written[path] case final done?) return done;
      final name = FileRefs.displayName(path);
      final target = pathFor != null
          ? await pathFor(group.id, group.title, name)
          : await AttachmentsStorageService.getAttachmentPath(
              group.title,
              group.id,
              p.basename(name),
            );
      await File(target).parent.create(recursive: true);
      // Copied out a piece at a time, not loaded whole.
      final out = OutputFileStream(target);
      try {
        entry.writeContent(out);
      } finally {
        await out.close();
      }
      return written[path] = target;
    }

    final cover = group.file;
    return group.copyWith(
      file: cover == null ? null : await place(cover),
      expenses: [
        for (final expense in group.expenses)
          expense.attachments.isEmpty
              ? expense
              : expense.copyWith(
                  attachments: [
                    for (final path in expense.attachments) await place(path),
                  ],
                ),
      ],
    );
  }

  static Future<void> _delete(Iterable<String> paths) async {
    for (final path in paths) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
  }
}
