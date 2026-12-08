import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// What the pay sheet was left with.
enum SettlePayAction { markPaid, editPayouts }

/// Opens [SettlePaySheet]; returns what to do next, or null when dismissed.
Future<SettlePayAction?> showSettlePaySheet(
  BuildContext context, {
  required ExpenseGroup group,
  required ExpenseParticipant from,
  required ExpenseParticipant to,
  required double amount,
  required String money,
  Future<bool> Function(Uri link)? open,
}) => showAppBottomSheet<SettlePayAction>(
  context: context,
  isScrollControlled: true,
  builder: (_) => SettlePaySheet(
    group: group,
    from: from,
    to: to,
    amount: amount,
    money: money,
    open: open ?? _openExternally,
  ),
);

Future<bool> _openExternally(Uri link) =>
    launchUrl(link, mode: LaunchMode.externalApplication);

/// A payment still to make in Settle up, tapped (#876, canvas Pay876C2):
/// how [to] gets paid — a button for each way with a link (PayPal with the
/// amount filled in, Revolut), the IBAN or phone number to copy — and Mark
/// as paid. When [to] has no ways yet, it says so and offers to add one.
/// Caravella never moves money: it opens the service or copies the details.
class SettlePaySheet extends StatelessWidget {
  final ExpenseGroup group;
  final ExpenseParticipant from;
  final ExpenseParticipant to;
  final double amount;
  final String money;
  final Future<bool> Function(Uri link) open;

  const SettlePaySheet({
    super.key,
    required this.group,
    required this.from,
    required this.to,
    required this.amount,
    required this.money,
    this.open = _openExternally,
  });

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final ways = group.payoutsOf(to.id);
    final links = [
      for (final w in ways)
        if (w.link(amount: amount, currencyCode: group.currencyCode)
            case final link?)
          (w, link),
    ];
    final toCopy = [
      for (final w in ways)
        if (w.link() == null) w,
    ];
    void pop(SettlePayAction action) => Navigator.of(context).pop(action);
    final big = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
      textStyle: WidgetStatePropertyAll(theme.textTheme.titleSmall),
    );

    Future<void> launch(Uri link) async {
      var opened = false;
      try {
        opened = await open(link);
      } catch (e) {
        LoggerService.warning('Could not open $link: $e', name: 'ui.balances');
      }
      // No app or browser for it: the link to paste somewhere else.
      if (!opened && context.mounted) {
        await Clipboard.setData(ClipboardData(text: link.toString()));
        if (context.mounted) AppToast.show(context, gloc.settle_pay_copied);
      }
    }

    Widget copyTile(Payout way) => Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      decoration: BoxDecoration(
        color: s.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${way.kind.label} · ${to.name}',
                  style: AppTextStyles.subtle(context),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  way.display,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: gloc.settle_pay_copy(way.kind.label),
            icon: Icon(Icons.copy_rounded, color: s.primary),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: way.value));
              if (context.mounted) {
                AppToast.show(
                  context,
                  gloc.settle_pay_copied,
                  type: ToastType.success,
                );
              }
            },
          ),
        ],
      ),
    );

    return CaravellaBottomSheetScaffold(
      title: gloc.settle_pay_title(from.name, money, to.name),
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ways.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: s.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.account_balance_wallet_outlined, color: s.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gloc.payouts_title(to.name),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          gloc.payouts_hint,
                          style: AppTextStyles.subtle(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: big,
              icon: const Icon(Icons.add_rounded),
              label: Text(gloc.payouts_add),
              onPressed: () => pop(SettlePayAction.editPayouts),
            ),
          ] else ...[
            for (final (i, (way, link)) in links.indexed) ...[
              if (i > 0) const SizedBox(height: 8),
              (i == 0 ? FilledButton.icon : FilledButton.tonalIcon)(
                style: big,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(gloc.settle_pay_with(way.kind.label)),
                onPressed: () => launch(link),
              ),
            ],
            for (final way in toCopy) ...[
              if (links.isNotEmpty || way != toCopy.first)
                const SizedBox(height: 8),
              copyTile(way),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Text(
                gloc.settle_pay_note,
                style: AppTextStyles.subtle(context),
              ),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: big,
            icon: const Icon(Icons.check_rounded),
            label: Text(gloc.settle_mark_paid),
            onPressed: () => pop(SettlePayAction.markPaid),
          ),
          if (ways.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: () => pop(SettlePayAction.editPayouts),
                child: Text(gloc.payouts_edit(to.name)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The services [ways] name, for a row: "PayPal · IBAN".
String payoutsLabel(List<Payout> ways) =>
    ways.map((w) => w.kind.label).join(' · ');
