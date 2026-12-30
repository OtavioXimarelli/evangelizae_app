package dev.ximarelli.evangelizae.widgets

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import java.util.Calendar
import java.util.TimeZone
import java.util.concurrent.TimeUnit

/**
 * Schedules reliable daily background liturgy refreshes for home-screen widgets
 * using WorkManager (connected network constraint) plus an inexact midnight
 * rollover alarm. Quiet by design: does nothing until a snapshot exists.
 */
object WidgetRefreshScheduler {
    private const val PERIODIC_WORK_NAME = "evangelizae_daily_liturgy_sync"
    private const val IMMEDIATE_WORK_NAME = "evangelizae_daily_liturgy_sync_now"
    private const val MIDNIGHT_REQUEST_CODE = 2002

    fun ensureScheduled(context: Context) {
        val prefs = context.getSharedPreferences(LiturgyWidgetUpdater.PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getString(LiturgyWidgetUpdater.KEY_SNAPSHOT, null).isNullOrBlank()) return

        try {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val periodic = PeriodicWorkRequest.Builder(
                LiturgyWidgetSyncWorker::class.java,
                6,
                TimeUnit.HOURS,
                1,
                TimeUnit.HOURS,
            )
                .setConstraints(constraints)
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.MINUTES)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                PERIODIC_WORK_NAME,
                ExistingPeriodicWorkPolicy.KEEP,
                periodic,
            )
        } catch (_: Exception) {
            // WorkManager may be unavailable in restricted contexts.
        }

        scheduleMidnightRollover(context)
    }

    fun enqueueImmediateRefresh(context: Context) {
        val prefs = context.getSharedPreferences(LiturgyWidgetUpdater.PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getString(LiturgyWidgetUpdater.KEY_SNAPSHOT, null).isNullOrBlank()) return

        try {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val oneTime = OneTimeWorkRequest.Builder(LiturgyWidgetSyncWorker::class.java)
                .setConstraints(constraints)
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.MINUTES)
                .build()
            WorkManager.getInstance(context).enqueueUniqueWork(
                IMMEDIATE_WORK_NAME,
                ExistingWorkPolicy.KEEP,
                oneTime,
            )
        } catch (_: Exception) {
            // Ignore scheduling errors.
        }
    }

    private fun scheduleMidnightRollover(context: Context) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, WidgetMidnightRefreshReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                MIDNIGHT_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val tz = TimeZone.getTimeZone(
                LiturgicalCalendarHelper.resolveValidIanaTimeZone(TimeZone.getDefault().id),
            )
            val now = Calendar.getInstance(tz)
            val next = Calendar.getInstance(tz).apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 5)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (!after(now)) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }
            alarmManager.setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                next.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pendingIntent,
            )
        } catch (_: Exception) {
            // Ignore alarm errors.
        }
    }

    fun cancelAll(context: Context) {
        try {
            WorkManager.getInstance(context).cancelUniqueWork(PERIODIC_WORK_NAME)
            WorkManager.getInstance(context).cancelUniqueWork(IMMEDIATE_WORK_NAME)
        } catch (_: Exception) {
            // Ignore cancellation errors.
        }
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, WidgetMidnightRefreshReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                MIDNIGHT_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        } catch (_: Exception) {
            // Ignore cancellation errors.
        }
    }
}
