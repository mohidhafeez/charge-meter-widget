package dev.mohidhafeez.charge_meter

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "dev.mohidhafeez.charge_meter/battery"
    private var pendingPermissionResult: MethodChannel.Result? = null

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
                        result.success(snapshot.toMap())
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
                            refreshIntervalSec = call.argument<Int>("refreshIntervalSec")
                                ?: current.refreshIntervalSec,
                            widgetTheme = call.argument<String>("widgetTheme")
                                ?: current.widgetTheme,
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
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIFICATIONS,
                            )
                        }
                    }

                    else -> result.notImplemented()
                }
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
            }
        }
    }

    companion object {
        private const val REQ_NOTIFICATIONS = 2104
    }
}
