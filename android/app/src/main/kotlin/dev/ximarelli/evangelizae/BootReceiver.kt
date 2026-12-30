package dev.ximarelli.evangelizae

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import dev.ximarelli.evangelizae.widgets.WidgetRefreshManager

/**
 * Restores the single opt-in daily prayer reminder after a device reboot
 * (`ACTION_BOOT_COMPLETED`) or an app update (`ACTION_MY_PACKAGE_REPLACED`),
 * without the user having to open the app (MOBILE_PORT_GUIDE.md §7.6), and
 * refreshes all home-screen widgets on boot, update, date rollover, or
 * timezone changes.
 *
 * Quiet by design: if the user never opted in, [ReminderScheduler]'s saved
 * parameters are absent and reminder rescheduling no-ops.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> {
                ReminderScheduler.rescheduleIfSaved(context)
                WidgetRefreshManager.updateAllWidgets(context)
                WidgetRefreshManager.onWidgetTick(context)
            }
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            -> {
                WidgetRefreshManager.updateAllWidgets(context)
                WidgetRefreshManager.onWidgetTick(context)
            }
        }
    }
}
