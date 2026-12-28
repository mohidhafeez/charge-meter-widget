package dev.mohidhafeez.charge_meter

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PowerEventReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_POWER_CONNECTED,
            Intent.ACTION_POWER_DISCONNECTED,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> {
                ChargeWidgetProvider.updateAllWidgets(context)
                ChargeMonitorService.syncWithState(context)
                WidgetAlarmScheduler.sync(context)
            }
        }
    }
}
