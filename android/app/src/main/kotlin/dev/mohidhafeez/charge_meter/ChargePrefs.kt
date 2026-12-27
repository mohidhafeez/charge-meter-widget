package dev.mohidhafeez.charge_meter

import android.content.Context
import android.content.SharedPreferences

data class ChargeSettings(
    val unitMode: String = UNIT_AUTO,
    val signMode: String = SIGN_AUTO,
    val liveMonitorEnabled: Boolean = true,
    val refreshIntervalSec: Int = 3,
    val widgetTheme: String = THEME_DARK,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "unitMode" to unitMode,
        "signMode" to signMode,
        "liveMonitorEnabled" to liveMonitorEnabled,
        "refreshIntervalSec" to refreshIntervalSec,
        "widgetTheme" to widgetTheme,
    )

    companion object {
        const val UNIT_AUTO = "auto"
        const val UNIT_MICROAMPS = "ua"
        const val UNIT_MILLIAMPS = "ma"

        const val SIGN_AUTO = "auto"
        const val SIGN_NORMAL = "normal"
        const val SIGN_INVERTED = "inverted"

        const val THEME_DARK = "dark"
        const val THEME_GLASS = "glass"
        const val THEME_LIGHT = "light"
    }
}

object ChargePrefs {
    private const val PREFS_NAME = "charge_meter_prefs"
    private const val KEY_UNIT_MODE = "unit_mode"
    private const val KEY_SIGN_MODE = "sign_mode"
    private const val KEY_LIVE_MONITOR = "live_monitor_enabled"
    private const val KEY_REFRESH_INTERVAL = "refresh_interval_sec"
    private const val KEY_WIDGET_THEME = "widget_theme"
    private const val KEY_OBSERVED_UA = "observed_micro_amps"
    private const val KEY_LAST_CURRENT_MA = "last_current_ma"
    private const val KEY_LAST_POWER_W = "last_power_w"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun load(context: Context): ChargeSettings {
        val p = prefs(context)
        return ChargeSettings(
            unitMode = p.getString(KEY_UNIT_MODE, ChargeSettings.UNIT_AUTO)
                ?: ChargeSettings.UNIT_AUTO,
            signMode = p.getString(KEY_SIGN_MODE, ChargeSettings.SIGN_AUTO)
                ?: ChargeSettings.SIGN_AUTO,
            liveMonitorEnabled = p.getBoolean(KEY_LIVE_MONITOR, true),
            refreshIntervalSec = p.getInt(KEY_REFRESH_INTERVAL, 3).coerceIn(1, 30),
            widgetTheme = p.getString(KEY_WIDGET_THEME, ChargeSettings.THEME_DARK)
                ?: ChargeSettings.THEME_DARK,
        )
    }

    fun save(context: Context, settings: ChargeSettings) {
        prefs(context).edit()
            .putString(KEY_UNIT_MODE, settings.unitMode)
            .putString(KEY_SIGN_MODE, settings.signMode)
            .putBoolean(KEY_LIVE_MONITOR, settings.liveMonitorEnabled)
            .putInt(KEY_REFRESH_INTERVAL, settings.refreshIntervalSec.coerceIn(1, 30))
            .putString(KEY_WIDGET_THEME, settings.widgetTheme)
            .apply()
    }

    fun isObservedMicroAmps(context: Context): Boolean =
        prefs(context).getBoolean(KEY_OBSERVED_UA, false)

    fun setObservedMicroAmps(context: Context, value: Boolean) {
        prefs(context).edit().putBoolean(KEY_OBSERVED_UA, value).apply()
    }

    fun saveLastReading(context: Context, currentMa: Double, powerWatts: Double) {
        prefs(context).edit()
            .putFloat(KEY_LAST_CURRENT_MA, currentMa.toFloat())
            .putFloat(KEY_LAST_POWER_W, powerWatts.toFloat())
            .apply()
    }
}
