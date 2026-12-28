import 'package:caravella_core/caravella_core.dart';
import 'package:caravella_core_ui/caravella_core_ui.dart';
import 'package:flutter/services.dart';
import 'package:io_caravella_egm/l10n/app_localizations.dart' as gen;
import 'package:material_ui/material_ui.dart';

import '../validation/expense_validation_service.dart';

/// One person's line in an unequal split or among several payers (#878,
/// #879): their initials, name, a quiet line under it and, at the end, what
/// sets their part.
class PartRow extends StatelessWidget {
  final ExpenseParticipant participant;
  final String? sub;
  final Widget trailing;

  const PartRow({
    super.key,
    required this.participant,
    required this.trailing,
    this.sub,
  });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      children: [
        ParticipantAvatar(participant: participant, size: 28, decorative: true),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                participant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.listItemStrong(context),
              ),
              if (sub case final sub?)
                Text(sub, style: AppTextStyles.subtle(context)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        trailing,
      ],
    ),
  );
}

/// A small field for hundredths of something (cents, percent): "28.00".
/// Follows [value] while it isn't being typed in.
class PartField extends StatefulWidget {
  final int value;

  /// The typed value; null when emptied.
  final ValueChanged<int?> onChanged;
  final String semanticsLabel;

  /// After the figure: "%" or the currency.
  final String? suffix;

  /// Before it: the currency, in languages that write it there.
  final String? prefix;
  final bool enabled;

  const PartField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticsLabel,
    this.suffix,
    this.prefix,
    this.enabled = true,
  });

  @override
  State<PartField> createState() => _PartFieldState();
}

class _PartFieldState extends State<PartField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(PartField old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _follow() {
    if (_focus.hasFocus) return;
    final text = _format(widget.value);
    if (_controller.text != text) _controller.text = text;
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      // The figure is there to be replaced.
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    } else {
      _follow();
    }
  }

  /// "28.00" for money, "33.33" or "50" for a percent; nothing for zero.
  String _format(int value) {
    if (value <= 0) return '';
    final whole = widget.suffix == '%' && value % 100 == 0;
    final text = (value / 100).toStringAsFixed(whole ? 0 : 2);
    return text.replaceAll('.', _separator);
  }

  String get _separator =>
      CurrencyDisplay.formatRate(
        1.5,
        Localizations.maybeLocaleOf(context),
      ).contains(',')
      ? ','
      : '.';

  void _onChanged(String text) {
    final value = ExpenseValidationService.parseAmount(text);
    widget.onChanged(value == null ? null : (value * 100).round());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );
    final idle = border(s.outlineVariant.withValues(alpha: 0.6));
    return SizedBox(
      width: MediaQuery.textScalerOf(context).scale(112).clamp(112, 168),
      child: Semantics(
        label: widget.semanticsLabel,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          onChanged: _onChanged,
          textAlign: TextAlign.end,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}[.,]?\d{0,2}')),
          ],
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: s.raisedSurface,
            hintText: _hint,
            prefixText: widget.prefix,
            suffixText: widget.suffix == null ? null : ' ${widget.suffix}',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 14,
            ),
            border: idle,
            enabledBorder: idle,
            disabledBorder: idle,
            focusedBorder: border(s.primary, 2),
          ),
        ),
      ),
    );
  }

  String get _hint => widget.suffix == '%' ? '0' : '0${_separator}00';
}

/// Under the parts: whether they add up. [missing] in words ("10.00 €
/// missing") with an action to fix it, or, once they do, [ok].
class PartsStatus extends StatelessWidget {
  final String text;
  final bool ok;
  final String? actionLabel;
  final VoidCallback? onAction;

  const PartsStatus({
    super.key,
    required this.text,
    required this.ok,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    // A tint of green or amber over the page, with the page's own text.
    final background = (ok ? s.success : s.warning).withValues(alpha: 0.16);
    final foreground = s.onSurface;
    final style = theme.textTheme.labelLarge?.copyWith(color: foreground);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: AppSpacing.xs),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text(text, style: style),
              ),
            ),
            if (ok)
              ExcludeSemantics(
                child: Icon(Icons.check_rounded, size: 20, color: foreground),
              )
            else if (actionLabel != null)
              Flexible(
                child: TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: foreground,
                    padding: const EdgeInsets.only(left: AppSpacing.xs),
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(
                    actionLabel!,
                    textAlign: TextAlign.end,
                    style: style?.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: foreground,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// "10.00 € missing" / "5.00 € too much", in [format]'s unit.
  static String missingText(
    gen.AppLocalizations gloc,
    int missing,
    String Function(int hundredths) format,
  ) => missing > 0
      ? gloc.split_missing(format(missing))
      : gloc.split_too_much(format(-missing));
}
