library;

import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import '../widgets/date_selector_widget.dart';
import '../widgets/note_input_widget.dart';
import '../widgets/split_row.dart';
import '../widgets/attachment_input_widget.dart';
import '../location/widgets/location_input_widget.dart';
import '../pages/attachment_viewer_page.dart';
import '../state/expense_form_controller.dart';

/// The "Details" part of the expense form (canvas Fix26 C): the date first,
/// under its title; then what isn't there yet as dashed pills under
/// "Details" (place, attachment, note, who it is for, #733); then what is,
/// each under its own title: first the ones a pill opens right here (note,
/// for whom), so they appear under the finger, then place and attachments. A note or split opened and left empty folds back
/// into its pill.
class ExpenseFormExtendedFields extends StatefulWidget {
  final ExpenseFormController controller;
  final DateTime? tripStartDate;
  final DateTime? tripEndDate;
  final String locale;
  final String groupId;
  final String groupName;
  final bool isFormValid;
  final VoidCallback onSaveExpense;
  final bool isReadOnly;

  /// Set in the quick-add sheet: instead of the details, a "More details"
  /// pill calling this (opens the full page) — plus the attachments strip
  /// when there are some (e.g. a scanned receipt), so the photo shows.
  final VoidCallback? onMoreDetails;

  /// The group's people and currency, for "For whom" (#733).
  final List<ExpenseParticipant> participants;
  final String currency;

  const ExpenseFormExtendedFields({
    super.key,
    required this.controller,
    required this.tripStartDate,
    required this.tripEndDate,
    required this.locale,
    required this.groupId,
    required this.groupName,
    required this.isFormValid,
    required this.onSaveExpense,
    this.isReadOnly = false,
    this.onMoreDetails,
    this.participants = const [],
    this.currency = '',
  });

  @override
  State<ExpenseFormExtendedFields> createState() =>
      _ExpenseFormExtendedFieldsState();
}

class _ExpenseFormExtendedFieldsState extends State<ExpenseFormExtendedFields> {
  bool _noteOpened = false;
  bool _splitOpened = false;

  ExpenseFormController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.noteFocus.addListener(_onNoteFocus);
  }

  @override
  void dispose() {
    _controller.noteFocus.removeListener(_onNoteFocus);
    super.dispose();
  }

  // Leaving the note empty folds it back into the "Note" pill.
  void _onNoteFocus() {
    if (!_controller.noteFocus.hasFocus &&
        _noteOpened &&
        _controller.noteController.text.trim().isEmpty &&
        mounted) {
      setState(() => _noteOpened = false);
    }
  }

  void _openNote() {
    setState(() => _noteOpened = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.noteFocus.requestFocus();
    });
  }

  void _removeAttachment(int index) {
    final filePath = _controller.state.attachments[index];
    try {
      File(filePath).deleteSync();
    } catch (e) {
      // File might not exist, ignore error
    }
    _controller.removeAttachment(index);
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final state = _controller.state;
    final enabled = !widget.isReadOnly;
    final hasAttachments = state.attachments.isNotEmpty;
    final showNote = _noteOpened || _controller.noteController.text.isNotEmpty;
    final canSplit = widget.participants.length >= 2;
    final splitSome = state.sharedWith != null;
    final showSplit = canSplit && (_splitOpened || splitSome);

    final moreDetails = widget.onMoreDetails;
    if (moreDetails != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasAttachments) ...[
            AttachmentInputWidget(
              groupId: widget.groupId,
              groupName: widget.groupName,
              attachments: state.attachments,
              onAttachmentAdded: _controller.addAttachment,
              onAttachmentRemoved: _removeAttachment,
              onAttachmentTapped: (path) =>
                  _openAttachmentViewer(context, path),
              enabled: enabled,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 0,
            children: [
              if (canSplit && splitSome)
                FormPill(
                  icon: Icons.groups_outlined,
                  label: SplitText.row(
                    gloc,
                    ExpenseDetails.splitOf(
                      state.sharedWith,
                      widget.participants,
                    ),
                    widget.participants,
                  ),
                  onTap: moreDetails,
                ),
              FormPill(
                icon: Icons.tune_rounded,
                label: gloc.expense_more_details,
                style: FormPillStyle.add,
                onTap: moreDetails,
              ),
            ],
          ),
        ],
      );
    }

    // Canvas Fix26 C (2026-12-09): one rule for every detail — what isn't
    // there yet is a dashed pill under "Details"; what is there is a
    // section with its title: note and for whom first, as a pill opens them
    // here (at the bottom the note opened far from it), then place and
    // attachments. The date, always set, comes first. (Before, some pills opened something on top and others
    // turned into sections below.)
    final hasPlace = state.location != null;
    final pills = <Widget>[
      if (!hasPlace && enabled) _place(enabled),
      if (!hasAttachments && enabled)
        AttachmentInputWidget(
          asPill: true,
          groupId: widget.groupId,
          groupName: widget.groupName,
          attachments: state.attachments,
          onAttachmentAdded: _controller.addAttachment,
          onAttachmentRemoved: _removeAttachment,
          onAttachmentTapped: (path) => _openAttachmentViewer(context, path),
        ),
      if (!showNote && enabled)
        FormPill(
          icon: Icons.sticky_note_2_outlined,
          label: gloc.note,
          style: FormPillStyle.add,
          onTap: _openNote,
        ),
      if (canSplit && !showSplit && enabled)
        FormPill(
          icon: Icons.groups_outlined,
          label: gloc.split_everyone,
          style: FormPillStyle.add,
          onTap: () => setState(() => _splitOpened = true),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormSectionLabel(gloc.date),
        Wrap(
          children: [
            DateSelectorWidget(
              selectedDate: state.date,
              tripStartDate: widget.tripStartDate,
              tripEndDate: widget.tripEndDate,
              onDateSelected: _controller.updateDate,
              locale: widget.locale,
              enabled: enabled,
            ),
          ],
        ),
        if (pills.isNotEmpty) ...[
          FormSectionLabel(gloc.expense_details_section),
          Wrap(
            spacing: AppSpacing.xs,
            // FormPill's own touch margin already spaces the rows.
            runSpacing: 0,
            children: pills,
          ),
        ],
        if (showNote) ...[
          FormSectionLabel(gloc.note),
          KeyedSubtree(
            key: _controller.noteFieldKey,
            child: NoteInputWidget(
              controller: _controller.noteController,
              focusNode: _controller.noteFocus,
              textInputAction: widget.isFormValid
                  ? TextInputAction.done
                  : TextInputAction.newline,
              onFieldSubmitted: widget.isFormValid
                  ? widget.onSaveExpense
                  : null,
              enabled: enabled,
            ),
          ),
        ],
        if (showSplit)
          SplitPicker(
            participants: widget.participants,
            sharedWith: state.sharedWith,
            amount: state.groupAmount,
            currency: widget.currency,
            onChanged: (ids) {
              // Back to everyone folds it into its pill again.
              if (ids == null) setState(() => _splitOpened = false);
              _controller.updateSharedWith(ids);
            },
            enabled: enabled,
          ),
        if (hasPlace) ...[
          FormSectionLabel(gloc.location),
          Wrap(children: [_place(enabled)]),
        ],
        if (hasAttachments)
          AttachmentInputWidget(
            groupId: widget.groupId,
            groupName: widget.groupName,
            attachments: state.attachments,
            onAttachmentAdded: _controller.addAttachment,
            onAttachmentRemoved: _removeAttachment,
            onAttachmentTapped: (path) => _openAttachmentViewer(context, path),
            enabled: enabled,
          ),
      ],
    );
  }

  /// The place: a dashed pill while there is none, its section once set.
  Widget _place(bool enabled) => KeyedSubtree(
    key: _controller.locationFieldKey,
    child: LocationInputWidget(
      initialLocation: _controller.state.location,
      onLocationChanged: _controller.updateLocation,
      isRetrieving: _controller.state.isRetrievingLocation,
      onRetrievalStatusChanged: _controller.setLocationRetrieving,
      enabled: enabled,
    ),
  );

  void _openAttachmentViewer(BuildContext context, String path) {
    // Only the files on this phone: one still on another phone has nothing
    // to show (its row says so instead, see AttachmentRow).
    final here = [
      for (final a in _controller.state.attachments)
        if (!FileRefs.isRemote(a)) a,
    ];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AttachmentViewerPage(
          attachments: here,
          initialIndex: here.indexOf(path),
          onDelete: (i) => _removeAttachment(
            _controller.state.attachments.indexOf(here.removeAt(i)),
          ),
        ),
      ),
    );
  }
}
