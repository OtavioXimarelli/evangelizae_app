package dev.ximarelli.evangelizae.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import dev.ximarelli.evangelizae.R

class MisterioDiaWidgetProvider : AppWidgetProvider() {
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
        private val decadeIds = intArrayOf(
            R.id.misterio_decade_1,
            R.id.misterio_decade_2,
            R.id.misterio_decade_3,
            R.id.misterio_decade_4,
            R.id.misterio_decade_5,
        )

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
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110)
            val showDecades = minWidth >= 220 || minHeight >= 170

            val views = RemoteViews(context.packageName, R.layout.widget_misterio_dia)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 3000 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setImageViewResource(R.id.misterio_arch_icon, t.archEmblemRes)
            views.setTextColor(R.id.misterio_season, t.accentColor)
            views.setTextColor(R.id.misterio_title, t.inkColor)
            views.setTextColor(R.id.misterio_subtitle, t.mutedColor)
            views.setTextColor(R.id.misterio_status_pill, t.accentColor)
            views.setInt(R.id.misterio_status_pill, "setBackgroundResource", t.chipBgRes)
            views.setInt(R.id.misterio_vestment_dot, "setColorFilter", state.vestmentColorHex)

            if (state.isEmpty || state.isExpired) {
                views.setTextViewText(R.id.misterio_season, "EVANGELIZAE")
                views.setTextViewText(
                    R.id.misterio_title,
                    if (state.isExpired) "Atualizar no app" else "Mistérios de hoje",
                )
                views.setTextViewText(R.id.misterio_subtitle, "Tocar para rezar")
                views.setTextViewText(R.id.misterio_status_pill, "Rezar →")
                views.setViewVisibility(R.id.misterio_decades_container, View.GONE)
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
                    state.positionLabel ?: state.mysteryFruit ?: if (state.completedToday) "✓ Rezado hoje" else "Tocar para rezar",
                )
                views.setTextViewText(
                    R.id.misterio_status_pill,
                    when {
                        state.progress != null -> "Continuar →"
                        state.completedToday -> "✓ Rezado"
                        else -> "Rezar →"
                    },
                )

                if (showDecades && state.decades.isNotEmpty()) {
                    views.setViewVisibility(R.id.misterio_decades_container, View.VISIBLE)
                    views.setInt(R.id.misterio_decades_container, "setBackgroundResource", t.innerCardRes)
                    for (i in decadeIds.indices) {
                        val name = state.decades.getOrNull(i)
                        if (name != null) {
                            views.setViewVisibility(decadeIds[i], View.VISIBLE)
                            views.setTextViewText(decadeIds[i], "${i + 1}. $name")
                            views.setTextColor(
                                decadeIds[i],
                                if (state.activeDecade == i + 1) t.accentColor else t.inkColor,
                            )
                        } else {
                            views.setViewVisibility(decadeIds[i], View.GONE)
                        }
                    }
                } else {
                    views.setViewVisibility(R.id.misterio_decades_container, View.GONE)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
