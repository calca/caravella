import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../state/expense_form_controller.dart';
import 'anchored_menu.dart';
import 'detail_row.dart';
import 'repeat_text.dart';
import 'smooth_size.dart';

/// When (canvas Full28AQuando): the day and, where [repeat] is given, how
/// the expense repeats (#602), in one sheet.
class WhenSheet extends StatelessWidget {
  final ExpenseFormController controller;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// The rule with what is chosen now, null for never; without it repeating
  /// isn't offered.
  final RecurringExpense? Function()? repeat;

  /// It repeats as saved: "Never" stops it.
  final bool wasRepeating;

  const WhenSheet({
    super.key,
    required this.controller,
    this.firstDate,
    this.lastDate,
    this.repeat,
    this.wasRepeating = false,
  });

  static Future<void> show(
    BuildContext context, {
    required ExpenseFormController controller,
    DateTime? firstDate,
    DateTime? lastDate,
    RecurringExpense? Function()? repeat,
    bool wasRepeating = false,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    return showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WhenSheet(
        controller: controller,
        firstDate: firstDate,
        lastDate: lastDate,
        repeat: repeat,
        wasRepeating: wasRepeating,
      ),
    );
  }

  /// "Today, Monday 28 December".
  static String dayText(gen.AppLocalizations gloc, DateTime date) {
    final long = DateFormat.MMMMEEEEd(gloc.localeName).format(date);
    return DateUtils.isSameDay(date, DateTime.now())
        ? '${gloc.today}, $long'
        : long;
  }

  /// The page's row, on one line: "Today, December 28", else the whole day.
  static String rowText(gen.AppLocalizations gloc, DateTime date) =>
      DateUtils.isSameDay(date, DateTime.now())
      ? '${gloc.today}, ${DateFormat.MMMMd(gloc.localeName).format(date)}'
      : dayText(gloc, date);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final state = controller.state;
    final date = state.date;
    // An expense may be outside the group's dates: its own day stays.
    var first = firstDate ?? DateTime(2000);
    var last = lastDate ?? DateTime(2100);
    if (date.isBefore(first)) first = date;
    if (date.isAfter(last)) last = date;
    return CaravellaBottomSheetScaffold(
      title: gloc.when_title,
      subtitle: dayText(gloc, date),
      footer: const SheetDoneButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CalendarDatePicker(
            initialDate: date,
            firstDate: first,
            lastDate: last,
            onDateChanged: controller.updateDate,
          ),
          if (repeat != null)
            SmoothSize(child: _repeat(context, gloc, repeat!())),
        ],
      ),
    );
  }

  Widget _repeat(
    BuildContext context,
    gen.AppLocalizations gloc,
    RecurringExpense? rule,
  ) {
    final state = controller.state;
    final every = state.repeat;
    final until = state.repeatUntil;
    final next = rule?.next;
    return DetailsCard(
      children: [
        _MenuRow(
          icon: Icons.repeat_rounded,
          title: every == null ? gloc.repeat_pill : gloc.repeat_title,
          sub: every != null
              ? next == null
                    ? gloc.repeat_none_next
                    : gloc.repeat_next(RepeatText.day(gloc, next))
              : wasRepeating
              ? gloc.repeat_stopped_hint
              : null,
          value: every == null
              ? gloc.repeat_never
              : RepeatText.every(gloc, every),
          choices: [
            for (final e in [null, ...RepeatEvery.values])
              (
                label: e == null
                    ? gloc.repeat_never
                    : RepeatText.every(gloc, e),
                icon: null,
                selected: e == every,
                onTap: () => controller.updateRepeat(e, until),
              ),
          ],
        ),
        if (every != null)
          Row(
            children: [
              Expanded(
                child: DetailRow(
                  icon: Icons.event_busy_outlined,
                  semanticsLabel:
                      '${gloc.repeat_until}: '
                      '${until == null ? gloc.repeat_no_end : RepeatText.day(gloc, until)}',
                  onTap: () => _pickUntil(
                    context,
                    gloc,
                    every,
                    rule?.start ?? state.date,
                  ),
                  child: _TitleValue(
                    title: gloc.repeat_until,
                    value: until == null
                        ? gloc.repeat_no_end
                        : RepeatText.day(gloc, until),
                  ),
                ),
              ),
              if (until != null)
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: gloc.repeat_no_end,
                  onPressed: () => controller.updateRepeat(every, null),
                ),
            ],
          ),
      ],
    );
  }

  Future<void> _pickUntil(
    BuildContext context,
    gen.AppLocalizations gloc,
    RepeatEvery every,
    DateTime start,
  ) async {
    final first = DateTime(start.year, start.month, start.day + 1);
    final initial =
        controller.state.repeatUntil ?? repeat?.call()?.next ?? first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(2100),
      helpText: gloc.repeat_until,
      cancelText: gloc.cancel,
      confirmText: gloc.ok,
    );
    if (picked != null) controller.updateRepeat(every, picked);
  }
}

/// A row whose value opens a small menu, the chosen one ticked.
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final String value;
  final List<MenuChoice> choices;

  const _MenuRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.choices,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return DetailRow(
      icon: icon,
      semanticsLabel: [title, value, ?sub].join(', '),
      onTap: () => showAnchoredMenu(context, choices, atEnd: true),
      child: _TitleValue(title: title, sub: sub, value: value, menu: true),
    );
  }
}

class _TitleValue extends StatelessWidget {
  final String title;
  final String? sub;
  final String value;
  final bool menu;

  const _TitleValue({
    required this.title,
    required this.value,
    this.sub,
    this.menu = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: DetailText(title, sub: sub)),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (menu) Icon(Icons.expand_more_rounded, size: 20, color: color),
            ],
          ),
        ),
      ],
    );
  }
}
