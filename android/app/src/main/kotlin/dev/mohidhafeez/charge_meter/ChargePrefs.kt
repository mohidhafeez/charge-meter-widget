package dev.mohidhafeez.charge_meter

import android.content.Context
import android.content.SharedPreferences

data class ChargeSettings(
    val unitMode: String = UNIT_AUTO,
    val signMode: String = SIGN_AUTO,
    val liveMonitorEnabled: Boolean = true,
    val monitorMode: String = MODE_ALWAYS,
    val refreshIntervalSec: Int = 2,
    val widgetTheme: String = THEME_DARK,
    val darkMode: Boolean = true,
    val tempUnit: String = TEMP_C,
    val voltageUnit: String = VOLT_V,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "unitMode" to unitMode,
        "signMode" to signMode,
        "liveMonitorEnabled" to liveMonitorEnabled,
        "monitorMode" to monitorMode,
        "refreshIntervalSec" to refreshIntervalSec,
        "widgetTheme" to widgetTheme,
        "darkMode" to darkMode,
        "tempUnit" to tempUnit,
        "voltageUnit" to voltageUnit,
    )

    companion object {
        const val UNIT_AUTO = "auto"
        const val UNIT_MICROAMPS = "ua"
        const val UNIT_MILLIAMPS = "ma"

        const val SIGN_AUTO = "auto"
        const val SIGN_NORMAL = "normal"
        const val SIGN_INVERTED = "inverted"

        const val MODE_ALWAYS = "always"
        const val MODE_CHARGING_ONLY = "charging"

        const val THEME_DARK = "dark"
        const val THEME_GLASS = "glass"
        const val THEME_LIGHT = "light"

        const val TEMP_C = "C"
        const val TEMP_F = "F"

        const val VOLT_V = "V"
        const val VOLT_MV = "mV"
    }
}

object ChargePrefs {
    private const val PREFS_NAME = "charge_meter_prefs"
    private const val KEY_UNIT_MODE = "unit_mode"
    private const val KEY_SIGN_MODE = "sign_mode"
    private const val KEY_LIVE_MONITOR = "live_monitor_enabled"
    private const val KEY_MONITOR_MODE = "monitor_mode"
    private const val KEY_REFRESH_INTERVAL = "refresh_interval_sec"
    private const val KEY_WIDGET_THEME = "widget_theme"
    private const val KEY_DARK_MODE = "dark_mode"
    private const val KEY_TEMP_UNIT = "temp_unit"
    private const val KEY_VOLTAGE_UNIT = "voltage_unit"
    private const val KEY_OBSERVED_UA = "observed_micro_amps"
    private const val KEY_LAST_CURRENT_MA = "last_current_ma"
    private const val KEY_LAST_POWER_W = "last_power_w"
    private const val KEY_LAST_SERVICE_ERROR = "last_service_error"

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
            monitorMode = p.getString(KEY_MONITOR_MODE, ChargeSettings.MODE_ALWAYS)
                ?: ChargeSettings.MODE_ALWAYS,
            refreshIntervalSec = p.getInt(KEY_REFRESH_INTERVAL, 2).coerceIn(1, 30),
            widgetTheme = p.getString(KEY_WIDGET_THEME, ChargeSettings.THEME_DARK)
                ?: ChargeSettings.THEME_DARK,
            darkMode = p.getBoolean(KEY_DARK_MODE, true),
            tempUnit = p.getString(KEY_TEMP_UNIT, ChargeSettings.TEMP_C)
                ?: ChargeSettings.TEMP_C,
            voltageUnit = p.getString(KEY_VOLTAGE_UNIT, ChargeSettings.VOLT_V)
                ?: ChargeSettings.VOLT_V,
        )
    }

    fun save(context: Context, settings: ChargeSettings) {
        prefs(context).edit()
            .putString(KEY_UNIT_MODE, settings.unitMode)
            .putString(KEY_SIGN_MODE, settings.signMode)
            .putBoolean(KEY_LIVE_MONITOR, settings.liveMonitorEnabled)
            .putString(KEY_MONITOR_MODE, settings.monitorMode)
            .putInt(KEY_REFRESH_INTERVAL, settings.refreshIntervalSec.coerceIn(1, 30))
            .putString(KEY_WIDGET_THEME, settings.widgetTheme)
            .putBoolean(KEY_DARK_MODE, settings.darkMode)
            .putString(KEY_TEMP_UNIT, settings.tempUnit)
            .putString(KEY_VOLTAGE_UNIT, settings.voltageUnit)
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

    fun getLastServiceError(context: Context): String? =
        prefs(context).getString(KEY_LAST_SERVICE_ERROR, null)

    fun setLastServiceError(context: Context, error: String?) {
        prefs(context).edit().apply {
            if (error == null) remove(KEY_LAST_SERVICE_ERROR)
            else putString(KEY_LAST_SERVICE_ERROR, error)
        }.apply()
    }
}
