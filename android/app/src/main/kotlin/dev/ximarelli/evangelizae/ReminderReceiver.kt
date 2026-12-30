package dev.ximarelli.evangelizae

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import dev.ximarelli.evangelizae.widgets.WidgetRefreshManager

/**
 * Posts the single opt-in daily prayer reminder (MOBILE_PORT_GUIDE.md §7.6).
 * Plain text, fixed notification ID (never stacks), channel badges disabled
 * ("no badges-as-pressure"), and tapping lands the user in the Sanctuary.
 */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !manager.areNotificationsEnabled()) {
            return
        }

        val title = intent.getStringExtra(EXTRA_TITLE) ?: return
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Lembrete diário de oração",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Um único lembrete diário opcional, sem contadores."
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
                .setBadgeIconType(Notification.BADGE_ICON_NONE)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_evangelizae)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(contentIntent)
            .setAutoCancel(true)
            .setNumber(0)
            .build()

        manager.notify(NOTIFICATION_ID, notification)
        WidgetRefreshManager.updateAllWidgets(context)
        WidgetRefreshManager.onWidgetTick(context)
    }

    companion object {
        const val CHANNEL_ID = "evangelizae_daily_reminder"
        const val NOTIFICATION_ID = 1001
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
    }
}
