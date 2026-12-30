package dev.ximarelli.evangelizae.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import dev.ximarelli.evangelizae.R

/**
 * 5th Home Screen widget: Quick Rosary / Decade Beads ("Terço Rápido").
 * Shows the active Mystery, bead landmark, a visual 1-Pater + 10-Ave decade
 * chain, Spiritual Fruit, and a direct pill to pray or resume.
 */
class TercoRapidoWidgetProvider : AppWidgetProvider() {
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
        private val beadIds = intArrayOf(
            R.id.terco_bead_0,
            R.id.terco_bead_1,
            R.id.terco_bead_2,
            R.id.terco_bead_3,
            R.id.terco_bead_4,
            R.id.terco_bead_5,
            R.id.terco_bead_6,
            R.id.terco_bead_7,
            R.id.terco_bead_8,
            R.id.terco_bead_9,
        )

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TercoRapidoWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_terco_rapido)
            views.setOnClickPendingIntent(
                android.R.id.background,
                WidgetRefreshManager.deepLinkPendingIntent(context, "evangelizae://pray", 6000 + appWidgetId),
            )

            val state = WidgetRefreshManager.loadState(context)
            val t = state.theme

            views.setInt(android.R.id.background, "setBackgroundResource", t.backgroundRes)
            views.setImageViewResource(R.id.terco_arch_icon, t.archEmblemRes)
            views.setImageViewResource(R.id.terco_pater_bead, t.paterBeadRes)
            views.setTextColor(R.id.terco_eyebrow, t.accentColor)
            views.setTextColor(R.id.terco_title, t.inkColor)
            views.setTextColor(R.id.terco_position, t.accentColor)
            views.setTextColor(R.id.terco_fruit, t.mutedColor)
            views.setTextViewText(R.id.terco_action_pill, state.action)

            if (state.isEmpty || state.isExpired) {
                views.setTextViewText(R.id.terco_eyebrow, "TERÇO RÁPIDO")
                views.setTextViewText(
                    R.id.terco_title,
                    if (state.isExpired) "Abra o app para atualizar" else "Santo Rosário",
                )
                views.setTextViewText(R.id.terco_position, "Toque para começar a oração")
                views.setTextViewText(R.id.terco_fruit, "")
                for (id in beadIds) {
                    views.setImageViewResource(id, t.emptyDotRes)
                }
            } else {
                val activeDec = state.activeDecade
                val eyebrow = when {
                    activeDec != null && state.devotion == "rosario" ->
                        "${activeDec}º MISTÉRIO"
                    !state.seasonLabel.isNullOrBlank() ->
                        state.seasonLabel
                    else -> "TERÇO RÁPIDO"
                }
                views.setTextViewText(R.id.terco_eyebrow, eyebrow)
                views.setTextViewText(
                    R.id.terco_title,
                    state.activeMysteryName ?: state.mystery ?: "Mistérios de hoje",
                )
                views.setTextViewText(
                    R.id.terco_position,
                    state.positionLabel ?: if (state.completedToday) "✓ Rezado hoje" else "Toque para rezar",
                )
                val fruit = state.activeMysteryFruit ?: state.mysteryFruit
                val footer = when {
                    !fruit.isNullOrBlank() -> "Fruto: $fruit"
                    !state.pinnedIntention.isNullOrBlank() -> "«${state.pinnedIntention}»"
                    else -> ""
                }
                views.setTextViewText(R.id.terco_fruit, footer)

                val beadInDecade = state.activeBeadInDecade // 1..10 or null
                val totalBeads = state.totalBeadsInDecade ?: 10
                for (i in beadIds.indices) {
                    val slot = i + 1
                    val res = when {
                        beadInDecade != null && slot < beadInDecade -> t.prayedDotRes
                        beadInDecade != null && slot == beadInDecade -> t.activeBeadRes
                        beadInDecade == null && state.completedToday && slot <= totalBeads -> t.prayedDotRes
                        else -> t.emptyDotRes
                    }
                    views.setImageViewResource(beadIds[i], res)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
