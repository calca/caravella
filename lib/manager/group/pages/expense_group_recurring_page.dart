import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../services/notification_manager.dart';
import '../../expense/pages/expense_form_page.dart';
import '../../expense/widgets/repeat_text.dart';

/// The group's expenses that repeat (canvas Ric28Gruppo, #602) with their
/// next day, and the ones that ended. Tapping one opens the last expense it
/// added, where it is changed or stopped.
class ExpenseGroupRecurringPage extends StatefulWidget {
  final ExpenseGroup trip;

  /// Called after each change, to refresh the pages below.
  final VoidCallback? onChanged;

  const ExpenseGroupRecurringPage({
    super.key,
    required this.trip,
    this.onChanged,
  });

  @override
  State<ExpenseGroupRecurringPage> createState() =>
      _ExpenseGroupRecurringPageState();
}

class _ExpenseGroupRecurringPageState extends State<ExpenseGroupRecurringPage> {
  late ExpenseGroup _trip = widget.trip;

  /// The last expense of [rule] still in the group.
  ExpenseDetails? _lastOf(RecurringExpense rule) => _trip.expenses
      .where((e) => rule.expenseIds.contains(e.id))
      .fold(null, (a, b) => a == null || b.date.isAfter(a.date) ? b : a);

  Future<void> _reload() async {
    final updated = await ExpenseGroupStorageV2.getTripById(_trip.id);
    if (!mounted) return;
    if (updated != null) setState(() => _trip = updated);
    try {
      context.read<ExpenseGroupNotifier>().notifyGroupUpdated(_trip.id);
    } on ProviderNotFoundException {
      // Widget tests without the app's providers.
    }
    widget.onChanged?.call();
    await NotificationManager().updateNotificationForGroupById(
      _trip.id,
      gen.AppLocalizations.of(context),
    );
  }

  Future<void> _open(RecurringExpense rule) async {
    final expense = _lastOf(rule);
    if (expense == null) return _stop(rule);
    ExpenseGroupNotifier? notifier;
    try {
      notifier = context.read<ExpenseGroupNotifier>();
    } on ProviderNotFoundException {
      notifier = null;
    }
    notifier?.setCurrentGroup(_trip);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExpenseFormPage(
          group: _trip,
          initialExpense: expense,
          onExpenseSaved: (saved, repeat) async {
            await ExpenseGroupStorageV2.updateExpenseToGroup(
              _trip.id,
              saved.copyWith(id: expense.id),
              repeat: repeat,
            );
            await _reload();
          },
          onCategoryAdded: (name) => notifier?.addCategory(name),
          onParticipantAdded: (name) => notifier?.addParticipant(name),
        ),
      ),
    );
    notifier?.clearCurrentGroup();
  }

  /// All its expenses were deleted: nothing to open, so only stopping it.
  Future<void> _stop(RecurringExpense rule) async {
    final gloc = gen.AppLocalizations.of(context);
    final stop = await Material3Dialogs.showConfirmation(
      context,
      title: gloc.repeat_stop_title(rule.template.name ?? ''),
      content: gloc.repeat_stopped_hint,
      confirmText: gloc.repeat_stop,
      cancelText: gloc.cancel,
    );
    if (stop != true || !mounted) return;
    final saved = await ExpenseGroupStorageV2.stopRecurring(_trip.id, rule.id);
    if (!saved && mounted) {
      AppToast.show(context, gloc.group_save_error, type: ToastType.error);
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final active = [..._trip.activeRecurring]
      ..sort((a, b) => a.next!.compareTo(b.next!));
    // One replaced by a newer choice on the same expense, or with nothing
    // left in the group, isn't worth a line.
    final ended = [
      for (final r in _trip.recurring)
        if (!r.isActive &&
            !_trip.recurring.any(
              (o) => o.firstId == r.firstId && o.changedAt > r.changedAt,
            ) &&
            _lastOf(r) != null)
          r,
    ];
    return AppSystemUI.edgeToEdge(
      child: SettingsScaffold(
        eyebrow: _trip.title,
        title: gloc.repeat_page_title,
        description: gloc.repeat_page_hint,
        children: [
          if (active.isNotEmpty)
            SettingsGroup(
              children: [
                for (final r in active)
                  _tile(
                    gloc,
                    r,
                    '${RepeatText.every(gloc, r.every)} · '
                    '${gloc.repeat_next(RepeatText.day(gloc, r.next!))}',
                    // Archived: the expense opens to be read.
                    () => _open(r),
                  ),
              ],
            ),
          if (ended.isNotEmpty)
            SettingsGroup(
              label: gloc.repeat_ended,
              children: [
                for (final r in ended)
                  _tile(
                    gloc,
                    r,
                    '${RepeatText.every(gloc, r.every)} · '
                    '${gloc.repeat_ended_on(RepeatText.day(gloc, r.until!))}',
                    null,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _tile(
    gen.AppLocalizations gloc,
    RecurringExpense rule,
    String subtitle,
    VoidCallback? onTap,
  ) {
    final theme = Theme.of(context);
    return SettingsTile(
      icon: Icons.repeat_rounded,
      title: rule.template.name ?? '',
      subtitle: subtitle,
      onTap: onTap,
      enabled: onTap != null,
      trailing: Text(
        CurrencyDisplay.formatEntryText(
          rule.template.amount ?? 0,
          _trip.currency,
          Localizations.maybeLocaleOf(context),
        ),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
