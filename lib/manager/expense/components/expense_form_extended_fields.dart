library;

import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import '../widgets/date_selector_widget.dart';
import '../widgets/note_input_widget.dart';
import '../widgets/split_editor.dart';
import '../widgets/split_row.dart';
import '../widgets/detail_row.dart';
import '../widgets/repeat_row.dart';
import '../widgets/attachment_input_widget.dart';
import '../location/widgets/location_input_widget.dart';
import '../pages/attachment_viewer_page.dart';
import '../state/expense_form_controller.dart';
import '../state/split_entry.dart';
import '../widgets/part_field.dart';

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

  /// The group, when the expense can be made to repeat (#602), and the
  /// expense being edited.
  final ExpenseGroup? repeatGroup;
  final ExpenseDetails? expense;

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
    this.repeatGroup,
    this.expense,
  });

  @override
  State<ExpenseFormExtendedFields> createState() =>
      _ExpenseFormExtendedFieldsState();
}

class _ExpenseFormExtendedFieldsState extends State<ExpenseFormExtendedFields> {
  bool _noteOpened = false;
  bool _splitOpened = false;

  /// The split's row shows the people to pick (not its summary).
  bool _splitEditing = false;

  bool _repeatEditing = false;

  ExpenseFormController get _controller => widget.controller;

  /// How the expense repeats as saved.
  RecurringExpense? get _rule => switch (widget.expense) {
    final e? when e.id.isNotEmpty => widget.repeatGroup?.recurringOf(e.id),
    _ => null,
  };

  void _setRepeat(RepeatEvery? every, DateTime? until) {
    _controller.updateRepeat(every, until);
    // A new one back to never folds into its pill again.
    if (every == null && _rule == null) setState(() => _repeatEditing = false);
  }

  /// The rule with what is chosen, as saving it would make it.
  RecurringExpense? _repeatPreview(ExpenseGroup group) {
    final state = _controller.state;
    final every = state.repeat;
    if (every == null) return null;
    final expense = ExpenseDetails(
      id: widget.expense?.id ?? '',
      category: ExpenseCategory(name: '', id: ''),
      amount: 0,
      paidBy: ExpenseParticipant(name: '', id: ''),
      date: state.date,
    );
    return RecurringExpense.applied(
      group,
      expense,
      RepeatEdit(every, until: state.repeatUntil, changeNext: false),
      now: DateTime.now(),
    ).last;
  }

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
    final splitSome = state.sharedWith != null || state.split != null;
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
                  label: switch (state.split) {
                    final split? => SplitText.mode(gloc, split.mode),
                    null => SplitText.row(
                      gloc,
                      ExpenseDetails.splitOf(
                        state.sharedWith,
                        widget.participants,
                      ),
                      widget.participants,
                    ),
                  },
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

    // Canvas D2-bis (2026-12-09), on the page without a card: a row per
    // detail with its
    // icon where a title was and its content in full — date, for whom,
    // place, attachments, note, in that order; what isn't there yet is a
    // row of small dashed pills at the bottom of the same card. Tapping one
    // makes it its row, in its place.
    final hasPlace = state.location != null;
    final among = ExpenseDetails.splitOf(state.sharedWith, widget.participants);
    final amount = state.groupAmount;
    final each = amount == null || amount <= 0 || among.isEmpty
        ? null
        : CurrencyDisplay.formatLocalizedText(
            amount / among.length,
            widget.currency,
            Localizations.maybeLocaleOf(context),
          );
    final share = each == null
        ? null
        : SplitPicker.shareText(gloc, among, each);
    // Under "For Luca", the amount alone ("12.00 € for Luca" said it twice).
    final shareUnder = among.length == 1 ? each : share;
    final split = state.split;
    final String splitTitle;
    final String? splitUnder;
    if (split == null) {
      splitTitle = SplitText.row(gloc, among, widget.participants);
      splitUnder = shareUnder;
    } else {
      splitTitle = SplitText.mode(gloc, split.mode);
      splitUnder = _partsLine(gloc, split);
    }
    final repeatGroup = widget.repeatGroup;
    final rule = _rule;
    final showRepeat =
        repeatGroup != null && (rule != null || state.repeat != null);
    final repeatPreview = showRepeat ? _repeatPreview(repeatGroup) : null;
    final missing = <Widget>[
      if (canSplit && !showSplit && enabled)
        FormPill(
          icon: Icons.groups_outlined,
          label: gloc.split_title,
          style: FormPillStyle.add,
          onTap: () => setState(() {
            _splitOpened = true;
            _splitEditing = true;
          }),
        ),
      if (repeatGroup != null && !showRepeat && enabled)
        FormPill(
          icon: Icons.repeat_rounded,
          label: gloc.repeat_pill,
          style: FormPillStyle.add,
          onTap: () {
            setState(() => _repeatEditing = true);
            _controller.updateRepeat(RepeatEvery.month, null);
          },
        ),
      if (!hasPlace && enabled) _place(enabled),
      if (!hasAttachments && enabled)
        AttachmentInputWidget(
          asPill: true,
          pillLabel: gloc.attachment_short,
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
    ];

    final rows = <Widget>[
      DateSelectorWidget(
        asRow: true,
        selectedDate: state.date,
        tripStartDate: widget.tripStartDate,
        tripEndDate: widget.tripEndDate,
        onDateSelected: _controller.updateDate,
        locale: widget.locale,
        enabled: enabled,
      ),
      if (showSplit)
        _splitEditing && enabled
            ? TapRegion(
                // A tap outside folds it back into its summary. Not with
                // unequal parts (#878): the list is long, and scrolling to
                // its end starts with a touch outside too.
                onTapOutside: (_) {
                  if (_controller.state.split == null) _closeSplit();
                },
                child: DetailRow(
                  icon: Icons.groups_outlined,
                  alignTop: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DetailText(
                              gloc.split_title,
                              sub: split == null
                                  ? share
                                  : _editingLine(gloc, split),
                              problem: split != null && _typedWrong(split),
                            ),
                          ),
                          if (split != null)
                            IconButton(
                              icon: const Icon(Icons.expand_less_rounded),
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).expandedIconTapHint,
                              onPressed: _closeSplit,
                            ),
                        ],
                      ),
                      SplitEditor(
                        controller: _controller,
                        participants: widget.participants,
                        currency: widget.currency,
                        onEqualChanged: (ids) {
                          // Back to everyone folds it into its pill again.
                          if (ids == null) {
                            setState(() {
                              _splitOpened = false;
                              _splitEditing = false;
                            });
                          }
                          _controller.updateSharedWith(ids);
                        },
                      ),
                    ],
                  ),
                ),
              )
            : DetailRow(
                icon: Icons.groups_outlined,
                onTap: enabled
                    ? () => setState(() => _splitEditing = true)
                    : null,
                child: DetailText(
                  splitTitle,
                  sub: splitUnder,
                  problem: !state.isSplitValid,
                ),
              ),
      if (showRepeat)
        RepeatRow(
          every: state.repeat,
          until: state.repeatUntil,
          // The days are the first one's, not of the one being looked at.
          start: repeatPreview?.start ?? state.date,
          next: repeatPreview?.next,
          editing: _repeatEditing && enabled,
          onEdit: enabled ? () => setState(() => _repeatEditing = true) : null,
          onChanged: _setRepeat,
        ),
      if (hasPlace) _place(enabled, asRow: true),
      if (hasAttachments)
        DetailRow(
          icon: Icons.attach_file_rounded,
          alignTop: true,
          child: AttachmentInputWidget(
            bare: true,
            groupId: widget.groupId,
            groupName: widget.groupName,
            attachments: state.attachments,
            onAttachmentAdded: _controller.addAttachment,
            onAttachmentRemoved: _removeAttachment,
            onAttachmentTapped: (path) => _openAttachmentViewer(context, path),
            enabled: enabled,
          ),
        ),
      if (showNote)
        DetailRow(
          icon: Icons.sticky_note_2_outlined,
          alignTop: true,
          child: KeyedSubtree(
            key: _controller.noteFieldKey,
            child: NoteInputWidget(
              bare: true,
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
        ),
    ];

    final theme = Theme.of(context);
    final line = CardOutline.colorFor(theme.brightness);
    // On the page itself, like the rest of the form: no card behind it
    // (with everything in it, the white card made the section too big).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormSectionLabel(gloc.expense_details_section),
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) Divider(height: 1, indent: 36, color: line),
          row,
        ],
        if (missing.isNotEmpty) ...[
          Divider(height: 1, color: line),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: 0,
              children: missing,
            ),
          ),
        ],
      ],
    );
  }

  void _closeSplit() => setState(() => _splitEditing = false);

  /// Under an unequal split once closed (#878): each one's share, or what
  /// is wrong with it (Save is off until it adds up).
  String? _partsLine(gen.AppLocalizations gloc, SplitEntry split) {
    final state = _controller.state;
    final locale = Localizations.maybeLocaleOf(context);
    String money(double v, [String? currency]) =>
        CurrencyDisplay.formatLocalizedText(
          v,
          currency ?? widget.currency,
          locale,
        );
    if (!state.isSplitValid) {
      final missing = split.missing(state.typedCents);
      if (missing == 0) return gloc.split_each_part;
      return PartsStatus.missingText(
        gloc,
        missing,
        (v) => split.mode == SplitMode.percent
            ? '${SplitText.hundredths(v, locale)}%'
            : money(v / 100, state.entryCurrency?.symbol),
      );
    }
    final preview = state.preview(widget.participants);
    return preview == null
        ? null
        : SplitText.each(preview, widget.participants, money);
  }

  /// Something was typed, and it doesn't add up.
  bool _typedWrong(SplitEntry split) =>
      split.sum > 0 && !_controller.state.isSplitValid;

  /// Beside "For whom" while its parts are typed: "4.5 shares · 200.00 €
  /// each", or what to type.
  String? _editingLine(gen.AppLocalizations gloc, SplitEntry split) {
    // Said here too: the line under the parts is behind the keyboard.
    if (_typedWrong(split)) return _partsLine(gloc, split);
    final amount = _controller.state.groupAmount;
    if (split.mode != SplitMode.shares ||
        split.sum == 0 ||
        amount == null ||
        amount <= 0) {
      return gloc.split_each_part;
    }
    final locale = Localizations.maybeLocaleOf(context);
    return gloc.split_shares_each(
      SplitText.hundredths(split.sum, locale),
      CurrencyDisplay.formatLocalizedText(
        amount * 100 / split.sum,
        widget.currency,
        locale,
      ),
    );
  }

  /// The place: a dashed pill while there is none, its row once set.
  Widget _place(bool enabled, {bool asRow = false}) => KeyedSubtree(
    key: _controller.locationFieldKey,
    child: LocationInputWidget(
      asRow: asRow,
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
