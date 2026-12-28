package io.caravella.egm.appfunctions

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** The same cases as caravella_core's `group_split_test.dart`. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class GroupSplitTest {
    private val people = listOf("anna", "luca", "marco")

    private fun parts(rule: String): Map<String, Int> {
        val split = JSONObject(GroupSplit.columns(rule, people).getValue("split"))
        val parts = split.getJSONObject("parts")
        return parts.keys().asSequence().associateWith { parts.getInt(it) }
    }

    @Test
    fun `no rule, or one that can't be read, is equal shares`() {
        for (rule in listOf(null, "", "{", "{\"mode\":\"amounts\",\"parts\":{\"anna\":1}}")) {
            assertEquals(emptyMap<String, String>(), GroupSplit.columns(rule, people))
        }
    }

    @Test
    fun `shares, one for who joined later`() {
        assertEquals(
            mapOf("anna" to 200, "luca" to 50, "marco" to 100),
            parts("{\"mode\":\"shares\",\"parts\":{\"anna\":200,\"luca\":50}}"),
        )
    }

    @Test
    fun `percentages go back to 100 without who left`() {
        assertEquals(
            mapOf("anna" to 6667, "luca" to 3333),
            parts("{\"mode\":\"percent\",\"parts\":{\"anna\":5000,\"luca\":2500,\"gone\":2500}}"),
        )
    }

    @Test
    fun `the same part for some only is saved as who it is for`() {
        val columns = GroupSplit.columns(
            "{\"mode\":\"shares\",\"parts\":{\"anna\":100,\"luca\":100,\"marco\":0}}", people,
        )
        assertEquals(setOf("shared_with"), columns.keys)
        assertEquals(JSONArray(listOf("anna", "luca")).toString(), columns["shared_with"])
    }
}
