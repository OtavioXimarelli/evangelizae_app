package dev.ximarelli.evangelizae.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import dev.ximarelli.evangelizae.R

class RitmoIntencaoWidgetProvider : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        WidgetRefreshManager.onWidgetTick(context)
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
        WidgetRefreshManager.onWidgetTick(context)
    }

    companion object {
        private val dotIds = intArrayOf(
            R.id.ritmo_dot_0,
            R.id.ritmo_dot_1,
            R.id.ritmo_dot_2,
            R.id.ritmo_dot_3,
            R.id.ritmo_dot_4,
            R.id.ritmo_dot_5,
            R.id.ritmo_dot_6,
        )

        private val dayIds = intArrayOf(
            R.id.ritmo_day_0,
            R.id.ritmo_day_1,
            R.id.ritmo_day_2,
            R.id.ritmo_day_3,
            R.id.ritmo_day_4,
            R.id.ritmo_day_5,
            R.id.ritmo_day_6,
        )

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, RitmoIntencaoWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_ritmo_intencao)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://intentions", 5000 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.ritmo_pray_pill,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 5100 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setTextColor(R.id.ritmo_eyebrow, t.accentColor)
            views.setTextColor(R.id.ritmo_summary, t.accentColor)
            views.setInt(R.id.ritmo_summary, "setBackgroundResource", t.chipBgRes)
            views.setInt(R.id.ritmo_intention_box, "setBackgroundResource", t.innerCardRes)
            views.setTextColor(R.id.ritmo_intention, t.inkColor)

            views.setTextViewText(
                R.id.ritmo_summary,
                if (state.completedToday) "✓ Rezado hoje" else "${state.prayedDaysThisWeek} de 7 dias",
            )

            for (i in 0 until 7) {
                val entry = state.week.getOrNull(i)
                val isToday = entry?.isToday == true || i == 6
                val completed = entry?.completed == true

                views.setTextViewText(dayIds[i], entry?.weekday ?: "•")
                views.setTextColor(dayIds[i], if (isToday) t.inkColor else t.mutedColor)
                val dotRes = when {
                    isToday && completed -> t.todayPrayedDotRes
                    isToday -> t.todayDotRes
                    completed -> t.prayedDotRes
                    else -> t.emptyDotRes
                }
                views.setImageViewResource(dotIds[i], dotRes)
            }

            val intentionText = when {
                !state.pinnedIntention.isNullOrBlank() -> "«${state.pinnedIntention}»"
                state.isEmpty -> "Abra o app para guardar suas intenções."
                else -> "Toque para abrir o Caderno de Intenções."
            }
            views.setTextViewText(R.id.ritmo_intention, intentionText)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
