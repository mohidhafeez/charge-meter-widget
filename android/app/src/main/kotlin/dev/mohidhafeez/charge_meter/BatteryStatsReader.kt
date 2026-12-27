package dev.mohidhafeez.charge_meter

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import kotlin.math.abs

data class BatterySnapshot(
    val currentMa: Double,
    val averageCurrentMa: Double,
    val rawCurrentNow: Int,
    val voltageVolts: Double,
    val powerWatts: Double,
    val temperatureC: Double,
    val levelPercent: Int,
    val isCharging: Boolean,
    val isPlugged: Boolean,
    val isFull: Boolean,
    val pluggedType: String,
    val statusLabel: String,
    val speedLabel: String,
    val healthLabel: String,
    val technology: String,
    val chargeCounterMah: Int?,
    val detectedUnit: String,
    val timestampMs: Long,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "currentMa" to currentMa,
        "averageCurrentMa" to averageCurrentMa,
        "rawCurrentNow" to rawCurrentNow,
        "voltageVolts" to voltageVolts,
        "powerWatts" to powerWatts,
        "temperatureC" to temperatureC,
        "levelPercent" to levelPercent,
        "isCharging" to isCharging,
        "isPlugged" to isPlugged,
        "isFull" to isFull,
        "pluggedType" to pluggedType,
        "statusLabel" to statusLabel,
        "speedLabel" to speedLabel,
        "healthLabel" to healthLabel,
        "technology" to technology,
        "chargeCounterMah" to chargeCounterMah,
        "detectedUnit" to detectedUnit,
        "timestampMs" to timestampMs,
    )
}

object BatteryStatsReader {
    fun isDevicePlugged(context: Context): Boolean {
        val intent = context.applicationContext.registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED),
        ) ?: return false
        val plugged = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0)
        return plugged != 0
    }

    fun read(context: Context): BatterySnapshot {
        val appContext = context.applicationContext
        val settings = ChargePrefs.load(appContext)
        val batteryManager =
            appContext.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val intent = appContext.registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED),
        )

        val rawNow = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW)
        val rawAvg = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_AVERAGE)
        val validRawNow = if (rawNow == Int.MIN_VALUE || rawNow == Int.MAX_VALUE) 0 else rawNow
        val validRawAvg = if (rawAvg == Int.MIN_VALUE || rawAvg == Int.MAX_VALUE) 0 else rawAvg

        val status = intent?.getIntExtra(
            BatteryManager.EXTRA_STATUS,
            BatteryManager.BATTERY_STATUS_UNKNOWN,
        ) ?: BatteryManager.BATTERY_STATUS_UNKNOWN
        val plugged = intent?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0
        val level = intent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = intent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val voltageMv = intent?.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) ?: 0
        val tempTenths = intent?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0
        val health = intent?.getIntExtra(
            BatteryManager.EXTRA_HEALTH,
            BatteryManager.BATTERY_HEALTH_UNKNOWN,
        ) ?: BatteryManager.BATTERY_HEALTH_UNKNOWN
        val technology = intent?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY) ?: "Li-ion"

        val levelPercent = if (level >= 0 && scale > 0) {
            ((level * 100f) / scale).toInt().coerceIn(0, 100)
        } else {
            batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                .takeIf { it in 0..100 } ?: 0
        }

        val isPlugged = plugged != 0
        val isFull = status == BatteryManager.BATTERY_STATUS_FULL
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING || (isPlugged && !isFull)

        val effectiveRaw = if (validRawNow != 0) validRawNow else validRawAvg
        val previouslyUa = ChargePrefs.isObservedMicroAmps(appContext)
        val isMicroAmps = when (settings.unitMode) {
            ChargeSettings.UNIT_MICROAMPS -> true
            ChargeSettings.UNIT_MILLIAMPS -> false
            else -> {
                val looksUa = abs(effectiveRaw) >= 10_000 || abs(validRawAvg) >= 10_000
                if (looksUa && !previouslyUa) {
                    ChargePrefs.setObservedMicroAmps(appContext, true)
                }
                looksUa || previouslyUa
            }
        }

        val divisor = if (isMicroAmps) 1000.0 else 1.0
        var currentMa = effectiveRaw / divisor
        var avgCurrentMa = validRawAvg / divisor

        currentMa = normalizeSign(currentMa, settings.signMode, isCharging, isPlugged, isFull)
        avgCurrentMa = normalizeSign(avgCurrentMa, settings.signMode, isCharging, isPlugged, isFull)

        val voltageVolts = voltageMv / 1000.0
        val powerWatts = if (voltageVolts > 0.0) {
            (abs(currentMa) / 1000.0) * voltageVolts
        } else {
            0.0
        }
        val temperatureC = tempTenths / 10.0

        val pluggedType = when (plugged) {
            BatteryManager.BATTERY_PLUGGED_AC -> "AC"
            BatteryManager.BATTERY_PLUGGED_USB -> "USB"
            BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless"
            BatteryManager.BATTERY_PLUGGED_DOCK -> "Dock"
            else -> "Battery"
        }

        val statusLabel = when {
            isFull && isPlugged -> "Full"
            status == BatteryManager.BATTERY_STATUS_CHARGING -> "Charging"
            isPlugged -> "Plugged In"
            status == BatteryManager.BATTERY_STATUS_DISCHARGING -> "Discharging"
            status == BatteryManager.BATTERY_STATUS_NOT_CHARGING -> "Not Charging"
            else -> "Battery"
        }

        val speedLabel = when {
            isFull && isPlugged -> "FULL"
            !isCharging -> "ON BATTERY"
            powerWatts >= 25.0 -> "SUPER FAST"
            powerWatts >= 15.0 -> "FAST CHARGE"
            powerWatts >= 7.5 -> "NORMAL"
            abs(currentMa) > 0.0 -> "SLOW"
            else -> "CHARGING"
        }

        val healthLabel = when (health) {
            BatteryManager.BATTERY_HEALTH_GOOD -> "Good"
            BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Overheat"
            BatteryManager.BATTERY_HEALTH_DEAD -> "Dead"
            BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Over Voltage"
            BatteryManager.BATTERY_HEALTH_COLD -> "Cold"
            else -> "Unknown"
        }

        val chargeCounterRaw = batteryManager.getIntProperty(
            BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER,
        )
        val chargeCounterMah = if (chargeCounterRaw > 0 && chargeCounterRaw != Int.MAX_VALUE) {
            chargeCounterRaw / 1000
        } else {
            null
        }

        ChargePrefs.saveLastReading(appContext, currentMa, powerWatts)

        return BatterySnapshot(
            currentMa = currentMa,
            averageCurrentMa = avgCurrentMa,
            rawCurrentNow = validRawNow,
            voltageVolts = voltageVolts,
            powerWatts = powerWatts,
            temperatureC = temperatureC,
            levelPercent = levelPercent,
            isCharging = isCharging,
            isPlugged = isPlugged,
            isFull = isFull,
            pluggedType = pluggedType,
            statusLabel = statusLabel,
            speedLabel = speedLabel,
            healthLabel = healthLabel,
            technology = technology.ifBlank { "Li-ion" },
            chargeCounterMah = chargeCounterMah,
            detectedUnit = if (isMicroAmps) "µA → mA" else "mA",
            timestampMs = System.currentTimeMillis(),
        )
    }

    private fun normalizeSign(
        value: Double,
        signMode: String,
        isCharging: Boolean,
        isPlugged: Boolean,
        isFull: Boolean,
    ): Double {
        if (value == 0.0) return 0.0
        return when (signMode) {
            ChargeSettings.SIGN_NORMAL -> value
            ChargeSettings.SIGN_INVERTED -> -value
            else -> {
                val magnitude = abs(value)
                when {
                    isCharging || (isPlugged && !isFull) -> magnitude
                    isFull && isPlugged -> 0.0
                    else -> -magnitude
                }
            }
        }
    }
}
