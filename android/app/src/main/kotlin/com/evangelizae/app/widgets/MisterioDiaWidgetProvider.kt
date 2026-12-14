package com.evangelizae.app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import com.evangelizae.app.R

class MisterioDiaWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, MisterioDiaWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_misterio_dia)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 3000 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setTextColor(R.id.misterio_season, t.accentColor)
            views.setTextColor(R.id.misterio_title, t.inkColor)
            views.setTextColor(R.id.misterio_subtitle, t.mutedColor)
            views.setInt(R.id.misterio_vestment_dot, "setColorFilter", state.vestmentColorHex)

            if (state.isEmpty || state.isExpired) {
                views.setTextViewText(R.id.misterio_season, "EVANGELIZAE")
                views.setTextViewText(
                    R.id.misterio_title,
                    if (state.isExpired) "Atualizar no app" else "Mistérios de hoje",
                )
                views.setTextViewText(R.id.misterio_subtitle, "Tocar para rezar")
            } else {
                views.setTextViewText(R.id.misterio_season, state.seasonLabel ?: "TEMPO LITÚRGICO")
                val mainTitle = if (state.devotion == "rosario") {
                    state.mystery ?: "Mistérios de hoje"
                } else {
                    state.devotionLabel ?: state.mystery ?: "Devoção de hoje"
                }
                views.setTextViewText(R.id.misterio_title, mainTitle)
                views.setTextViewText(
                    R.id.misterio_subtitle,
                    state.progress ?: state.mysteryFruit ?: if (state.completedToday) "✓ Rezado hoje" else "Tocar para rezar",
                )
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
