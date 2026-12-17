import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:intl/intl.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import 'payouts_box.dart';

/// Opens [RecordPaymentSheet] for [group] and returns the payment saved,
/// or null when dismissed. [from], [to] and [amount] fill it in: a payment
/// suggested by Settle up, which can then be paid in part.
Future<SettlePayment?> showRecordPaymentSheet(
  BuildContext context, {
  required ExpenseGroup group,
  String? from,
  String? to,
  double? amount,
  Future<void> Function()? onRemind,
  List<Payout>? payouts,
  Future<void> Function(List<Payout> payouts)? onPayoutsChanged,
}) => showAppBottomSheet<SettlePayment>(
  context: context,
  isScrollControlled: true,
  // With the keyboard up for a way, the sheet stops under the status bar.
  useSafeArea: true,
  builder: (_) => RecordPaymentSheet(
    group: group,
    from: from,
    to: to,
    amount: amount,
    onRemind: onRemind,
    payouts: payouts,
    onPayoutsChanged: onPayoutsChanged,
  ),
);

/// A payment between two of the group's people (#838): who gives, to whom,
/// how much, when. It is not an expense: saved, it goes with the payments
/// already made in Settle up and only moves the two people's balances.
class RecordPaymentSheet extends StatefulWidget {
  final ExpenseGroup group;
  final String? from;
  final String? to;
  final double? amount;

  /// A payment from Settle up: "Remind (who pays)" under Mark as paid,
  /// sending the reminder (canvas Settle3, the row has no buttons).
  final Future<void> Function()? onRemind;

  /// A payment from Settle up: how the receiver gets paid (#876, canvas
  /// Pay27F1–F3), in a box above Mark as paid ([PayoutsBox]); null: none.
  final List<Payout>? payouts;

  /// Saves the receiver's ways, added or changed in the box.
  final Future<void> Function(List<Payout> payouts)? onPayoutsChanged;

  /// Opens a payment link (tests).
  final PayoutLinkOpener? openLink;

  const RecordPaymentSheet({
    super.key,
    required this.group,
    this.from,
    this.to,
    this.amount,
    this.onRemind,
    this.payouts,
    this.onPayoutsChanged,
    this.openLink,
  });

  @override
  State<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<RecordPaymentSheet> {
  final _amount = TextEditingController();
  ExpenseParticipant? _from;
  ExpenseParticipant? _to;

  /// Both people given (a payment from Settle up): shown, not chosen.
  bool get _fixedPeople => widget.from != null && widget.to != null;
  DateTime _date = DateTime.now();

  List<ExpenseParticipant> get _people => widget.group.participants;

  @override
  void initState() {
    super.initState();
    ExpenseParticipant? find(String? id) =>
        _people.where((p) => p.id == id).firstOrNull;
    _from = find(widget.from);
    _to = find(widget.to);
    _amount.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final amount = widget.amount;
    if (amount != null && _amount.text.isEmpty) {
      final locale = Localizations.localeOf(context).toString();
      _amount.text = amount
          .toStringAsFixed(2)
          .replaceAll(
            '.',
            NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP,
          );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double? get _value => AmountField.parse(_amount.text);

  bool get _ready =>
      _from != null && _to != null && _from!.id != _to!.id && (_value ?? 0) > 0;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _save() {
    if (!_ready) return;
    Navigator.of(context).pop(
      SettlePayment(
        fromId: _from!.id,
        toId: _to!.id,
        amount: (_value! * 100).round() / 100,
        date: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final today = DateUtils.isSameDay(_date, now);
    final day = DateFormat.MMMd(locale).format(_date);
    final from = _from;
    final to = _to;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text, style: AppTextStyles.subtle(context)),
    );
    Widget people(
      ExpenseParticipant? selected,
      ValueChanged<ExpenseParticipant> onSelected, {
      ExpenseParticipant? without,
    }) => ChipSelectorRow<ExpenseParticipant>(
      items: [
        for (final p in _people)
          if (p.id != without?.id) p,
      ],
      selected: selected,
      itemLabel: (p) => p.name,
      itemLeading: (p) =>
          ParticipantAvatar(participant: p, size: 28, decorative: true),
      onSelected: onSelected,
      sheetTitle: gloc.record_payment,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: CaravellaBottomSheetScaffold(
        title: gloc.record_payment,
        scrollable: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Opened from a payment in Settle up: who pays whom is that
            // payment's, not to change (rc.8); only how much and when.
            if (_fixedPeople && from != null && to != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                // The two people as chosen chips, not to change (canvas
                // Settle3Foglio): the same pills as the pickers below.
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (i, p) in [from, to].indexed) ...[
                      if (i == 1)
                        ExcludeSemantics(
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      FormPill(
                        label: p.name,
                        leading: ParticipantAvatar(
                          participant: p,
                          size: 28,
                          decorative: true,
                        ),
                        style: FormPillStyle.selected,
                        inert: true,
                        semanticsLabel:
                            '${i == 0 ? gloc.payment_from : gloc.payment_to}: ${p.name}',
                      ),
                    ],
                  ],
                ),
              )
            else ...[
              label(gloc.payment_from),
              people(from, (p) {
                setState(() {
                  _from = p;
                  if (_to?.id == p.id) _to = null;
                });
              }),
              const SizedBox(height: 16),
              label(gloc.payment_to),
              people(to, (p) => setState(() => _to = p), without: from),
              const SizedBox(height: 16),
            ],
            AmountField(
              controller: _amount,
              currency: widget.group.currency,
              label: gloc.payment_amount,
              textInputAction: TextInputAction.done,
              onSubmitted: _save,
            ),
            const SizedBox(height: 16),
            // A chip like who and to whom, and like an expense's date
            // (canvas Fix26bPagQuando, rc.5).
            label(gloc.payment_date),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FormPill(
                icon: Icons.event_outlined,
                label: today ? '${gloc.today}, $day' : day,
                onTap: _pickDate,
              ),
            ),
            if (from != null && to != null && from.id != to.id)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Text(
                  gloc.payment_not_expense(from.name, to.name),
                  style: AppTextStyles.subtle(context),
                ),
              ),
            if (widget.payouts case final ways?
                when _fixedPeople && to != null) ...[
              const SizedBox(height: 16),
              PayoutsBox(
                name: to.name,
                payouts: ways,
                amount: _value ?? widget.amount ?? 0,
                currencyCode: widget.group.currencyCode,
                onSaved: widget.onPayoutsChanged,
                open: widget.openLink,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _ready ? _save : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                textStyle: theme.textTheme.titleSmall,
              ),
              child: Text(_fixedPeople ? gloc.settle_mark_paid : gloc.save),
            ),
            if (widget.onRemind case final remind? when from != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: remind,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  textStyle: theme.textTheme.titleSmall,
                ),
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(gloc.remind_person(from.name)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
