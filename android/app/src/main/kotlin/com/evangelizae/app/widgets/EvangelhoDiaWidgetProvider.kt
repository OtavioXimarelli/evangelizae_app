package com.evangelizae.app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import com.evangelizae.app.R

class EvangelhoDiaWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, EvangelhoDiaWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_evangelho_dia)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://liturgy", 4000 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setTextColor(R.id.evangelho_eyebrow, t.accentColor)
            views.setTextColor(R.id.evangelho_feast, t.inkColor)
            views.setTextColor(R.id.evangelho_reference, t.accentColor)
            views.setTextColor(R.id.evangelho_excerpt, t.inkColor)
            views.setInt(R.id.evangelho_vestment_bar, "setColorFilter", state.vestmentColorHex)

            if (state.isEmpty || state.isExpired) {
                views.setTextViewText(R.id.evangelho_feast, "Liturgia Diária")
                views.setTextViewText(R.id.evangelho_reference, "")
                views.setTextViewText(
                    R.id.evangelho_excerpt,
                    if (state.isExpired) {
                        "Abra o aplicativo para renovar os textos litúrgicos."
                    } else {
                        "Abra o Evangelizae para carregar o Evangelho de hoje."
                    },
                )
            } else {
                views.setTextViewText(
                    R.id.evangelho_feast,
                    state.feast ?: state.seasonLabel ?: "Liturgia Diária",
                )
                views.setTextViewText(
                    R.id.evangelho_reference,
                    state.gospelReference ?: "Evangelho do dia",
                )
                val excerpt = state.gospelExcerpt
                views.setTextViewText(
                    R.id.evangelho_excerpt,
                    if (!excerpt.isNullOrBlank()) "«$excerpt»" else "Toque para abrir as leituras de hoje.",
                )
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
