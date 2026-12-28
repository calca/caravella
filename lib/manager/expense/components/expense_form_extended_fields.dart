library;

import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import '../widgets/note_input_widget.dart';
import '../widgets/repeat_text.dart';
import '../widgets/smooth_size.dart';
import '../widgets/split_row.dart';
import '../widgets/split_sheet.dart';
import '../widgets/when_sheet.dart';
import '../widgets/detail_row.dart';
import '../widgets/attachment_input_widget.dart';
import '../location/widgets/location_input_widget.dart';
import '../pages/attachment_viewer_page.dart';
import '../state/expense_form_controller.dart';
import '../state/split_entry.dart';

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

  ExpenseFormController get _controller => widget.controller;

  /// How the expense repeats as saved.
  RecurringExpense? get _rule => switch (widget.expense) {
    final e? when e.id.isNotEmpty => widget.repeatGroup?.recurringOf(e.id),
    _ => null,
  };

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

    // Canvas Full28A (2026-12-28): the page stays still. A card with a row
    // per detail, its content in words: for whom and when are always there
    // and open a sheet; place, attachments and note once they are set. What
    // isn't there yet is a small dashed pill under the card.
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
    // Under "For Luca", the amount alone.
    final shareUnder = each == null || among.length == 1
        ? each
        : gloc.stats_per_person(each);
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
    final repeatPreview = repeatGroup == null
        ? null
        : _repeatPreview(repeatGroup);
    final missing = <Widget>[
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
      if (canSplit)
        DetailRow(
          icon: Icons.groups_outlined,
          chevron: enabled,
          onTap: enabled
              ? () => SplitSheet.show(
                  context,
                  controller: _controller,
                  participants: widget.participants,
                  currency: widget.currency,
                )
              : null,
          child: DetailText(
            splitTitle,
            sub: splitUnder,
            problem: !state.isSplitValid,
          ),
        ),
      DetailRow(
        icon: Icons.event_outlined,
        chevron: enabled,
        onTap: enabled
            ? () => WhenSheet.show(
                context,
                controller: _controller,
                firstDate: widget.tripStartDate,
                lastDate: widget.tripEndDate,
                repeat: repeatGroup == null
                    ? null
                    : () => _repeatPreview(repeatGroup),
                wasRepeating: _rule != null,
              )
            : null,
        child: DetailText(
          WhenSheet.dayText(gloc, state.date),
          sub: repeatGroup == null ? null : _repeatLine(gloc, repeatPreview),
        ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        SmoothSize(child: DetailsCard(children: rows)),
        if (missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: 0,
              children: missing,
            ),
          ),
      ],
    );
  }

  /// Under the date: "Every month, on day 1 · next: 1 February".
  String _repeatLine(gen.AppLocalizations gloc, RecurringExpense? rule) {
    final state = _controller.state;
    final every = state.repeat;
    if (every == null) {
      return _rule == null ? gloc.repeat_off : gloc.repeat_never_title;
    }
    final next = rule?.next;
    final until = state.repeatUntil;
    return [
      // The days are the first one's, not of the one being looked at.
      RepeatText.everyOn(gloc, every, rule?.start ?? state.date),
      if (next == null)
        gloc.repeat_none_next
      else ...[
        gloc.repeat_next(RepeatText.day(gloc, next)),
        if (until != null) gloc.repeat_until_day(RepeatText.day(gloc, until)),
      ],
    ].join(' · ');
  }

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
      return splitProblem(gloc, state, widget.currency, locale) ??
          gloc.split_each_part;
    }
    final preview = state.preview(widget.participants);
    return preview == null
        ? null
        : SplitText.each(preview, widget.participants, money);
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
