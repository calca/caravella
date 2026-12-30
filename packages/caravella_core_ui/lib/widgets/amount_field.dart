import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../themes/form_theme.dart';
import 'currency_display.dart';

/// The amount field of the expense form and the budget sheet: the amount
/// large, the currency symbol small where the language puts it ("42,50 €",
/// "€42.50", see [CurrencyDisplay.symbolFirst]), typed with the language's
/// decimal separator (a comma or a dot is accepted either way, two decimals
/// at most). Read it back with [AmountField.parse].
class AmountField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;

  /// The currency symbol, before or after the amount as the language
  /// writes it.
  final String currency;

  /// What the field is, for screen readers ("Amount", "Amount per month"),
  /// read with the currency.
  final String label;
  final String? Function(String?)? validator;
  final void Function(String?)? onSaved;
  final VoidCallback? onSubmitted;
  final TextInputAction? textInputAction;
  final TextStyle? textStyle;
  final bool enabled;

  /// The amount at the start of the line (the expense page's header)
  /// instead of centered (the quick-add sheet).
  final bool alignStart;

  /// Shown before the amount, in [color], the currency symbol included:
  /// "+" for money in (#877), "+50 €", "+€50".
  final String? sign;

  /// The amount's and the currency's color instead of onSurface.
  final Color? color;

  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    required this.label,
    this.focusNode,
    this.validator,
    this.onSaved,
    this.onSubmitted,
    this.textInputAction,
    this.textStyle,
    this.enabled = true,
    this.alignStart = false,
    this.sign,
    this.color,
  });

  /// The amount in [text], with a comma or a dot as decimal separator;
  /// null when it isn't a number.
  static double? parse(String text) {
    if (text.isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  /// Used when the caller passes no focus node, so a tap beside the
  /// digits can still focus the field.
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final currency = widget.currency;
    final label = widget.label;
    final textStyle = widget.textStyle;
    final enabled = widget.enabled;
    final locale = Localizations.localeOf(context);
    final currencyAfter = !CurrencyDisplay.symbolFirst(locale);
    final alignStart = widget.alignStart;
    final theme = Theme.of(context);
    // Amount field: large bold number with smaller currency symbol.
    final currencySymbol = currency;
    final baseFontSize = theme.textTheme.displayMedium?.fontSize ?? 45.0;
    final decimalFontSize = baseFontSize * 0.40;
    final color = widget.color ?? theme.colorScheme.onSurface;

    final amountStyle =
        (textStyle ??
                theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                  height: 1.05,
                  letterSpacing: -0.5,
                ))
            ?.copyWith(color: color);
    final currencyStyle = theme.textTheme.displaySmall?.copyWith(
      fontSize: decimalFontSize,
      fontWeight: FontWeight.w400,
      color: color,
      height: 1.05,
      letterSpacing: 0,
    );

    final decimalSeparator = decimalSeparatorFor(locale);

    Widget field({required bool showHint}) => TextFormField(
      controller: controller,
      focusNode: _focus,
      enabled: enabled,
      style: amountStyle,
      textAlign: TextAlign.left,
      maxLines: 1,
      decoration: FormTheme.getBorderlessAmountDecoration(
        hintText: showHint ? '0${decimalSeparator}00' : '',
        hintStyle: amountStyle?.copyWith(color: color.withValues(alpha: 0.35)),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: widget.textInputAction ?? TextInputAction.next,
      validator: widget.validator,
      onSaved: widget.onSaved,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        _SimpleDecimalFormatter(decimalSeparator),
      ],
    );
    // The field is as wide as its text; with the currency right after it,
    // the "0.00" hint would also widen it once an amount is typed ("42   €"),
    // so it only shows on an empty field.
    final Widget amountField = currencyAfter
        ? ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => field(showHint: value.text.isEmpty),
          )
        : field(showHint: true);

    // Merged into the text field's own node, so TalkBack reads "Amount (€)"
    // on the field instead of only its "0.00" hint.
    // The whole line focuses the field: the field is only as wide as its
    // digits, so a tap on "€" or beside a short amount ("5") did nothing.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: enabled ? _focus.requestFocus : null,
      child: MergeSemantics(
        child: Semantics(
          label: '${label.replaceAll(' *', '')} ($currencySymbol)',
          child: Align(
            alignment: alignStart
                ? AlignmentDirectional.centerStart
                : Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // With the symbol first the sign is as small as it ("+€"),
                // with the symbol after as big as the digits ("+50 €").
                if (widget.sign case final sign?)
                  ExcludeSemantics(
                    child: Text(
                      sign,
                      style: currencyAfter ? amountStyle : currencyStyle,
                    ),
                  ),
                if (!currencyAfter) ...[
                  Text(currencySymbol, style: currencyStyle),
                  const SizedBox(width: 6),
                ],
                // Never past the edge, with a long amount in large text.
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: IntrinsicWidth(child: amountField),
                  ),
                ),
                if (currencyAfter) ...[
                  const SizedBox(width: 8),
                  Text(currencySymbol, style: currencyStyle),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The decimal separator of [locale], as the amount field shows it.
String decimalSeparatorFor(Locale locale) =>
    NumberFormat.decimalPattern(locale.toString()).symbols.DECIMAL_SEP;

/// Simple formatter for decimal input that handles basic decimal formatting
/// without complex locale-specific thousands separators
class _SimpleDecimalFormatter extends TextInputFormatter {
  /// What the field shows between units and decimals. The text is parsed by
  /// [AmountField.parse], which accepts both.
  final String decimalSeparator;

  const _SimpleDecimalFormatter(this.decimalSeparator);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Basic filtering - remove invalid characters
    String sanitized = newValue.text.replaceAll(RegExp(r'[^0-9.,]'), '');

    // Handle empty input
    if (sanitized.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Convert commas to dots for consistent decimal handling
    sanitized = sanitized.replaceAll(',', '.');

    // Only allow one decimal point
    final parts = sanitized.split('.');
    if (parts.length > 2) {
      // If more than one decimal point, keep only the first one and combine the rest
      sanitized = '${parts[0]}.${parts.sublist(1).join('')}';
      // Re-split after combining
      final newParts = sanitized.split('.');
      if (newParts.length == 2 && newParts[1].length > 2) {
        sanitized = '${newParts[0]}.${newParts[1].substring(0, 2)}';
      }
    } else if (parts.length == 2 && parts[1].length > 2) {
      // Limit decimal places to 2
      sanitized = '${parts[0]}.${parts[1].substring(0, 2)}';
    }

    // Don't allow leading decimal point without a number
    if (sanitized.startsWith('.')) {
      sanitized = '0$sanitized';
    }

    // Preserve cursor position at end if user was typing at end
    int cursorPosition = sanitized.length;
    if (oldValue.selection.baseOffset == oldValue.text.length &&
        newValue.selection.baseOffset == newValue.text.length) {
      cursorPosition = sanitized.length;
    } else {
      // Try to maintain relative cursor position
      cursorPosition = (newValue.selection.baseOffset).clamp(
        0,
        sanitized.length,
      );
    }

    return TextEditingValue(
      text: sanitized.replaceAll('.', decimalSeparator),
      selection: TextSelection.collapsed(offset: cursorPosition),
    );
  }
}
