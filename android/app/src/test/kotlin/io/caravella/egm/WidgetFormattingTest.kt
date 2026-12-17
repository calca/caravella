package io.caravella.egm

import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Plain-JVM unit tests for the pure helpers in WidgetFormatting.kt.
 */
class WidgetFormattingTest {

    @Test
    fun `formatWidgetAmount pads to two decimals, symbol where the language puts it`() {
        assertEquals("€12.50", formatWidgetAmount(12.5, "€", Locale.US))
        assertEquals("€0.00", formatWidgetAmount(0.0, "€", Locale.US))
        assertEquals("USD1234.56", formatWidgetAmount(1234.5649, "USD", Locale.US))
        assertEquals("12,50 €", formatWidgetAmount(12.5, "€", Locale.ITALY))
    }

    @Test
    fun `placeCurrency follows the language, sign first`() {
        assertEquals("42 €", placeCurrency("42", "€", Locale.ITALY))
        assertEquals("€42", placeCurrency("42", "€", Locale.US))
        assertEquals("€ 42", placeCurrency("42", "€", Locale.forLanguageTag("pt-BR")))
        assertEquals("-€42", placeCurrency("-42", "€", Locale.US))
    }
}
