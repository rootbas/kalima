package com.example.kalima

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class PendingPointStore(context: Context) {
    private val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @Synchronized
    fun add(point: Map<String, Any>) {
        val array = JSONArray(prefs.getString(KEY, "[]"))
        array.put(
            JSONObject()
                .put("latitude", point["latitude"])
                .put("longitude", point["longitude"])
                .put("recordedAt", point["recordedAt"]),
        )
        prefs.edit().putString(KEY, array.toString()).apply()
    }

    @Synchronized
    fun drain(): List<Map<String, Any>> {
        val array = JSONArray(prefs.getString(KEY, "[]"))
        val points = mutableListOf<Map<String, Any>>()
        for (index in 0 until array.length()) {
            val item = array.getJSONObject(index)
            points.add(
                mapOf(
                    "latitude" to item.getDouble("latitude"),
                    "longitude" to item.getDouble("longitude"),
                    "recordedAt" to item.getLong("recordedAt"),
                ),
            )
        }
        prefs.edit().putString(KEY, "[]").apply()
        return points
    }

    companion object {
        private const val PREFS = "trail_log_tracking"
        private const val KEY = "pending_points"
    }
}
