package dev.ximarelli.evangelizae.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import dev.ximarelli.evangelizae.R

class CapelaDiariaWidgetProvider : AppWidgetProvider() {
    override fun onEnabled(context: Context) {
        WidgetRefreshManager.onWidgetTick(context)
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
        WidgetRefreshManager.onWidgetTick(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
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
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110)
            val isTall = minHeight >= 170

            val views = RemoteViews(context.packageName, R.layout.widget_capela_diaria)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://sanctuary", 1000 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_pray_button,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 2000 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_chip_gospel,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://liturgy", 2100 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_chip_intentions,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://intentions", 2200 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_intention,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://intentions", 2300 + appWidgetId),
            )
            views.setOnClickPendingIntent(
                R.id.widget_gospel_box,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://liturgy", 2400 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setImageViewResource(R.id.widget_arch_icon, t.archEmblemRes)
            views.setTextColor(R.id.widget_eyebrow, t.accentColor)
            views.setTextColor(R.id.widget_greeting, t.inkColor)
            views.setTextColor(R.id.widget_mystery, t.mutedColor)
            views.setTextColor(R.id.widget_progress, t.accentColor)
            views.setTextColor(R.id.widget_intention, t.inkColor)
            views.setInt(R.id.widget_intention, "setBackgroundResource", t.innerCardRes)
            views.setInt(R.id.widget_gospel_box, "setBackgroundResource", t.innerCardRes)
            views.setTextColor(R.id.widget_gospel_ref, t.accentColor)
            views.setTextColor(R.id.widget_gospel_text, t.inkColor)
            views.setInt(R.id.widget_chip_gospel, "setBackgroundResource", t.chipBgRes)
            views.setTextColor(R.id.widget_chip_gospel, t.inkColor)
            views.setInt(R.id.widget_chip_intentions, "setBackgroundResource", t.chipBgRes)
            views.setTextColor(R.id.widget_chip_intentions, t.inkColor)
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
                views.setViewVisibility(R.id.widget_progress_bar_light, View.GONE)
                views.setViewVisibility(R.id.widget_progress, View.GONE)
                views.setViewVisibility(R.id.widget_intention, View.GONE)
                views.setViewVisibility(R.id.widget_gospel_box, View.GONE)
            } else {
                views.setTextViewText(
                    R.id.widget_eyebrow,
                    state.seasonLabel ?: "CAPELA DIÁRIA",
                )
                views.setTextViewText(
                    R.id.widget_greeting,
                    state.liveGreeting ?: state.greeting ?: state.feast ?: "Capela Diária",
                )
                val focusLine = if (state.devotion == "rosario") {
                    state.mystery ?: state.feast ?: "Mistérios de hoje"
                } else {
                    state.devotionLabel ?: state.mystery ?: "Oração do dia"
                }
                views.setTextViewText(R.id.widget_mystery, focusLine)

                if (state.progress != null && state.totalSteps > 0) {
                    val activeBarId = if (t.isDarkSurface) R.id.widget_progress_bar else R.id.widget_progress_bar_light
                    val inactiveBarId = if (t.isDarkSurface) R.id.widget_progress_bar_light else R.id.widget_progress_bar
                    views.setViewVisibility(inactiveBarId, View.GONE)
                    views.setViewVisibility(activeBarId, View.VISIBLE)
                    views.setProgressBar(
                        activeBarId,
                        state.totalSteps,
                        state.currentStep.coerceIn(0, state.totalSteps),
                        false,
                    )
                    views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
                    views.setTextViewText(
                        R.id.widget_progress,
                        state.positionLabel ?: state.progress,
                    )
                } else if (state.completedToday) {
                    views.setViewVisibility(R.id.widget_progress_bar, View.GONE)
                    views.setViewVisibility(R.id.widget_progress_bar_light, View.GONE)
                    views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
                    views.setTextViewText(R.id.widget_progress, "✓ Rezado hoje")
                } else {
                    views.setViewVisibility(R.id.widget_progress_bar, View.GONE)
                    views.setViewVisibility(R.id.widget_progress_bar_light, View.GONE)
                    views.setViewVisibility(R.id.widget_progress, View.GONE)
                }

                if (!state.pinnedIntention.isNullOrBlank()) {
                    views.setViewVisibility(R.id.widget_intention, View.VISIBLE)
                    views.setTextViewText(R.id.widget_intention, "«${state.pinnedIntention}»")
                } else {
                    views.setViewVisibility(R.id.widget_intention, View.GONE)
                }

                if (isTall && !state.gospelExcerpt.isNullOrBlank()) {
                    views.setViewVisibility(R.id.widget_gospel_box, View.VISIBLE)
                    views.setTextViewText(
                        R.id.widget_gospel_ref,
                        state.gospelReference ?: "Evangelho do dia",
                    )
                    views.setTextViewText(R.id.widget_gospel_text, "«${state.gospelExcerpt}»")
                } else {
                    views.setViewVisibility(R.id.widget_gospel_box, View.GONE)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
