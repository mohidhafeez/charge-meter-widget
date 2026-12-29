package dev.mohidhafeez.charge_meter

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

class ChargeWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snapshot = BatteryStatsReader.read(context)
        for (appWidgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, appWidgetId, snapshot)
        }
        ChargeMonitorService.syncWithState(context)
        WidgetAlarmScheduler.sync(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val snapshot = BatteryStatsReader.read(context)
        updateSingleWidget(context, appWidgetManager, appWidgetId, snapshot, newOptions)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        updateAllWidgets(context)
        ChargeMonitorService.syncWithState(context)
        WidgetAlarmScheduler.sync(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        ChargeMonitorService.stop(context)
        WidgetAlarmScheduler.cancel(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_ALARM_TICK -> {
                updateAllWidgets(context)
                if (!WidgetAlarmScheduler.shouldKeepUpdating(context)) {
                    WidgetAlarmScheduler.cancel(context)
                    return
                }
                if (!ChargeMonitorService.isServiceRunning) {
                    ChargeMonitorService.start(context)
                }
                if (ChargeMonitorService.isServiceRunning) {
                    WidgetAlarmScheduler.scheduleWatchdog(context)
                } else {
                    WidgetAlarmScheduler.scheduleNextTick(context)
                }
            }

            ACTION_REFRESH,
            Intent.ACTION_POWER_CONNECTED,
            Intent.ACTION_POWER_DISCONNECTED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_BOOT_COMPLETED,
            -> {
                updateAllWidgets(context)
                ChargeMonitorService.syncWithState(context)
                WidgetAlarmScheduler.sync(context)
            }
        }
    }

    companion object {
        const val ACTION_REFRESH = "dev.mohidhafeez.charge_meter.ACTION_REFRESH_WIDGET"
        const val ACTION_ALARM_TICK = "dev.mohidhafeez.charge_meter.ACTION_ALARM_TICK"

        fun hasWidgets(context: Context): Boolean = getWidgetIds(context).isNotEmpty()

        fun getWidgetIds(context: Context): IntArray {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ChargeWidgetProvider::class.java)
            return manager.getAppWidgetIds(component)
        }

        fun updateAllWidgets(context: Context, preloaded: BatterySnapshot? = null): BatterySnapshot {
            val appContext = context.applicationContext
            val snapshot = preloaded ?: BatteryStatsReader.read(appContext)
            val manager = AppWidgetManager.getInstance(appContext)
            val ids = getWidgetIds(appContext)
            for (id in ids) {
                updateSingleWidget(appContext, manager, id, snapshot)
            }
            return snapshot
        }

        fun requestPinWidget(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context)
            if (!manager.isRequestPinAppWidgetSupported) return false
            val provider = ComponentName(context, ChargeWidgetProvider::class.java)
            return manager.requestPinAppWidget(provider, null, null)
        }

        private enum class WidgetSize { COMPACT, STANDARD, LARGE }

        private fun classifySize(options: Bundle?): WidgetSize {
            if (options == null) return WidgetSize.STANDARD
            val minW = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180)
            val minH = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 84)
            return when {
                minW < 160 || minH < 68 -> WidgetSize.COMPACT
                minW >= 240 && minH >= 115 -> WidgetSize.LARGE
                else -> WidgetSize.STANDARD
            }
        }

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
            snapshot: BatterySnapshot,
            providedOptions: Bundle? = null,
        ) {
            val settings = ChargePrefs.load(context)
            val options = providedOptions ?: appWidgetManager.getAppWidgetOptions(appWidgetId)
            val size = classifySize(options)

            val layoutRes = when (size) {
                WidgetSize.COMPACT -> R.layout.widget_charge_compact
                WidgetSize.LARGE -> R.layout.widget_charge_large
                WidgetSize.STANDARD -> R.layout.widget_charge_meter
            }
            val views = RemoteViews(context.packageName, layoutRes)

            val bgRes = when (settings.widgetTheme) {
                ChargeSettings.THEME_LIGHT -> R.drawable.widget_bg_light
                ChargeSettings.THEME_GLASS -> R.drawable.widget_bg_glass
                else -> R.drawable.widget_bg_dark
            }
            views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)

            val isLight = settings.widgetTheme == ChargeSettings.THEME_LIGHT
            val primaryText = if (isLight) Color.parseColor("#0B1F14") else Color.parseColor("#F1FBF5")
            val secondaryText = if (isLight) Color.parseColor("#4B6356") else Color.parseColor("#8CA697")

            val accentColor = when {
                snapshot.isFull && snapshot.isPlugged -> Color.parseColor("#38BDF8")
                snapshot.isCharging && snapshot.powerWatts >= 15.0 ->
                    if (isLight) Color.parseColor("#15803D") else Color.parseColor("#22C55E")
                snapshot.isCharging && snapshot.powerWatts >= 7.5 ->
                    if (isLight) Color.parseColor("#16A34A") else Color.parseColor("#4ADE80")
                snapshot.isCharging -> Color.parseColor("#F59E0B")
                else -> if (isLight) Color.parseColor("#E11D48") else Color.parseColor("#FB7185")
            }

            val maRounded = snapshot.currentMa.roundToInt()
            val maText = when {
                maRounded > 0 -> "+$maRounded"
                maRounded < 0 -> "$maRounded"
                else -> "0"
            }

            val wattsText = String.format(Locale.US, "%.1f W", abs(snapshot.powerWatts))
            val voltsText = if (settings.voltageUnit == ChargeSettings.VOLT_MV) {
                "${(snapshot.voltageVolts * 1000.0).roundToInt()} mV"
            } else {
                String.format(Locale.US, "%.2f V", snapshot.voltageVolts)
            }
            val tempText = if (settings.tempUnit == ChargeSettings.TEMP_F) {
                String.format(Locale.US, "%.1f°F", (snapshot.temperatureC * 9.0 / 5.0) + 32.0)
            } else {
                String.format(Locale.US, "%.1f°C", snapshot.temperatureC)
            }
            val percentText = "${snapshot.levelPercent}%"
            val timePattern = if (size == WidgetSize.COMPACT) "HH:mm" else "HH:mm:ss"
            val updatedText = SimpleDateFormat(timePattern, Locale.getDefault())
                .format(Date(snapshot.timestampMs))

            val headerStatus = if (snapshot.isPlugged) {
                "${snapshot.speedLabel.uppercase(Locale.getDefault())} · ${snapshot.pluggedType}"
            } else {
                snapshot.statusLabel.uppercase(Locale.getDefault())
            }

            views.setTextViewText(R.id.widget_ma_value, maText)
            views.setTextColor(R.id.widget_ma_value, accentColor)
            views.setTextColor(R.id.widget_ma_unit, secondaryText)

            views.setTextViewText(R.id.widget_watts, wattsText)
            views.setTextColor(
                R.id.widget_watts,
                if (size == WidgetSize.LARGE) secondaryText else primaryText,
            )

            views.setTextViewText(R.id.widget_percent, percentText)
            views.setTextColor(R.id.widget_percent, primaryText)

            views.setTextViewText(R.id.widget_updated, updatedText)
            views.setTextColor(R.id.widget_updated, secondaryText)

            views.setInt(R.id.widget_bolt_icon, "setColorFilter", accentColor)
            views.setInt(R.id.widget_refresh_btn, "setColorFilter", secondaryText)

            if (size == WidgetSize.STANDARD || size == WidgetSize.LARGE) {
                views.setTextViewText(R.id.widget_status, headerStatus)
                views.setTextColor(R.id.widget_status, accentColor)
                views.setProgressBar(R.id.widget_battery_bar, 100, snapshot.levelPercent, false)
            }

            if (size == WidgetSize.STANDARD) {
                views.setTextViewText(R.id.widget_meta, "$voltsText  ·  $tempText")
                views.setTextColor(R.id.widget_meta, secondaryText)
            }

            if (size == WidgetSize.LARGE) {
                val tileBg = if (isLight) R.drawable.widget_tile_light else R.drawable.widget_tile_dark
                views.setInt(R.id.widget_tile_1, "setBackgroundResource", tileBg)
                views.setInt(R.id.widget_tile_2, "setBackgroundResource", tileBg)
                views.setInt(R.id.widget_tile_3, "setBackgroundResource", tileBg)

                views.setTextColor(R.id.widget_volts_label, secondaryText)
                views.setTextViewText(R.id.widget_volts_value, voltsText)
                views.setTextColor(R.id.widget_volts_value, primaryText)

                views.setTextColor(R.id.widget_temp_label, secondaryText)
                views.setTextViewText(R.id.widget_temp_value, tempText)
                views.setTextColor(R.id.widget_temp_value, primaryText)

                views.setTextColor(R.id.widget_health_label, secondaryText)
                views.setTextViewText(R.id.widget_health_value, snapshot.healthLabel)
                views.setTextColor(R.id.widget_health_value, primaryText)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPending = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openAppPending)

            val refreshIntent = Intent(context, ChargeWidgetProvider::class.java).apply {
                action = ACTION_REFRESH
            }
            val refreshPending = PendingIntent.getBroadcast(
                context,
                appWidgetId + 10_000,
                refreshIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_refresh_btn, refreshPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
