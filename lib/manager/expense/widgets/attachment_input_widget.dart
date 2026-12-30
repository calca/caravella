import 'package:material_ui/material_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:caravella_core_ui/caravella_core_ui.dart';

import 'anchored_menu.dart';
import 'detail_row.dart';
import 'attachments/attachment_row.dart';
import 'attachments/attachment_state_manager.dart';
import '../errors/expense_error_handler.dart';

/// The expense's attachments: an "Attachments" section label with the count,
/// one [AttachmentRow] per file in a card, then an "Add attachment" pill
/// while there's room, or the limit once it's full. The pill opens the
/// sources (photo, video, gallery, file) in place, as pills under it: no
/// sheet, so none opens on top of the expense sheet.
/// [AttachmentStateManager] holds the logic.
class AttachmentInputWidget extends StatefulWidget {
  final String groupId;
  final String groupName;
  final List<String> attachments;
  final Function(String) onAttachmentAdded;
  final Function(int) onAttachmentRemoved;
  final Function(String) onAttachmentTapped;
  final bool enabled;

  /// Shows only an "Attachment +" row that adds the first one (the page
  /// swaps it for the full list once there is one).
  final bool asAddRow;

  /// In a row of the Details card: no title or outline, the rows and an
  /// "Add attachment +" one only.
  final bool bare;

  const AttachmentInputWidget({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.attachments,
    required this.onAttachmentAdded,
    required this.onAttachmentRemoved,
    required this.onAttachmentTapped,
    this.enabled = true,
    this.asAddRow = false,
    this.bare = false,
  });

  @override
  State<AttachmentInputWidget> createState() => _AttachmentInputWidgetState();
}

class _AttachmentInputWidgetState extends State<AttachmentInputWidget> {
  late AttachmentStateManager _stateManager;

  /// The sources are open under the pill.
  bool _choosing = false;

  /// The sources' row, scrolled into view once open (with several details
  /// above, it opened under the bottom of the page).
  final _sourcesKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _stateManager = AttachmentStateManager(
      groupId: widget.groupId,
      groupName: widget.groupName,
      initialAttachments: widget.attachments,
    );
    _stateManager.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _stateManager.removeListener(_onStateChanged);
    _stateManager.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final loc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (widget.asAddRow) {
      return _addRow(loc.attachment_short, Icons.attach_file_rounded);
    }

    final attachments = _stateManager.attachments;
    final busy = _stateManager.isProcessing;
    final radius = BorderRadius.circular(16);
    final list = Column(
      children: [
        for (var i = 0; i < attachments.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: 52,
              color: CardOutline.colorFor(theme.brightness),
            ),
          AttachmentRow(
            inset: !widget.bare,
            filePath: attachments[i],
            onTap: () => widget.onAttachmentTapped(attachments[i]),
            onRemove: widget.enabled
                ? () {
                    _stateManager.removeAttachment(i);
                    widget.onAttachmentRemoved(i);
                  }
                : null,
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.bare)
          list
        else ...[
          Row(
            children: [
              Expanded(child: FormSectionLabel(loc.attachments)),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text(
                  '${_stateManager.count}/${_stateManager.maxAttachments}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          CardOutline(
            borderRadius: radius,
            child: Material(
              color: theme.colorScheme.raisedSurface,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: list,
            ),
          ),
        ],
        if (widget.bare) ...[
          if (widget.enabled && (_stateManager.canAddMore || busy))
            _addText(loc),
        ] else if (widget.enabled && (_stateManager.canAddMore || busy))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FormPill(
                icon: busy ? null : Icons.attach_file_rounded,
                leading: busy
                    ? SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : null,
                label: loc.attachment_source,
                style: FormPillStyle.add,
                onTap: busy ? null : _toggleSources,
              ),
            ),
          ),
        if (widget.enabled && _stateManager.canAddMore && !widget.bare)
          _sources(context)
        else if (widget.enabled && !_stateManager.canAddMore)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              loc.attachment_limit(_stateManager.maxAttachments),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  /// "[label] +", opening the sources in a menu over the page: nothing in
  /// it moves.
  Widget _addRow(String label, IconData icon) {
    final busy = _stateManager.isProcessing;
    return Builder(
      builder: (context) => DetailAddRow(
        icon: icon,
        label: label,
        busy: busy,
        onTap: widget.enabled ? () => _openSources(context) : null,
      ),
    );
  }

  /// "Add attachment", under the files in the page's row.
  Widget _addText(gen.AppLocalizations loc) {
    final busy = _stateManager.isProcessing;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Builder(
        builder: (context) => TextButton.icon(
          onPressed: busy ? null : () => _openSources(context),
          style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
          icon: busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_rounded, size: 20),
          label: Text(loc.attachment_source),
        ),
      ),
    );
  }

  void _openSources(BuildContext anchor) => showAnchoredMenu(anchor, [
    for (final (icon, label, source, media) in _choices(
      gen.AppLocalizations.of(context),
    ))
      (
        label: label,
        icon: icon,
        selected: false,
        onTap: () =>
            _handleAttachmentSelection(context, source, mediaType: media),
      ),
  ]);

  void _toggleSources() {
    if (!_stateManager.canAddMore) return;
    setState(() => _choosing = !_choosing);
  }

  /// Once [AnimatedSize] has grown (its `onEnd`), scrolls the page just
  /// enough to show the sources at its bottom.
  void _revealSources() {
    final target = _sourcesKey.currentContext;
    if (!mounted || !_choosing || target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  /// Where an attachment can come from.
  List<(IconData, String, AttachmentSource, CameraMediaType?)> _choices(
    gen.AppLocalizations loc,
  ) => [
    (
      Icons.photo_camera_outlined,
      loc.attachment_take_photo,
      AttachmentSource.camera,
      CameraMediaType.photo,
    ),
    (
      Icons.videocam_outlined,
      loc.attachment_record_video,
      AttachmentSource.camera,
      CameraMediaType.video,
    ),
    (
      Icons.photo_library_outlined,
      loc.from_gallery,
      AttachmentSource.gallery,
      null,
    ),
    (Icons.attach_file_rounded, loc.from_files, AttachmentSource.files, null),
  ];

  /// Photo, video, gallery and file as pills, under the "add" pill while
  /// [_choosing]; the sheet grows to show them.
  Widget _sources(BuildContext context) {
    final loc = gen.AppLocalizations.of(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      onEnd: _revealSources,
      child: !_choosing
          ? const SizedBox(width: double.infinity)
          : Padding(
              key: _sourcesKey,
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (icon, label, source, media) in _choices(loc))
                    FormPill(
                      icon: icon,
                      label: label,
                      onTap: () {
                        setState(() => _choosing = false);
                        _handleAttachmentSelection(
                          context,
                          source,
                          mediaType: media,
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }

  Future<void> _handleAttachmentSelection(
    BuildContext context,
    AttachmentSource source, {
    CameraMediaType? mediaType,
  }) async {
    try {
      final filePath = await _stateManager.addAttachment(
        source,
        cameraMediaType: mediaType,
      );

      if (filePath != null && context.mounted) {
        widget.onAttachmentAdded(filePath);
      }
    } catch (e) {
      if (context.mounted) {
        ExpenseErrorHandler.showAttachmentAddError(context, e);
      }
    }
  }
}
