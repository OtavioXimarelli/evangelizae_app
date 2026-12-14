package com.evangelizae.app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.view.View
import android.widget.RemoteViews
import com.evangelizae.app.R

class CapelaDiariaWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CapelaDiariaWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_capela_diaria)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://sanctuary", 1000 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_pray_button,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 2000 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setTextColor(R.id.widget_eyebrow, t.accentColor)
            views.setTextColor(R.id.widget_greeting, t.inkColor)
            views.setTextColor(R.id.widget_mystery, t.mutedColor)
            views.setTextColor(R.id.widget_progress, t.accentColor)
            views.setTextColor(R.id.widget_intention, t.mutedColor)
            views.setTextViewText(R.id.widget_pray_button, state.action)

            if (state.isEmpty || state.isExpired) {
                views.setTextViewText(R.id.widget_eyebrow, "CAPELA DIÁRIA")
                views.setTextViewText(
                    R.id.widget_greeting,
                    if (state.isExpired) "Abra o app para atualizar" else "Capela Diária",
                )
                views.setTextViewText(
                    R.id.widget_mystery,
                    if (state.isExpired) "Agenda offline aguardando abertura" else "Seu santuário diário de oração",
                )
                views.setViewVisibility(R.id.widget_progress_bar, View.GONE)
                views.setViewVisibility(R.id.widget_progress, View.GONE)
                views.setViewVisibility(R.id.widget_intention, View.GONE)
            } else {
                views.setTextViewText(
                    R.id.widget_eyebrow,
                    state.seasonLabel ?: "CAPELA DIÁRIA",
                )
                views.setTextViewText(
                    R.id.widget_greeting,
                    state.greeting ?: state.feast ?: "Capela Diária",
                )
                val focusLine = if (state.devotion == "rosario") {
                    state.mystery ?: state.feast ?: "Mistérios de hoje"
                } else {
                    state.devotionLabel ?: state.mystery ?: "Oração do dia"
                }
                views.setTextViewText(R.id.widget_mystery, focusLine)

                if (state.progress != null && state.totalSteps > 0) {
                    views.setViewVisibility(R.id.widget_progress_bar, View.VISIBLE)
                    views.setProgressBar(
                        R.id.widget_progress_bar,
                        state.totalSteps,
                        state.currentStep.coerceIn(0, state.totalSteps),
                        false,
                    )
                    views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
                    views.setTextViewText(R.id.widget_progress, state.progress)
                } else if (state.completedToday) {
                    views.setViewVisibility(R.id.widget_progress_bar, View.GONE)
                    views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
                    views.setTextViewText(R.id.widget_progress, "✓ Rezado hoje")
                } else {
                    views.setViewVisibility(R.id.widget_progress_bar, View.GONE)
                    views.setViewVisibility(R.id.widget_progress, View.GONE)
                }

                if (!state.pinnedIntention.isNullOrBlank()) {
                    views.setViewVisibility(R.id.widget_intention, View.VISIBLE)
                    views.setTextViewText(R.id.widget_intention, "«${state.pinnedIntention}»")
                } else {
                    views.setViewVisibility(R.id.widget_intention, View.GONE)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
