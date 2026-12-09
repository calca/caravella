import 'dart:io';

import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';

/// One attachment of the expense form's list: a round preview (the photo
/// itself, or a monochrome icon for PDFs, videos and other files), the file
/// name, its type and size, and a remove button when [onRemove] is set.
/// Tapping the row opens the attachment.
///
/// A file still on another phone (a placeholder, see [FileRefs]) keeps its
/// row, with a phone in place of the preview and whose phone it is after
/// its type and size ("JPG · 0.9 MB · on Anna's phone"); tapping it says
/// when it arrives. While it is arriving (asked for over Wi-Fi or Bluetooth,
/// or coming down from Google Drive: [SyncOrchestrator.arrivingFiles]) the
/// phone becomes a download icon and the row says "arriving…". A video
/// stays on that phone: its row is fainter.
class AttachmentRow extends StatelessWidget {
  final String filePath;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  /// Its own side margin (16); off in a row of the Details card, which has
  /// the card's.
  final bool inset;

  const AttachmentRow({
    super.key,
    required this.filePath,
    required this.onTap,
    this.onRemove,
    this.inset = true,
  });

  static const double _previewSize = 40;
  static const _images = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
  static const _videos = {'.mp4', '.mov'};

  @override
  Widget build(BuildContext context) {
    if (!FileRefs.isRemote(filePath)) {
      // A path from a phone before 2.6, which sends where the file is on
      // it, not what it is: shown as on another phone, not as a file that
      // won't open. It comes once that phone updates (2.6 sends refs).
      return _row(
        context,
        File(filePath).existsSync() ? null : const _Remote(null, legacy: true),
      );
    }
    final arriving = _arrivingFiles(context);
    final hash = FileRefs.hashOf(filePath);
    return FutureBuilder<FileRef?>(
      future: ExpenseGroupStorageV2.remoteFile(filePath),
      builder: (context, snapshot) => arriving == null
          ? _row(context, _Remote(snapshot.data))
          : ValueListenableBuilder<Set<String>>(
              valueListenable: arriving,
              builder: (context, now, _) => _row(
                context,
                _Remote(snapshot.data, arriving: now.contains(hash)),
              ),
            ),
    );
  }

  /// The files arriving now, or null without sync (tests, other backends).
  static ValueListenable<Set<String>>? _arrivingFiles(BuildContext context) {
    try {
      return context.read<SyncOrchestrator?>()?.arrivingFiles;
    } on ProviderNotFoundException {
      return null;
    }
  }

  Widget _row(BuildContext context, _Remote? remote) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final name = displayName(filePath);
    final extension = path.extension(filePath).toLowerCase();
    final video = _videos.contains(extension);
    final owner = remote?.ref?.ownerName;
    final arriving = remote != null && remote.arriving && !video;
    final details = [
      if (extension.length > 1) extension.substring(1).toUpperCase(),
      if (remote == null)
        ?_size(filePath)
      else if (!video && remote.ref != null)
        _bytes(remote.ref!.size),
      if (arriving)
        gloc.attachment_arriving
      else if (remote != null)
        owner == null || owner.isEmpty
            ? gloc.attachment_on_other_phone
            : video
            ? gloc.attachment_stays_on_phone(owner)
            : gloc.attachment_on_phone(owner),
    ].join(' · ');

    final row = InkWell(
      onTap: remote == null
          ? onTap
          : () => AppToast.show(
              context,
              remote.legacy
                  ? gloc.attachment_needs_update
                  : video
                  ? gloc.attachment_video_stays
                  : arriving
                  ? gloc.attachment_arriving_toast
                  : gloc.attachment_arrives_later,
            ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: inset ? 16 : 0,
            end: onRemove == null ? (inset ? 16 : 0) : 4,
            top: 8,
            bottom: 8,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: remote == null
                    ? _preview(extension, s)
                    : _icon(
                        video
                            ? Icons.videocam_outlined
                            : arriving
                            ? Icons.download_outlined
                            : Icons.smartphone_outlined,
                        s,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(details, style: AppTextStyles.subtle(context)),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  tooltip: gloc.attachment_remove(name),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: s.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return remote != null && video ? Opacity(opacity: 0.6, child: row) : row;
  }

  /// The file name without the timestamp the app puts in front when saving
  /// it (`AttachmentsStorageService.getAttachmentPath`).
  static String displayName(String filePath) => FileRefs.displayName(filePath);

  static Widget _icon(IconData data, ColorScheme s) => Container(
    width: _previewSize,
    height: _previewSize,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: s.onSurface.withValues(alpha: 0.06),
    ),
    child: Icon(data, size: 20, color: s.onSurfaceVariant),
  );

  Widget _preview(String extension, ColorScheme s) {
    Widget icon(IconData data) => _icon(data, s);

    if (_images.contains(extension)) {
      return ClipOval(
        child: Image.file(
          File(filePath),
          width: _previewSize,
          height: _previewSize,
          fit: BoxFit.cover,
          // Decode a thumbnail, not the full photo.
          cacheWidth: 160,
          errorBuilder: (_, _, _) => icon(Icons.image_outlined),
        ),
      );
    }
    if (_videos.contains(extension)) return icon(Icons.videocam_outlined);
    if (extension == '.pdf') return icon(Icons.description_outlined);
    return icon(Icons.insert_drive_file_outlined);
  }

  /// [bytes] as "21 kB", "1.4 MB".
  static String _bytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} kB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// The file's size ("21 kB", "1.4 MB"), or null if it can't be read.
  static String? _size(String filePath) {
    try {
      return _bytes(File(filePath).lengthSync());
    } catch (_) {
      return null;
    }
  }
}

/// What a placeholder row knows: the ref, once read (null meanwhile, or if
/// this phone doesn't know it).
class _Remote {
  final FileRef? ref;

  /// Whether it is arriving now.
  final bool arriving;

  /// A path from a phone before 2.6 that isn't on this phone.
  final bool legacy;

  const _Remote(this.ref, {this.arriving = false, this.legacy = false});
}
