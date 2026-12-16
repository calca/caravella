import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [link] in its app or the browser; false when nothing can.
typedef PayoutLinkOpener = Future<bool> Function(Uri link);

Future<bool> _openExternally(Uri link) =>
    launchUrl(link, mode: LaunchMode.externalApplication);

/// "How to pay Anna" in the payment sheet (#876, canvas Pay27F1–F3): a row
/// per way [name] gets paid — PayPal and Revolut open with the amount when
/// the service allows it, an IBAN or phone number is copied — and, right
/// in the box, adding one: pick the service, type it, Save. No second
/// sheet (never a sheet on a sheet). A long press on a way edits or
/// removes it. Caravella never moves money.
class PayoutsBox extends StatefulWidget {
  /// Who receives the payment.
  final String name;
  final List<Payout> payouts;

  /// For the links that take one (PayPal).
  final double amount;
  final String? currencyCode;

  /// Saves [name]'s ways in the group; null: read-only.
  final Future<void> Function(List<Payout> payouts)? onSaved;
  final PayoutLinkOpener? open;

  const PayoutsBox({
    super.key,
    required this.name,
    required this.payouts,
    required this.amount,
    this.currencyCode,
    this.onSaved,
    this.open,
  });

  @override
  State<PayoutsBox> createState() => _PayoutsBoxState();
}

class _PayoutsBoxState extends State<PayoutsBox> {
  late List<Payout> _ways = [...widget.payouts];
  final _field = TextEditingController();
  final _focus = FocusNode();

  /// The service being added or edited; null when not editing.
  PayoutKind? _kind;

  /// Editing one already saved (it can be removed), not adding.
  bool _existing = false;
  bool _invalid = false;
  bool _saving = false;

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  Iterable<PayoutKind> get _free =>
      PayoutKind.values.where((k) => !_ways.any((w) => w.kind == k));

  void _edit(PayoutKind kind, {String text = '', bool existing = false}) {
    setState(() {
      _kind = kind;
      _existing = existing;
      _invalid = false;
      _field.text = text;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _cancel() => setState(() {
    _kind = null;
    _invalid = false;
    _field.clear();
  });

  Future<void> _store(List<Payout> ways) async {
    setState(() => _saving = true);
    try {
      await widget.onSaved?.call(ways);
      if (mounted) {
        setState(() {
          _ways = ways;
          _kind = null;
          _field.clear();
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    final kind = _kind;
    if (kind == null || _saving) return;
    final way = Payout.parse(kind, _field.text.trim());
    if (way == null) {
      setState(() => _invalid = true);
      return;
    }
    await _store([
      for (final k in PayoutKind.values)
        if (k == kind) way else ?_ways.where((w) => w.kind == k).firstOrNull,
    ]);
  }

  Future<void> _remove() async {
    final kind = _kind;
    if (kind == null || _saving) return;
    await _store([
      for (final w in _ways)
        if (w.kind != kind) w,
    ]);
  }

  Future<void> _launch(Uri link) async {
    final gloc = gen.AppLocalizations.of(context);
    var opened = false;
    try {
      opened = await (widget.open ?? _openExternally)(link);
    } catch (e) {
      LoggerService.warning('Could not open $link: $e', name: 'ui.balances');
    }
    // No app or browser for it: the link to paste somewhere else.
    if (!opened && mounted) {
      await Clipboard.setData(ClipboardData(text: link.toString()));
      if (mounted) AppToast.show(context, gloc.settle_pay_copied);
    }
  }

  Future<void> _copy(Payout way) async {
    final gloc = gen.AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: way.value));
    if (mounted) {
      AppToast.show(context, gloc.settle_pay_copied, type: ToastType.success);
    }
  }

  String _hint(gen.AppLocalizations gloc, PayoutKind kind) => switch (kind) {
    PayoutKind.paypal => gloc.payouts_hint_paypal,
    PayoutKind.revolut => gloc.payouts_hint_revolut,
    PayoutKind.satispay => gloc.payouts_hint_satispay,
    PayoutKind.iban => gloc.payouts_hint_iban,
  };

  @override
  Widget build(BuildContext context) {
    final gloc = gen.AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final canEdit = widget.onSaved != null;
    final kind = _kind;
    final divider = Divider(
      height: 1,
      color: s.outlineVariant.withValues(alpha: 0.5),
    );

    Widget wayRow(Payout way) {
      final link = way.link(
        amount: widget.amount,
        currencyCode: widget.currencyCode,
      );
      return InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onLongPress: canEdit
            ? () => _edit(way.kind, text: way.display, existing: true)
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              PayoutBadge(kind: way.kind),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(way.kind.label, style: AppTextStyles.subtle(context)),
                    // An IBAN stays on one line, read in groups of four.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        way.display,
                        maxLines: 1,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (link != null)
                TextButton.icon(
                  onPressed: () => _launch(link),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(gloc.payouts_open),
                )
              else
                IconButton(
                  tooltip: gloc.settle_pay_copy(way.kind.label),
                  icon: Icon(Icons.copy_rounded, color: s.primary, size: 20),
                  onPressed: () => _copy(way),
                ),
            ],
          ),
        ),
      );
    }

    Widget editor(PayoutKind kind) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            gloc.payouts_title(widget.name),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!_existing) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _free)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: k == kind,
                    showCheckmark: false,
                    onSelected: (_) => _edit(k, text: _field.text),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _field,
            focusNode: _focus,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: kind == PayoutKind.satispay
                ? TextInputType.phone
                : TextInputType.visiblePassword,
            textCapitalization: kind == PayoutKind.iban
                ? TextCapitalization.characters
                : TextCapitalization.none,
            inputFormatters: [LengthLimitingTextInputFormatter(80)],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            decoration: InputDecoration(
              labelText: kind.label,
              hintText: _hint(gloc, kind),
              errorText: _invalid ? gloc.payouts_invalid : null,
            ),
          ),
          const SizedBox(height: 6),
          Text(gloc.payouts_sheet_hint, style: AppTextStyles.subtle(context)),
          const SizedBox(height: 4),
          Row(
            children: [
              if (_existing)
                IconButton(
                  tooltip: gloc.payouts_remove(kind.label),
                  onPressed: _saving ? null : _remove,
                  icon: Icon(Icons.delete_outline_rounded, color: s.error),
                ),
              const Spacer(),
              TextButton(
                onPressed: _saving ? null : _cancel,
                child: Text(gloc.cancel),
              ),
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text(gloc.save),
              ),
            ],
          ),
        ],
      ),
    );

    final add = _free.firstOrNull;
    final children = <Widget>[
      for (final (i, way) in _ways.indexed) ...[
        if (i > 0) divider,
        wayRow(way),
      ],
      if (kind != null) ...[
        if (_ways.isNotEmpty) divider,
        editor(kind),
      ] else if (_ways.isEmpty)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      gloc.payouts_title(widget.name),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      gloc.payouts_services,
                      style: AppTextStyles.subtle(context),
                    ),
                  ],
                ),
              ),
              if (canEdit && add != null)
                TextButton.icon(
                  onPressed: () => _edit(add),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(gloc.payouts_add_short),
                ),
            ],
          ),
        )
      else if (canEdit && add != null) ...[
        divider,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _edit(add),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(gloc.payouts_add_another),
          ),
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            gloc.payouts_box_title(widget.name),
            style: AppTextStyles.subtle(context),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: s.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// The service's initials in a rounded square: no brand logos, the theme's
/// own colors.
class PayoutBadge extends StatelessWidget {
  final PayoutKind kind;

  const PayoutBadge({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    Widget initials(String text) => Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: s.onPrimaryContainer,
        fontWeight: FontWeight.w700,
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: s.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: switch (kind) {
          // A bank, not four letters squeezed in the square.
          PayoutKind.iban => Icon(
            Icons.account_balance_rounded,
            size: 20,
            color: s.onPrimaryContainer,
          ),
          PayoutKind.paypal => initials('PP'),
          PayoutKind.revolut => initials('R'),
          PayoutKind.satispay => initials('S'),
        },
      ),
    );
  }
}
