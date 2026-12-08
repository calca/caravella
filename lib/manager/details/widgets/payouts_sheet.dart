import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

/// Opens [PayoutsSheet] for [name] with their [current] ways; returns the
/// ways saved (empty: all removed), or null when dismissed.
Future<List<Payout>?> showPayoutsSheet(
  BuildContext context, {
  required String name,
  required List<Payout> current,
}) => showAppBottomSheet<List<Payout>>(
  context: context,
  isScrollControlled: true,
  builder: (_) => PayoutsSheet(name: name, current: current),
);

/// How a person gets paid (#876, canvas Pay876B): one row per service —
/// PayPal, Revolut, Satispay, IBAN —; tapping one opens its field, filled
/// in for the ones they have. Save checks each (an IBAN's check digits, a
/// phone number…) and returns them; Caravella never moves money.
class PayoutsSheet extends StatefulWidget {
  final String name;
  final List<Payout> current;

  const PayoutsSheet({super.key, required this.name, required this.current});

  @override
  State<PayoutsSheet> createState() => _PayoutsSheetState();
}

class _PayoutsSheetState extends State<PayoutsSheet> {
  final _fields = {
    for (final kind in PayoutKind.values) kind: TextEditingController(),
  };
  final _focus = {for (final kind in PayoutKind.values) kind: FocusNode()};
  final _open = <PayoutKind>{};
  final _invalid = <PayoutKind>{};

  @override
  void initState() {
    super.initState();
    for (final way in widget.current) {
      _fields[way.kind]!.text = way.display;
      _open.add(way.kind);
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _openField(PayoutKind kind) {
    setState(() => _open.add(kind));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focus[kind]!.requestFocus(),
    );
  }

  void _remove(PayoutKind kind) => setState(() {
    _fields[kind]!.clear();
    _open.remove(kind);
    _invalid.remove(kind);
  });

  void _save() {
    final ways = <Payout>[];
    final invalid = <PayoutKind>{};
    for (final kind in PayoutKind.values) {
      final text = _fields[kind]!.text.trim();
      if (!_open.contains(kind) || text.isEmpty) continue;
      final way = Payout.parse(kind, text);
      way == null ? invalid.add(kind) : ways.add(way);
    }
    if (invalid.isNotEmpty) {
      setState(
        () => _invalid
          ..clear()
          ..addAll(invalid),
      );
      return;
    }
    Navigator.of(context).pop(ways);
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

    Widget row(PayoutKind kind) {
      if (!_open.contains(kind)) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: PayoutBadge(kind: kind),
          title: Text(kind.label),
          trailing: Icon(Icons.add_rounded, color: s.primary),
          onTap: () => _openField(kind),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 8, right: 16),
              child: PayoutBadge(kind: kind),
            ),
            Expanded(
              child: TextField(
                controller: _fields[kind],
                focusNode: _focus[kind],
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: kind == PayoutKind.satispay
                    ? TextInputType.phone
                    : TextInputType.visiblePassword,
                textCapitalization: kind == PayoutKind.iban
                    ? TextCapitalization.characters
                    : TextCapitalization.none,
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
                onChanged: (_) {
                  if (_invalid.remove(kind)) setState(() {});
                },
                decoration: InputDecoration(
                  labelText: kind.label,
                  hintText: _hint(gloc, kind),
                  errorText: _invalid.contains(kind)
                      ? gloc.payouts_invalid
                      : null,
                  suffixIcon: IconButton(
                    tooltip: gloc.payouts_remove(kind.label),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => _remove(kind),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: CaravellaBottomSheetScaffold(
        title: gloc.payouts_title(widget.name),
        scrollable: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(
                gloc.payouts_sheet_hint,
                style: AppTextStyles.subtle(context),
              ),
            ),
            for (final kind in PayoutKind.values) row(kind),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                textStyle: theme.textTheme.titleSmall,
              ),
              child: Text(gloc.save),
            ),
          ],
        ),
      ),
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
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: s.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          switch (kind) {
            PayoutKind.paypal => 'PP',
            PayoutKind.revolut => 'R',
            PayoutKind.satispay => 'S',
            PayoutKind.iban => 'IBAN',
          },
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: s.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
