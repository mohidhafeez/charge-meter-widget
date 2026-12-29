package dev.mohidhafeez.charge_meter

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.abs
import kotlin.math.max

object ChargeHistoryStore {
    private const val PREFS_NAME = "charge_meter_history"
    private const val KEY_SAMPLES = "speed_samples_json"
    private const val KEY_SESSIONS = "sessions_json"
    private const val KEY_TODAY_KEY = "charged_today_date"
    private const val KEY_TODAY_MAH = "charged_today_mah"
    private const val KEY_LAST_SAMPLE_TS = "last_sample_ts"
    private const val KEY_LAST_INTEGRATION_TS = "last_integration_ts"
    private const val KEY_ACTIVE_SESSION = "active_session_json"

    private const val MAX_SAMPLES = 480
    private const val MAX_SESSIONS = 40
    private const val MIN_SAMPLE_INTERVAL_MS = 30_000L

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun todayKey(ts: Long = System.currentTimeMillis()): String {
        val cal = Calendar.getInstance().apply { timeInMillis = ts }
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return "$y-$m-$d"
    }

    @Synchronized
    fun record(context: Context, snapshot: BatterySnapshot): Int {
        val p = prefs(context)
        val now = snapshot.timestampMs
        val currentDay = todayKey(now)
        val savedDay = p.getString(KEY_TODAY_KEY, currentDay)
        var todayMah = if (savedDay == currentDay) p.getFloat(KEY_TODAY_MAH, 0f).toDouble() else 0.0

        val lastIntTs = p.getLong(KEY_LAST_INTEGRATION_TS, 0L)
        if (lastIntTs > 0L && snapshot.isCharging && snapshot.currentMa > 0.0) {
            val dtMs = (now - lastIntTs).coerceIn(0L, 120_000L)
            todayMah += snapshot.currentMa * (dtMs / 3_600_000.0)
        }

        val editor = p.edit()
            .putString(KEY_TODAY_KEY, currentDay)
            .putFloat(KEY_TODAY_MAH, todayMah.toFloat())
            .putLong(KEY_LAST_INTEGRATION_TS, now)

        // Track active charging session
        val activeRaw = p.getString(KEY_ACTIVE_SESSION, null)
        if (snapshot.isCharging) {
            val active = if (activeRaw != null) {
                try {
                    JSONObject(activeRaw)
                } catch (_: Exception) {
                    null
                }
            } else {
                null
            }

            if (active == null) {
                val obj = JSONObject().apply {
                    put("startMs", now)
                    put("endMs", now)
                    put("startPercent", snapshot.levelPercent)
                    put("endPercent", snapshot.levelPercent)
                    put("sumWatts", abs(snapshot.powerWatts))
                    put("maxWatts", abs(snapshot.powerWatts))
                    put("count", 1)
                    put("speedLabel", snapshot.speedLabel)
                    put("mahAdded", 0.0)
                }
                editor.putString(KEY_ACTIVE_SESSION, obj.toString())
            } else {
                val dtMs = (now - active.optLong("endMs", now)).coerceIn(0L, 120_000L)
                val addMah = if (snapshot.currentMa > 0.0) {
                    snapshot.currentMa * (dtMs / 3_600_000.0)
                } else {
                    0.0
                }
                active.put("endMs", now)
                active.put("endPercent", max(active.optInt("endPercent", 0), snapshot.levelPercent))
                active.put("sumWatts", active.optDouble("sumWatts", 0.0) + abs(snapshot.powerWatts))
                active.put("maxWatts", max(active.optDouble("maxWatts", 0.0), abs(snapshot.powerWatts)))
                active.put("count", active.optInt("count", 1) + 1)
                active.put("mahAdded", active.optDouble("mahAdded", 0.0) + addMah)
                val avgW = active.optDouble("sumWatts", 0.0) / max(1, active.optInt("count", 1))
                active.put("speedLabel", speedLabelFor(avgW))
                editor.putString(KEY_ACTIVE_SESSION, active.toString())
            }
        } else if (activeRaw != null) {
            try {
                val active = JSONObject(activeRaw)
                val durationMs = active.optLong("endMs", now) - active.optLong("startMs", now)
                val deltaPct = active.optInt("endPercent", 0) - active.optInt("startPercent", 0)
                if (durationMs >= 60_000L || deltaPct >= 1) {
                    val count = max(1, active.optInt("count", 1))
                    val avgW = active.optDouble("sumWatts", 0.0) / count
                    val finalized = JSONObject().apply {
                        put("startMs", active.optLong("startMs", now))
                        put("endMs", active.optLong("endMs", now))
                        put("startPercent", active.optInt("startPercent", 0))
                        put("endPercent", active.optInt("endPercent", 0))
                        put("avgWatts", avgW)
                        put("maxWatts", active.optDouble("maxWatts", avgW))
                        put("mahAdded", active.optDouble("mahAdded", 0.0))
                        put("speedLabel", speedLabelFor(avgW))
                    }
                    val sessions = JSONArray(p.getString(KEY_SESSIONS, "[]"))
                    val updated = JSONArray()
                    updated.put(finalized)
                    for (i in 0 until minOf(sessions.length(), MAX_SESSIONS - 1)) {
                        updated.put(sessions.getJSONObject(i))
                    }
                    editor.putString(KEY_SESSIONS, updated.toString())
                }
            } catch (_: Exception) {
            }
            editor.remove(KEY_ACTIVE_SESSION)
        }

        // Persist periodic speed sample for history chart
        val lastSampleTs = p.getLong(KEY_LAST_SAMPLE_TS, 0L)
        if (now - lastSampleTs >= MIN_SAMPLE_INTERVAL_MS) {
            val samples = try {
                JSONArray(p.getString(KEY_SAMPLES, "[]"))
            } catch (_: Exception) {
                JSONArray()
            }
            val point = JSONObject().apply {
                put("ts", now)
                put("w", abs(snapshot.powerWatts))
                put("ma", snapshot.currentMa)
                put("pct", snapshot.levelPercent)
                put("c", snapshot.isCharging)
            }
            samples.put(point)
            val trimmed = if (samples.length() > MAX_SAMPLES) {
                val arr = JSONArray()
                for (i in (samples.length() - MAX_SAMPLES) until samples.length()) {
                    arr.put(samples.get(i))
                }
                arr
            } else {
                samples
            }
            editor.putString(KEY_SAMPLES, trimmed.toString())
            editor.putLong(KEY_LAST_SAMPLE_TS, now)
        }

        editor.apply()
        return todayMah.toInt()
    }

    fun getChargedTodayMah(context: Context): Int {
        val p = prefs(context)
        val currentDay = todayKey()
        if (p.getString(KEY_TODAY_KEY, currentDay) != currentDay) return 0
        return p.getFloat(KEY_TODAY_MAH, 0f).toInt()
    }

    fun getHistoryMap(context: Context): Map<String, Any> {
        val p = prefs(context)
        val samplesOut = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(p.getString(KEY_SAMPLES, "[]"))
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                samplesOut.add(
                    mapOf(
                        "timestampMs" to o.optLong("ts", 0L),
                        "powerWatts" to o.optDouble("w", 0.0),
                        "currentMa" to o.optDouble("ma", 0.0),
                        "levelPercent" to o.optInt("pct", 0),
                        "isCharging" to o.optBoolean("c", false),
                    ),
                )
            }
        } catch (_: Exception) {
        }

        val sessionsOut = mutableListOf<Map<String, Any>>()
        val activeRaw = p.getString(KEY_ACTIVE_SESSION, null)
        if (activeRaw != null) {
            try {
                val a = JSONObject(activeRaw)
                val count = max(1, a.optInt("count", 1))
                val avgW = a.optDouble("sumWatts", 0.0) / count
                sessionsOut.add(
                    mapOf(
                        "startMs" to a.optLong("startMs", 0L),
                        "endMs" to a.optLong("endMs", 0L),
                        "startPercent" to a.optInt("startPercent", 0),
                        "endPercent" to a.optInt("endPercent", 0),
                        "avgWatts" to avgW,
                        "maxWatts" to a.optDouble("maxWatts", avgW),
                        "mahAdded" to a.optDouble("mahAdded", 0.0),
                        "speedLabel" to speedLabelFor(avgW),
                        "isActive" to true,
                    ),
                )
            } catch (_: Exception) {
            }
        }

        try {
            val arr = JSONArray(p.getString(KEY_SESSIONS, "[]"))
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                sessionsOut.add(
                    mapOf(
                        "startMs" to o.optLong("startMs", 0L),
                        "endMs" to o.optLong("endMs", 0L),
                        "startPercent" to o.optInt("startPercent", 0),
                        "endPercent" to o.optInt("endPercent", 0),
                        "avgWatts" to o.optDouble("avgWatts", 0.0),
                        "maxWatts" to o.optDouble("maxWatts", 0.0),
                        "mahAdded" to o.optDouble("mahAdded", 0.0),
                        "speedLabel" to o.optString("speedLabel", "Charging"),
                        "isActive" to false,
                    ),
                )
            }
        } catch (_: Exception) {
        }

        return mapOf(
            "samples" to samplesOut,
            "sessions" to sessionsOut,
            "chargedTodayMah" to getChargedTodayMah(context),
        )
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
    }

    private fun speedLabelFor(avgWatts: Double): String = when {
        avgWatts >= 25.0 -> "Super Fast Charging"
        avgWatts >= 15.0 -> "Fast Charging"
        avgWatts >= 7.5 -> "Normal Charging"
        else -> "Slow Charging"
    }
}
