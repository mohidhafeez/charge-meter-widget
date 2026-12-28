package dev.mohidhafeez.charge_meter

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock

object WidgetAlarmScheduler {
    private const val REQ_ALARM_TICK = 4201
    private const val SCREEN_OFF_RESUME_DELAY_MS = 10_000L
    private const val MIN_WATCHDOG_MS = 12_000L

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        return am.canScheduleExactAlarms()
    }

    fun shouldKeepUpdating(context: Context): Boolean {
        val settings = ChargePrefs.load(context)
        if (!settings.liveMonitorEnabled) return false
        if (!ChargeWidgetProvider.hasWidgets(context)) return false
        if (settings.monitorMode == ChargeSettings.MODE_CHARGING_ONLY &&
            !BatteryStatsReader.isDevicePlugged(context)
        ) {
            return false
        }
        return true
    }

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context.applicationContext, ChargeWidgetProvider::class.java).apply {
            action = ChargeWidgetProvider.ACTION_ALARM_TICK
        }
        return PendingIntent.getBroadcast(
            context.applicationContext,
            REQ_ALARM_TICK,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun scheduleWatchdog(context: Context) {
        val appContext = context.applicationContext
        if (!shouldKeepUpdating(appContext)) {
            cancel(appContext)
            return
        }
        val settings = ChargePrefs.load(appContext)
        val delayMs = maxOf(MIN_WATCHDOG_MS, settings.refreshIntervalSec.coerceIn(1, 30) * 4_000L)
        scheduleInternal(appContext, delayMs, allowExact = false)
    }

    fun scheduleNextTick(context: Context, overrideDelayMs: Long? = null) {
        val appContext = context.applicationContext
        if (!shouldKeepUpdating(appContext)) {
            cancel(appContext)
            return
        }
        val pm = appContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isInteractive = pm?.isInteractive ?: true
        if (!isInteractive) {
            // Non-wakeup ELAPSED_REALTIME alarm: zero drain while sleeping,
            // fires promptly as soon as the user wakes the screen.
            scheduleInternal(appContext, SCREEN_OFF_RESUME_DELAY_MS, allowExact = false)
            return
        }
        val settings = ChargePrefs.load(appContext)
        val delayMs = overrideDelayMs ?: (settings.refreshIntervalSec.coerceIn(1, 30) * 1_000L)
        scheduleInternal(appContext, delayMs, allowExact = true)
    }

    fun sync(context: Context) {
        val appContext = context.applicationContext
        if (!shouldKeepUpdating(appContext)) {
            cancel(appContext)
            return
        }
        if (ChargeMonitorService.isServiceRunning) {
            scheduleWatchdog(appContext)
        } else {
            scheduleNextTick(appContext)
        }
    }

    fun cancel(context: Context) {
        val appContext = context.applicationContext
        val am = appContext.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        am.cancel(pendingIntent(appContext))
    }

    private fun scheduleInternal(context: Context, delayMs: Long, allowExact: Boolean) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pi = pendingIntent(context)
        val triggerAt = SystemClock.elapsedRealtime() + delayMs.coerceAtLeast(1_000L)

        try {
            if (allowExact && canScheduleExactAlarms(context)) {
                am.setExact(AlarmManager.ELAPSED_REALTIME, triggerAt, pi)
            } else {
                am.setWindow(AlarmManager.ELAPSED_REALTIME, triggerAt, 1_000L, pi)
            }
        } catch (_: SecurityException) {
            try {
                am.set(AlarmManager.ELAPSED_REALTIME, triggerAt, pi)
            } catch (_: Exception) {
            }
        } catch (_: Exception) {
            try {
                am.set(AlarmManager.ELAPSED_REALTIME, triggerAt, pi)
            } catch (_: Exception) {
            }
        }
    }
}
