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

/// Everything about the expense but its amount and name (canvas Det29A), as
/// rows alike: who paid, for whom and the category in a card; when, the
/// place, attachments and note in the next. Each keeps its place whether it
/// is set or not. In the quick-add sheet, only "More details".
class ExpenseFormExtendedFields extends StatefulWidget {
  final ExpenseFormController controller;
  final DateTime? tripStartDate;
  final DateTime? tripEndDate;
  final String locale;
  final String groupId;
  final String groupName;
  final bool isReadOnly;

  /// Set in the quick-add sheet: instead of the details, a "More details"
  /// pill calling this (opens the full page) — plus the attachments strip
  /// when there are some (e.g. a scanned receipt), so the photo shows.
  final VoidCallback? onMoreDetails;

  /// The group's people and currency, for "For whom" (#733).
  final List<ExpenseParticipant> participants;
  final String currency;

  /// The rows of who paid and of the category, around "For whom".
  final Widget? paidBy;
  final Widget? category;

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
    this.isReadOnly = false,
    this.onMoreDetails,
    this.participants = const [],
    this.paidBy,
    this.category,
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

  // Leaving the note empty folds it back into its "Note +" row.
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
    final who = <Widget>[
      ?widget.paidBy,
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
            label: gloc.split_title,
            sub: splitUnder,
            problem: !state.isSplitValid,
          ),
        ),
      // Money in has no category: it is kept (a valid one is stored) but
      // not asked.
      if (!state.income) ?widget.category,
    ];
    final details = <Widget>[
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
          WhenSheet.rowText(gloc, state.date),
          label: gloc.when_title,
          // One that doesn't repeat says nothing: the sheet offers it.
          sub: repeatGroup == null || (state.repeat == null && _rule == null)
              ? null
              : _repeatLine(gloc, repeatPreview),
        ),
      ),
      if (state.location != null || enabled) _place(enabled),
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
        )
      else if (enabled)
        AttachmentInputWidget(
          asAddRow: true,
          groupId: widget.groupId,
          groupName: widget.groupName,
          attachments: state.attachments,
          onAttachmentAdded: _controller.addAttachment,
          onAttachmentRemoved: _removeAttachment,
          onAttachmentTapped: (path) => _openAttachmentViewer(context, path),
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
              enabled: enabled,
            ),
          ),
        )
      else if (enabled)
        DetailAddRow(
          icon: Icons.sticky_note_2_outlined,
          label: gloc.note,
          onTap: _openNote,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        SmoothSize(child: DetailsCard(children: who)),
        const SizedBox(height: AppSpacing.sm),
        SmoothSize(child: DetailsCard(children: details)),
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
