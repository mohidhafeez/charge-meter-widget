package dev.mohidhafeez.charge_meter

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

class ChargeMonitorService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var isRunning = false

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!isRunning) return
            val settings = ChargePrefs.load(this@ChargeMonitorService)
            if (!settings.liveMonitorEnabled || !BatteryStatsReader.isDevicePlugged(this@ChargeMonitorService)) {
                ChargeWidgetProvider.updateAllWidgets(this@ChargeMonitorService)
                stopSelf()
                return
            }

            val snapshot = ChargeWidgetProvider.updateAllWidgets(this@ChargeMonitorService)
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.notify(NOTIFICATION_ID, buildNotification(snapshot))

            handler.postDelayed(this, settings.refreshIntervalSec * 1000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            val current = ChargePrefs.load(this)
            ChargePrefs.save(this, current.copy(liveMonitorEnabled = false))
            stopSelf()
            return START_NOT_STICKY
        }

        ensureNotificationChannel()
        val snapshot = BatteryStatsReader.read(this)
        val notification = buildNotification(snapshot)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        ChargeWidgetProvider.updateAllWidgets(this, snapshot)
        if (!isRunning) {
            isRunning = true
            handler.post(tickRunnable)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(tickRunnable)
        super.onDestroy()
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
            description = "Updates the home screen charging current widget while plugged in."
            setShowBadge(false)
            enableLights(false)
            enableVibration(false)
        }
        manager.createNotificationChannel(channel)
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

        fun syncWithState(context: Context) {
            val settings = ChargePrefs.load(context)
            val shouldRun = settings.liveMonitorEnabled &&
                BatteryStatsReader.isDevicePlugged(context) &&
                ChargeWidgetProvider.hasWidgets(context)
            if (shouldRun) {
                start(context)
            } else {
                stop(context)
            }
        }

        fun start(context: Context) {
            try {
                val intent = Intent(context, ChargeMonitorService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Background start restrictions may apply on some OEM ROMs; tap-to-refresh still works.
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, ChargeMonitorService::class.java))
            } catch (_: Exception) {
                // Ignore if service was not running.
            }
        }
    }
}
