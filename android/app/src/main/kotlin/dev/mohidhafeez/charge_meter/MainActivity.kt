package dev.mohidhafeez.charge_meter

import android.Manifest
import android.annotation.SuppressLint
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "dev.mohidhafeez.charge_meter/battery"
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun onResume() {
        super.onResume()
        ChargeWidgetProvider.updateAllWidgets(this)
        ChargeMonitorService.syncWithState(this)
        WidgetAlarmScheduler.sync(this)
    }

    override fun onStop() {
        WidgetAlarmScheduler.sync(this)
        super.onStop()
    }

    override fun onDestroy() {
        WidgetAlarmScheduler.sync(this)
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSnapshot" -> {
                        val snapshot = BatteryStatsReader.read(this)
                        result.success(snapshot.toMap())
                    }

                    "refreshWidget" -> {
                        val snapshot = ChargeWidgetProvider.updateAllWidgets(this)
                        ChargeMonitorService.syncWithState(this)
                        WidgetAlarmScheduler.sync(this)
                        result.success(snapshot.toMap())
                    }

                    "getHistory" -> {
                        result.success(ChargeHistoryStore.getHistoryMap(this))
                    }

                    "clearHistory" -> {
                        ChargeHistoryStore.clear(this)
                        result.success(true)
                    }

                    "getAppInfo" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            info.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            info.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "versionName" to (info.versionName ?: "1.1.0"),
                                "versionCode" to versionCode,
                                "packageName" to packageName,
                            ),
                        )
                    }

                    "getSettings" -> {
                        result.success(ChargePrefs.load(this).toMap())
                    }

                    "updateSettings" -> {
                        val current = ChargePrefs.load(this)
                        val updated = ChargeSettings(
                            unitMode = call.argument<String>("unitMode") ?: current.unitMode,
                            signMode = call.argument<String>("signMode") ?: current.signMode,
                            liveMonitorEnabled = call.argument<Boolean>("liveMonitorEnabled")
                                ?: current.liveMonitorEnabled,
                            monitorMode = call.argument<String>("monitorMode")
                                ?: current.monitorMode,
                            refreshIntervalSec = call.argument<Int>("refreshIntervalSec")
                                ?: current.refreshIntervalSec,
                            widgetTheme = call.argument<String>("widgetTheme")
                                ?: current.widgetTheme,
                            darkMode = call.argument<Boolean>("darkMode") ?: current.darkMode,
                            tempUnit = call.argument<String>("tempUnit") ?: current.tempUnit,
                            voltageUnit = call.argument<String>("voltageUnit")
                                ?: current.voltageUnit,
                        )
                        if (updated.unitMode != ChargeSettings.UNIT_AUTO) {
                            ChargePrefs.setObservedMicroAmps(
                                this,
                                updated.unitMode == ChargeSettings.UNIT_MICROAMPS,
                            )
                        }
                        ChargePrefs.save(this, updated)
                        val snapshot = ChargeWidgetProvider.updateAllWidgets(this)
                        ChargeMonitorService.syncWithState(this)
                        WidgetAlarmScheduler.sync(this)
                        result.success(
                            mapOf(
                                "settings" to updated.toMap(),
                                "snapshot" to snapshot.toMap(),
                            ),
                        )
                    }

                    "getWidgetStatus" -> {
                        val canPin = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            android.appwidget.AppWidgetManager.getInstance(this)
                                .isRequestPinAppWidgetSupported
                        } else {
                            false
                        }
                        result.success(
                            mapOf(
                                "widgetCount" to ChargeWidgetProvider.getWidgetIds(this).size,
                                "canPin" to canPin,
                                "monitorRunning" to ChargeMonitorService.isServiceRunning,
                                "batteryOptimized" to isBatteryOptimized(),
                                "exactAlarmAllowed" to WidgetAlarmScheduler.canScheduleExactAlarms(this),
                                "lastServiceError" to ChargePrefs.getLastServiceError(this),
                            ),
                        )
                    }

                    "requestPinWidget" -> {
                        result.success(ChargeWidgetProvider.requestPinWidget(this))
                    }

                    "hasNotificationPermission" -> {
                        result.success(hasNotificationPermission())
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || hasNotificationPermission()) {
                            ChargeMonitorService.syncWithState(this)
                            WidgetAlarmScheduler.sync(this)
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIFICATIONS,
                            )
                        }
                    }

                    "requestIgnoreBatteryOptimization" -> {
                        requestIgnoreBatteryOptimization()
                        result.success(true)
                    }

                    "requestExactAlarmPermission" -> {
                        requestExactAlarmPermission()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isBatteryOptimized(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val pm = getSystemService(PowerManager::class.java) ?: return false
        return !pm.isIgnoringBatteryOptimizations(packageName)
    }

    @SuppressLint("BatteryLife")
    private fun requestIgnoreBatteryOptimization() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        } catch (_: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (_: Exception) {
            }
        }
    }

    private fun requestExactAlarmPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        try {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            if (granted) {
                ChargeMonitorService.syncWithState(this)
                WidgetAlarmScheduler.sync(this)
            }
        }
    }

    companion object {
        private const val REQ_NOTIFICATIONS = 2104
    }
}
