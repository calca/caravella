package io.caravella.egm

import java.text.DecimalFormat
import java.text.NumberFormat
import java.util.Locale

/**
 * Formats [amount] with 2 decimal places and the currency where [locale]
 * writes it, as the app does: "12.50 €" in Italian, "€12.50" in English.
 */
internal fun formatWidgetAmount(
    amount: Double,
    currency: String,
    locale: Locale = Locale.getDefault(),
): String = placeCurrency(String.format(locale, "%.2f", amount), currency, locale)

/**
 * [amount], already written, with [currency] before or after it as [locale]
 * writes currencies (CLDR): "42,50 €", "€42.50", "€ 42,50" (Brazil). The
 * language decides, not the currency. Mirrors CurrencyDisplay.place.
 */
internal fun placeCurrency(
    amount: String,
    currency: String,
    locale: Locale = Locale.getDefault(),
): String {
    val pattern = (NumberFormat.getCurrencyInstance(locale) as? DecimalFormat)?.toPattern() ?: ""
    if (!pattern.startsWith('¤')) return "$amount $currency"
    val gap = if (pattern.length > 1 && Character.isSpaceChar(pattern[1])) " " else ""
    val signed = amount.isNotEmpty() && amount[0] in "+-−"
    val sign = if (signed) amount.substring(0, 1) else ""
    return "$sign$currency$gap${if (signed) amount.substring(1) else amount}"
}
