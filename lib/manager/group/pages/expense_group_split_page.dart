import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../../expense/state/split_entry.dart';
import '../../expense/widgets/part_field.dart';
import '../../expense/widgets/share_stepper.dart';
import '../../expense/widgets/split_row.dart';

/// How a group's new expenses start split (#878, canvas Split28Gruppo):
/// equally, by shares or by percent. Saved on leaving the page, which pops
/// true when something changed.
class ExpenseGroupSplitPage extends StatefulWidget {
  final ExpenseGroup trip;

  const ExpenseGroupSplitPage({super.key, required this.trip});

  @override
  State<ExpenseGroupSplitPage> createState() => _ExpenseGroupSplitPageState();
}

class _ExpenseGroupSplitPageState extends State<ExpenseGroupSplitPage> {
  static const _modes = [null, SplitMode.shares, SplitMode.percent];

  List<ExpenseParticipant> get _people => widget.trip.participants;

  /// Null for equally.
  SplitEntry? _split;
  SplitEntry? _before;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    // Percentages of people no longer in the group are already given back
    // to the others, as in a new expense.
    if (widget.trip.defaultSplit?.among(_people) case final split?) {
      _split = _before = SplitEntry(split.mode, split.parts);
    }
  }

  void _setMode(SplitMode? mode) {
    if (mode == _split?.mode) return;
    final equal = SplitEntry(SplitMode.shares, {
      for (final p in _people) p.id: 100,
    });
    setState(() {
      _split = mode == null ? null : (_split ?? equal).inMode(mode, 0);
      // Percentages left unfinished start again from equal ones.
      if (_split case final split? when split.parts.isEmpty) {
        _split = equal.inMode(split.mode, 0);
      }
    });
  }

  void _setPart(String id, int part) =>
      setState(() => _split = _split!.withPart(id, part));

  bool get _changed =>
      _split?.mode != _before?.mode ||
      !ExpenseSplit.sameParts(_split?.parts, _before?.parts);

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final navigator = Navigator.of(context);
    final gloc = gen.AppLocalizations.of(context);
    final split = _split;
    if (!_changed) return navigator.pop(false);
    if (split != null && !split.isComplete(0)) {
      AppToast.show(context, gloc.split_default_not_saved);
      return navigator.pop(false);
    }
    // Everyone's part, zero too: someone left out isn't someone new.
    final rule = split == null
        ? null
        : GroupSplit(split.mode, {
            for (final p in _people) p.id: split.parts[p.id] ?? 0,
          });
    final saved = await ExpenseGroupStorageV2.updateGroupDefaultSplit(
      widget.trip.id,
      rule == null || rule.isEqual(_people) ? null : rule,
    );
    if (!saved && mounted) {
      AppToast.show(context, gloc.group_save_error, type: ToastType.error);
    }
    if (navigator.mounted) navigator.pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final split = _split;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AppSystemUI.edgeToEdge(
        child: SettingsScaffold(
          eyebrow: widget.trip.title,
          title: gloc.split_default_title,
          children: [
            PillSegmentedControl(
              expand: true,
              labels: [gloc.split_mode_equal, gloc.split_mode_shares, '%'],
              selectedIndex: _modes.indexOf(split?.mode),
              onChanged: (i) => _setMode(_modes[i]),
            ),
            const SizedBox(height: AppSpacing.md),
            if (split != null) ...[
              BaseCard(
                noBorder: true,
                backgroundColor: Theme.of(context).colorScheme.raisedSurface,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    for (final (i, p) in _people.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      _row(gloc, split, p, locale),
                    ],
                  ],
                ),
              ),
              if (split.mode == SplitMode.percent) _status(gloc, split, locale),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              gloc.split_default_hint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _row(
    gen.AppLocalizations gloc,
    SplitEntry split,
    ExpenseParticipant p,
    Locale? locale,
  ) {
    final part = split.parts[p.id] ?? 0;
    final shares = split.mode == SplitMode.shares;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: PartRow(
        key: ValueKey('default-split-${split.mode.name}-${p.id}'),
        participant: p,
        sub: part == 0
            ? gloc.split_default_left_out
            : shares
            ? '${SplitText.tenths(part * 10000 / split.sum, locale)}%'
            : null,
        trailing: shares
            ? ShareStepper(
                name: p.name,
                part: part,
                locale: locale,
                onChanged: (v) => _setPart(p.id, v),
              )
            : PartField(
                value: part,
                suffix: '%',
                semanticsLabel: gloc.split_part_of(p.name),
                onChanged: (v) => _setPart(p.id, v ?? 0),
              ),
      ),
    );
  }

  Widget _status(gen.AppLocalizations gloc, SplitEntry split, Locale? locale) {
    String format(int v) => '${SplitText.hundredths(v, locale)}%';
    final missing = split.missing(0);
    final rest = split.restTo(_people, 0);
    return PartsStatus(
      ok: split.isComplete(0),
      text: missing == 0
          ? gloc.split_total_ok(format(split.sum), format(10000))
          : PartsStatus.missingText(gloc, missing, format),
      actionLabel: rest == null ? null : gloc.split_give_rest(rest.name),
      onAction: rest == null ? null : () => _setPart(rest.id, missing),
    );
  }
}
