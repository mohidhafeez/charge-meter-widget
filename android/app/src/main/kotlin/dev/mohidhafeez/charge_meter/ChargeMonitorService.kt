package dev.mohidhafeez.charge_meter

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

class ChargeMonitorService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var receiverRegistered = false
    private var isScreenInteractive = true

    private val systemReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    handler.removeCallbacks(tickRunnable)
                    WidgetAlarmScheduler.scheduleNextTick(this@ChargeMonitorService)
                }

                Intent.ACTION_SCREEN_ON,
                Intent.ACTION_USER_PRESENT,
                -> {
                    isScreenInteractive = true
                    refreshNowAndSchedule(immediate = true)
                }

                Intent.ACTION_BATTERY_CHANGED,
                Intent.ACTION_POWER_CONNECTED,
                Intent.ACTION_POWER_DISCONNECTED,
                -> {
                    val settings = ChargePrefs.load(this@ChargeMonitorService)
                    val plugged = BatteryStatsReader.isDevicePlugged(this@ChargeMonitorService)
                    if (!shouldRunFor(this@ChargeMonitorService, settings, plugged)) {
                        ChargeWidgetProvider.updateAllWidgets(this@ChargeMonitorService)
                        WidgetAlarmScheduler.cancel(this@ChargeMonitorService)
                        stopSelf()
                        return
                    }
                    refreshNowAndSchedule(immediate = false)
                }
            }
        }
    }

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!isServiceRunning) return
            val settings = ChargePrefs.load(this@ChargeMonitorService)
            val plugged = BatteryStatsReader.isDevicePlugged(this@ChargeMonitorService)
            if (!shouldRunFor(this@ChargeMonitorService, settings, plugged)) {
                ChargeWidgetProvider.updateAllWidgets(this@ChargeMonitorService)
                WidgetAlarmScheduler.cancel(this@ChargeMonitorService)
                stopSelf()
                return
            }

            if (isScreenInteractive) {
                val snapshot = ChargeWidgetProvider.updateAllWidgets(this@ChargeMonitorService)
                updateNotification(snapshot)
                // Push watchdog alarm forward; if OEM kills this service, alarm takes over.
                WidgetAlarmScheduler.scheduleWatchdog(this@ChargeMonitorService)
            }

            handler.removeCallbacks(this)
            if (isScreenInteractive) {
                handler.postDelayed(this, settings.refreshIntervalSec.coerceIn(1, 30) * 1000L)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        isScreenInteractive = pm.isInteractive
        registerSystemReceiver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            val current = ChargePrefs.load(this)
            ChargePrefs.save(this, current.copy(liveMonitorEnabled = false))
            WidgetAlarmScheduler.cancel(this)
            stopSelf()
            return START_NOT_STICKY
        }

        val settings = ChargePrefs.load(this)
        val plugged = BatteryStatsReader.isDevicePlugged(this)
        if (!shouldRunFor(this, settings, plugged)) {
            ChargeWidgetProvider.updateAllWidgets(this)
            WidgetAlarmScheduler.cancel(this)
            stopSelf()
            return START_NOT_STICKY
        }

        ensureNotificationChannel()
        val snapshot = BatteryStatsReader.read(this)
        val notification = buildNotification(snapshot)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            isServiceRunning = true
            ChargePrefs.setLastServiceError(this, null)
        } catch (e: Exception) {
            isServiceRunning = false
            ChargePrefs.setLastServiceError(
                this,
                e.message ?: e.javaClass.simpleName,
            )
            // Keep updating the widget via AlarmManager even if foreground start is blocked.
            WidgetAlarmScheduler.scheduleNextTick(this)
            stopSelf()
            return START_NOT_STICKY
        }

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        isScreenInteractive = pm.isInteractive

        ChargeWidgetProvider.updateAllWidgets(this, snapshot)
        refreshNowAndSchedule(immediate = false)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        // App was swiped from Recents: immediately refresh widget and arm a fast
        // AlarmManager tick so updates never freeze even if the OEM kills this service.
        val appContext = applicationContext
        if (WidgetAlarmScheduler.shouldKeepUpdating(appContext)) {
            ChargeWidgetProvider.updateAllWidgets(appContext)
            WidgetAlarmScheduler.scheduleNextTick(appContext, overrideDelayMs = 1_500L)
        }
    }

    override fun onDestroy() {
        isServiceRunning = false
        handler.removeCallbacks(tickRunnable)
        unregisterSystemReceiver()
        // If user did not disable updates and widgets still exist, let AlarmManager take over.
        if (WidgetAlarmScheduler.shouldKeepUpdating(applicationContext)) {
            WidgetAlarmScheduler.scheduleNextTick(applicationContext, overrideDelayMs = 1_500L)
        } else {
            WidgetAlarmScheduler.cancel(applicationContext)
        }
        super.onDestroy()
    }

    private fun refreshNowAndSchedule(immediate: Boolean) {
        val settings = ChargePrefs.load(this)
        val snapshot = ChargeWidgetProvider.updateAllWidgets(this)
        updateNotification(snapshot)
        handler.removeCallbacks(tickRunnable)
        if (isScreenInteractive) {
            WidgetAlarmScheduler.scheduleWatchdog(this)
            val delayMs = if (immediate) 250L else settings.refreshIntervalSec.coerceIn(1, 30) * 1000L
            handler.postDelayed(tickRunnable, delayMs)
        } else {
            WidgetAlarmScheduler.scheduleNextTick(this)
        }
    }

    private fun registerSystemReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_BATTERY_CHANGED)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_POWER_CONNECTED)
            addAction(Intent.ACTION_POWER_DISCONNECTED)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(systemReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(systemReceiver, filter)
            }
            receiverRegistered = true
        } catch (_: Exception) {
            // Fallback polling still runs via Handler and AlarmManager watchdog.
        }
    }

    private fun unregisterSystemReceiver() {
        if (!receiverRegistered) return
        try {
            unregisterReceiver(systemReceiver)
        } catch (_: Exception) {
        }
        receiverRegistered = false
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val existing = manager.getNotificationChannel(CHANNEL_ID)
        if (existing != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Live Charging Monitor",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Keeps the home screen mA / W widget updated in real time."
            setShowBadge(false)
            enableLights(false)
            enableVibration(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun updateNotification(snapshot: BatterySnapshot) {
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(NOTIFICATION_ID, buildNotification(snapshot))
        } catch (_: Exception) {
        }
    }

    private fun buildNotification(snapshot: BatterySnapshot): Notification {
        val ma = snapshot.currentMa.roundToInt()
        val maText = if (ma > 0) "+$ma mA" else "$ma mA"
        val wattsText = String.format(Locale.US, "%.1f W", abs(snapshot.powerWatts))
        val title = "$maText  ·  $wattsText  ·  ${snapshot.levelPercent}%"
        val body = "${snapshot.speedLabel} (${snapshot.pluggedType}) · " +
            String.format(Locale.US, "%.2f V · %.1f°C", snapshot.voltageVolts, snapshot.temperatureC)

        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val stopIntent = Intent(this, ChargeMonitorService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(R.drawable.ic_battery_notif)
            .setContentIntent(openPending)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(
                Notification.Action.Builder(
                    null,
                    "Stop",
                    stopPending,
                ).build(),
            )
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "charge_meter_live"
        private const val NOTIFICATION_ID = 4107
        const val ACTION_STOP = "dev.mohidhafeez.charge_meter.ACTION_STOP_MONITOR"
        const val ACTION_RESYNC = "dev.mohidhafeez.charge_meter.ACTION_RESYNC_MONITOR"

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        private fun shouldRunFor(
            context: Context,
            settings: ChargeSettings,
            isPlugged: Boolean,
        ): Boolean {
            if (!settings.liveMonitorEnabled) return false
            if (!ChargeWidgetProvider.hasWidgets(context)) return false
            if (settings.monitorMode == ChargeSettings.MODE_CHARGING_ONLY && !isPlugged) {
                return false
            }
            return true
        }

        fun syncWithState(context: Context) {
            val appContext = context.applicationContext
            val settings = ChargePrefs.load(appContext)
            val isPlugged = BatteryStatsReader.isDevicePlugged(appContext)
            if (shouldRunFor(appContext, settings, isPlugged)) {
                start(appContext)
                WidgetAlarmScheduler.sync(appContext)
            } else {
                stop(appContext)
                WidgetAlarmScheduler.cancel(appContext)
            }
        }

        fun start(context: Context) {
            try {
                val intent = Intent(context, ChargeMonitorService::class.java).apply {
                    action = ACTION_RESYNC
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (e: Exception) {
                isServiceRunning = false
                ChargePrefs.setLastServiceError(
                    context,
                    e.message ?: e.javaClass.simpleName,
                )
                WidgetAlarmScheduler.scheduleNextTick(context)
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, ChargeMonitorService::class.java))
            } catch (_: Exception) {
            }
            isServiceRunning = false
        }
    }
}
