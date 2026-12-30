package dev.ximarelli.evangelizae.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Triggered daily shortly after midnight by an inexact AlarmManager schedule
 * to roll widget content to the new day and kick off a connected WorkManager
 * refresh if needed.
 */
class WidgetMidnightRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        WidgetRefreshManager.updateAllWidgets(context)
        WidgetRefreshScheduler.enqueueImmediateRefresh(context)
    }
}
