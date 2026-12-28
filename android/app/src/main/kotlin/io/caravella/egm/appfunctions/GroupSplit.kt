package io.caravella.egm.appfunctions

import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * How a group's new expenses start split (#878), for an expense an agent
 * adds without the Flutter engine. The same rules as `GroupSplit` in
 * caravella_core: keep them in sync.
 */
internal object GroupSplit {

    /**
     * The `expenses` columns that say it, from the group's `default_split`
     * ([json]) and its [people] (ids, in the group's order); none when it is
     * split equally among everyone.
     */
    fun columns(json: String?, people: List<String>): Map<String, String> {
        if (json.isNullOrEmpty()) return emptyMap()
        val mode: String
        val parts: Map<String, Int>
        try {
            val rule = JSONObject(json)
            mode = rule.getString("mode")
            if (mode != "shares" && mode != "percent") return emptyMap()
            val typed = rule.getJSONObject("parts")
            // Who joined later: one share, or no percent.
            val missing = if (mode == "shares") 100 else 0
            parts = people.associateWith { typed.optInt(it, missing) }.filterValues { it > 0 }
        } catch (_: JSONException) {
            return emptyMap()
        }
        if (parts.isEmpty()) return emptyMap()
        if (parts.values.toSet().size == 1) {
            if (parts.size == people.size) return emptyMap()
            return mapOf("shared_with" to JSONArray(parts.keys.toList()).toString())
        }
        val whole = if (mode == "percent") toHundred(parts) else parts
        val split = JSONObject().put("mode", mode).put("parts", JSONObject(whole))
        return mapOf("split" to split.toString())
    }

    /** [parts] brought back to 100.00% (`allocateCents`). */
    private fun toHundred(parts: Map<String, Int>): Map<String, Int> {
        val all = parts.values.sumOf { it.toLong() }
        val total = 10_000L
        val shares = parts.mapValues { (total * it.value / all).toInt() }.toMutableMap()
        val missing = (total - shares.values.sum()).toInt()
        parts.keys
            .sortedWith(compareByDescending<String> { total * parts.getValue(it) % all }.thenBy { it })
            .take(missing)
            .forEach { shares[it] = shares.getValue(it) + 1 }
        return shares.filterValues { it > 0 }
    }
}
