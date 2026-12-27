import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'record_payment_sheet.dart';

/// Balances of a group: for each participant what they get back (bar to the
/// right, primary) or owe (bar to the left, lighter primary — no alarming
/// red), then Settle up: the payments still to make ([computeSettlements]),
/// each with a reminder to share, followed by the ones already ticked as
/// paid ([ExpenseGroup.payments]), and a button sharing the whole summary.
///
/// The control at the right of a payment still to make opens the Record a
/// payment sheet filled in with it (Save pays it in full; a smaller amount
/// pays part of it); on one already made it ticks it back to not paid
/// ([unmarkPayment]). The last row, Record a payment, opens the sheet empty:
/// any payment between two people (#838). The new payments go to
/// [onPaymentsChanged]; without it the rows are read-only.
///
/// How each person gets paid (#876, canvas Pay27F1–F3): the payment sheet
/// opened from a payment still to make has "How to pay Anna" above Mark as
/// paid — open PayPal, copy the IBAN, or add Anna's ways right there, saved
/// through [onPayoutsChanged]. The reminder carries them too.
///
/// [share] defaults to the system share sheet (overridable in tests).
class GroupBalancesView extends StatelessWidget {
  final ExpenseGroup group;
  final Future<void> Function(String text) share;
  final Future<void> Function(List<SettlePayment> payments)? onPaymentsChanged;
  final Future<void> Function(String participantId, List<Payout> payouts)?
  onPayoutsChanged;

  const GroupBalancesView({
    super.key,
    required this.group,
    this.share = _systemShare,
    this.onPaymentsChanged,
    this.onPayoutsChanged,
  });

  static Future<void> _systemShare(String text) =>
      SharePlus.instance.share(ShareParams(text: text));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    // Whole cents, the same as Settle up: no 0.01 left once all is paid.
    final balances = outstandingBalances(group);
    final paidTotals = group.getParticipantTotals();
    final settlements = computeSettlements(group);
    final byId = {for (final p in group.participants) p.id: p};
    final rows = group.participants.toList()
      ..sort((a, b) => (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0));
    final maxAbs = balances.values.fold<double>(
      0,
      (m, v) => v.abs() > m ? v.abs() : m,
    );
    final number = NumberFormat(
      '#,##0.00',
      Localizations.localeOf(context).toString(),
    );
    String money(double v) => CurrencyDisplay.place(
      number.format(v.abs()),
      group.currency,
      Localizations.localeOf(context),
    );
    final day = DateFormat.MMMd(Localizations.localeOf(context).toString());
    final paid = [...group.payments]..sort((a, b) => b.date.compareTo(a.date));
    // Payments ticked in Settle up move money too: say so next to what
    // each person paid in expenses, or "Paid 0.00 € in all" looks wrong for
    // someone who just paid back.
    final sent = <String, double>{};
    final received = <String, double>{};
    for (final pay in group.payments) {
      sent[pay.fromId] = (sent[pay.fromId] ?? 0) + pay.amount;
      received[pay.toId] = (received[pay.toId] ?? 0) + pay.amount;
    }
    String paidLabel(String id) {
      final total = money(paidTotals[id] ?? 0);
      final out = sent[id] ?? 0;
      final back = received[id] ?? 0;
      if (out > 0) return gloc.balance_paid_and_settled(total, money(out));
      if (back > 0) return gloc.balance_paid_and_received(total, money(back));
      return gloc.balance_paid_total(total);
    }

    final onChanged = onPaymentsChanged;
    // Only one person: nothing to settle, no balances to compare.
    final alone = group.participants.length == 1;
    // With an expense for only some people (#733) there's no one share
    // per person: no "share per person" card, the total alone.
    final evenly = !group.expenses.any(
      (e) => e.split != null || e.isSplitAmongSome(group.participants),
    );

    String summary() => [
      gloc.balances_share_title(group.title),
      for (final st in settlements)
        if ((byId[st.fromId], byId[st.toId]) case (final f?, final t?))
          '${f.name} → ${t.name}: ${money(st.amount)}',
      evenly
          ? gloc.balances_share_footer(
              money(group.getTotalExpenses()),
              money(
                group.participants.isEmpty
                    ? 0
                    : group.getTotalExpenses() / group.participants.length,
              ),
            )
          : gloc.balances_share_footer_total(money(group.getTotalExpenses())),
    ].join('\n');

    // A payment recorded in the sheet joins the ones already made.
    Future<void> record({
      String? from,
      String? to,
      double? amount,
      Future<void> Function()? onRemind,
    }) async {
      final payee = to;
      final save = onPayoutsChanged;
      final payment = await showRecordPaymentSheet(
        context,
        group: group,
        from: from,
        to: to,
        amount: amount,
        onRemind: onRemind,
        payouts: payee == null || amount == null
            ? null
            : group.payoutsOf(payee),
        onPayoutsChanged: payee == null || save == null
            ? null
            : (ways) => save(payee, ways),
      );
      if (payment != null && onChanged != null) {
        await onChanged([...group.payments, payment]);
      }
    }

    // The reminder, with how the receiver gets paid (#876).
    String reminder(
      Settlement st,
      ExpenseParticipant from,
      ExpenseParticipant to,
    ) => [
      gloc.balance_reminder_message(
        from.name,
        group.title,
        money(st.amount),
        to.name,
      ),
      if (group.payoutsOf(to.id) case final ways when ways.isNotEmpty) ...[
        '',
        for (final w in ways)
          w.reminderLine(
            amount: st.amount,
            currencyCode: group.currencyCode,
            holder: to.name,
          ),
      ],
    ].join('\n');

    Widget card(List<Widget> children) => CardOutline(
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: s.raisedSurface,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(children: children),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // What the balances are measured against: everyone owes the
          // same share of the total.
          if (group.participants.length > 1 && evenly) ...[
            _FairShareCard(
              share: group.getTotalExpenses() / group.participants.length,
              currency: group.currency,
              // The total is already in the header above.
              basis: gloc.balances_share_basis(group.participants.length),
            ),
            const SizedBox(height: 12),
          ],
          card([
            for (final p in rows)
              alone
                  // Alone: what they paid in all, no bar (canvas
                  // Fix26bSolo, rc.5).
                  ? _BalanceRow(
                      participant: p,
                      balance: paidTotals[p.id] ?? 0,
                      maxAbs: 0,
                      currency: group.currency,
                      paidLabel: gloc.balance_alone_paid,
                      showBar: false,
                      plain: true,
                      semanticLabel:
                          '${p.name}, ${gloc.balance_paid_total(money(paidTotals[p.id] ?? 0))}',
                    )
                  : _BalanceRow(
                      participant: p,
                      balance: balances[p.id] ?? 0,
                      maxAbs: maxAbs,
                      currency: group.currency,
                      paidLabel: paidLabel(p.id),
                      // Nobody owes anyone: an empty bar looked broken.
                      showBar: maxAbs >= 0.01,
                      semanticLabel:
                          '${_balanceLabel(gloc, p.name, balances[p.id] ?? 0, money)}, '
                          '${paidLabel(p.id)}',
                    ),
          ]),
          if (alone)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(
                gloc.balances_alone_hint,
                style: AppTextStyles.subtle(context),
              ),
            ),
          if (!alone) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: SettingsLabel(gloc.settle_up),
            ),
            card([
              if (settlements.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: s.primary),
                      const SizedBox(width: 12),
                      Text(
                        gloc.all_settled_up,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              for (var i = 0; i < settlements.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: s.outlineVariant.withValues(alpha: 0.5),
                  ),
                if (byId[settlements[i].fromId] case final from?)
                  if (byId[settlements[i].toId] case final to?)
                    _SettleRow(
                      from: from,
                      to: to,
                      amount: settlements[i].amount,
                      currency: group.currency,
                      semanticLabel: gloc.settlement_pays(
                        from.name,
                        to.name,
                        money(settlements[i].amount),
                      ),
                      // The whole row opens the payment, filled in: Mark as
                      // paid in full or in part (#838), or remind who pays.
                      // Read-only without a callback: the reminder alone.
                      onTap: onChanged == null
                          ? () => share(reminder(settlements[i], from, to))
                          : () => record(
                              from: settlements[i].fromId,
                              to: settlements[i].toId,
                              amount: settlements[i].amount,
                              onRemind: () =>
                                  share(reminder(settlements[i], from, to)),
                            ),
                      tapHint: onChanged == null
                          ? gloc.send_reminder
                          : gloc.settle_mark_paid,
                    ),
              ],
              for (var i = 0; i < paid.length; i++) ...[
                if (i > 0 || settlements.isNotEmpty)
                  Divider(
                    height: 1,
                    color: s.outlineVariant.withValues(alpha: 0.5),
                  ),
                if (byId[paid[i].fromId] case final from?)
                  if (byId[paid[i].toId] case final to?)
                    _SettleRow(
                      from: from,
                      to: to,
                      amount: paid[i].amount,
                      currency: group.currency,
                      paidLabel: gloc.settle_paid_on(day.format(paid[i].date)),
                      semanticLabel: gloc.settlement_paid(
                        from.name,
                        to.name,
                        money(paid[i].amount),
                      ),
                      toggleTooltip: gloc.settle_mark_unpaid,
                      onToggle: onChanged == null
                          ? null
                          : () => onChanged(
                              unmarkPayment(group, paid[i].id).payments,
                            ),
                    ),
              ],
              // Any payment between two people, not only a suggested one
              // (#838).
              if (onChanged != null && group.participants.length > 1) ...[
                Divider(
                  height: 1,
                  color: s.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.add_rounded, color: s.primary),
                  title: Text(
                    gloc.record_payment,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: s.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => record(),
                ),
              ],
            ]),
            if (settlements.isNotEmpty) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: s.primaryContainer,
                  foregroundColor: s.onPrimaryContainer,
                ),
                onPressed: () => share(summary()),
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(gloc.share_balances),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// The share each participant owes (total ÷ people), the reference the
/// balances below are measured against.
class _FairShareCard extends StatelessWidget {
  final double share;
  final String currency;
  final String basis;

  const _FairShareCard({
    required this.share,
    required this.currency,
    required this.basis,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final gloc = gen.AppLocalizations.of(context);
    final radius = BorderRadius.circular(20);
    final amount = CurrencyDisplay(
      value: share,
      currency: currency,
      valueFontSize: 22,
      currencyFontSize: 13,
      showDecimals: true,
    );
    // Large text: the amount under the title instead of beside it.
    final large = MediaQuery.textScalerOf(context).scale(14) / 14 >= 1.3;
    return Semantics(
      container: true,
      label:
          '${gloc.balances_share_per_person}: '
          '${CurrencyDisplay.formatLocalizedText(share, currency, Localizations.maybeLocaleOf(context))}, $basis',
      excludeSemantics: true,
      child: CardOutline(
        borderRadius: radius,
        child: Material(
          color: s.raisedSurface,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.surfaceContainerHighest,
                  ),
                  child: Icon(Icons.call_split_rounded, color: s.onSurface),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gloc.balances_share_per_person,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (large) ...[
                        const SizedBox(height: 4),
                        amount,
                        const SizedBox(height: 2),
                      ],
                      Text(
                        basis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!large) ...[const SizedBox(width: 8), amount],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  final ExpenseParticipant participant;
  final double balance;
  final double maxAbs;
  final String currency;
  final String semanticLabel;

  /// What they paid in all ("Paid 390.90 € in all"), under the row.
  final String paidLabel;

  /// The bar from the center; off when nobody owes anything.
  final bool showBar;

  /// [balance] is an amount to show as it is (no sign, no color).
  final bool plain;

  const _BalanceRow({
    required this.participant,
    required this.balance,
    required this.maxAbs,
    required this.currency,
    required this.semanticLabel,
    required this.paidLabel,
    this.showBar = true,
    this.plain = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final positive = balance >= 0;
    final settled = plain || balance.abs() < 0.01;
    // One hue: who gets money back in full primary, who owes in a lighter
    // primary (bar only — the amount stays onSurface, readable at AA).
    final barColor = settled
        ? s.onSurfaceVariant
        : positive
        ? s.primary
        : s.primary.withValues(alpha: 0.4);
    final textColor = settled || !positive ? s.onSurface : s.primary;
    final fraction = maxAbs == 0 ? 0.0 : balance.abs() / maxAbs;

    final name = Text(
      participant.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    final locale = Localizations.localeOf(context);
    final amount = Text(
      CurrencyDisplay.place(
        '${settled ? '' : (positive ? '+' : '−')}'
        '${NumberFormat('#,##0.00', locale.toString()).format(balance.abs())}',
        currency,
        locale,
      ),
      textAlign: TextAlign.end,
      maxLines: 1,
      style: theme.textTheme.titleSmall?.copyWith(
        color: textColor,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    // Bar from the center: right = gets back, left = owes.
    final bar = SizedBox(
      height: 12,
      child: LayoutBuilder(
        builder: (context, c) {
          final half = c.maxWidth / 2;
          final w = half * fraction;
          return Stack(
            children: [
              Positioned(
                left: half - 0.75,
                top: -2,
                bottom: -2,
                // onSurfaceVariant: outlineVariant vanished on the dark card.
                child: Container(
                  width: 1.5,
                  color: s.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
              Positioned(
                left: positive ? half : half - w,
                width: w,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    final avatar = ParticipantAvatar(participant: participant, size: 32);
    // Under the name, past the avatar.
    final paid = Padding(
      padding: const EdgeInsets.only(left: 42, top: 2),
      // Two lines at most: with large text "· 44.67 € received" was cut,
      // and amounts are never cut.
      child: Text(
        paidLabel,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
      ),
    );

    // Name, amount on one line; "paid" and the bar under them, from the
    // name's column (not under the avatar): the name has the whole line, so
    // it isn't cut ("gianlui…", found on the phones on 2026-12-09).
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                avatar,
                const SizedBox(width: 10),
                Expanded(child: name),
                const SizedBox(width: 8),
                amount,
              ],
            ),
            paid,
            if (showBar)
              Padding(
                padding: const EdgeInsets.only(left: 42, top: 8),
                child: bar,
              ),
          ],
        ),
      ),
    );
  }
}

/// One payment in Settle up (canvas Settle3 P1): avatar, "who → whom"
/// (wrapping when long), the amount at the right. One still to make is a
/// button opening it ([onTap], a chevron at the end); one made is struck
/// through with [paidLabel] under it and a filled check that ticks it back.
class _SettleRow extends StatelessWidget {
  final ExpenseParticipant from;
  final ExpenseParticipant to;
  final double amount;
  final String currency;
  final String semanticLabel;
  final String? paidLabel;
  final VoidCallback? onTap;
  final String? tapHint;
  final String? toggleTooltip;
  final VoidCallback? onToggle;

  const _SettleRow({
    required this.from,
    required this.to,
    required this.amount,
    required this.currency,
    required this.semanticLabel,
    this.paidLabel,
    this.onTap,
    this.tapHint,
    this.toggleTooltip,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final isPaid = paidLabel != null;
    final done = isPaid
        ? TextStyle(
            color: s.onSurfaceVariant,
            decoration: TextDecoration.lineThrough,
            decorationColor: s.onSurfaceVariant,
          )
        : null;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          ParticipantAvatar(participant: from, size: 36, decorative: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: from.name),
                      const TextSpan(text: '  →  '),
                      TextSpan(text: to.name),
                    ],
                  ),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)
                      .merge(done),
                ),
                if (paidLabel case final label?)
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: s.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CurrencyDisplay(
            value: amount,
            currency: currency,
            valueFontSize: 20,
            currencyFontSize: 13,
            showDecimals: true,
            color: isPaid ? s.onSurfaceVariant : null,
          ),
          if (onTap != null)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                Icons.chevron_right_rounded,
                color: s.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
    if (isPaid) {
      return Row(
        children: [
          Expanded(
            child: Semantics(
              label: semanticLabel,
              excludeSemantics: true,
              child: row,
            ),
          ),
          if (onToggle != null)
            IconButton(
              tooltip: toggleTooltip,
              isSelected: true,
              onPressed: onToggle,
              icon: Icon(Icons.schedule_rounded, color: s.onSurfaceVariant),
              selectedIcon: Icon(Icons.check_circle_rounded, color: s.primary),
            ),
        ],
      );
    }
    return Semantics(
      label: semanticLabel,
      hint: tapHint,
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: row,
      ),
    );
  }
}

/// What TalkBack reads for a balance: who gets back or owes how much, or
/// that they are even (it read "Anna gets back 0.00 €" once she had paid).
String _balanceLabel(
  gen.AppLocalizations gloc,
  String name,
  double balance,
  String Function(double) money,
) {
  if (balance.abs() < 0.01) return gloc.balance_even(name);
  return balance > 0
      ? gloc.balance_gets_back(name, money(balance))
      : gloc.balance_owes(name, money(balance));
}
