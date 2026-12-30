package dev.ximarelli.evangelizae.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import dev.ximarelli.evangelizae.MainActivity

object WidgetRefreshManager {
    fun loadState(context: Context): RenderState {
        val prefs = context.getSharedPreferences(LiturgyWidgetUpdater.PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(LiturgyWidgetUpdater.KEY_SNAPSHOT, null)
        val isDark = CapelaDiariaSnapshot.isSystemDark(context)
        return CapelaDiariaSnapshot.decode(raw, isDark)
    }

    fun onWidgetTick(context: Context) {
        try {
            WidgetRefreshScheduler.ensureScheduled(context)
            if (LiturgyWidgetUpdater.needsRefresh(context)) {
                WidgetRefreshScheduler.enqueueImmediateRefresh(context)
            }
        } catch (_: Exception) {
            // best-effort
        }
    }

    fun deepLinkPendingIntent(context: Context, uriString: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse(uriString)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun canPinWidgets(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported
        } catch (_: Exception) {
            false
        }
    }

    fun pinWidget(context: Context, kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val providerClass = when (kind) {
            "capela_diaria" -> CapelaDiariaWidgetProvider::class.java
            "misterio_dia" -> MisterioDiaWidgetProvider::class.java
            "evangelho_dia" -> EvangelhoDiaWidgetProvider::class.java
            "ritmo_intencao" -> RitmoIntencaoWidgetProvider::class.java
            "terco_rapido" -> TercoRapidoWidgetProvider::class.java
            else -> return false
        }
        return try {
            val manager = AppWidgetManager.getInstance(context)
            if (!manager.isRequestPinAppWidgetSupported) return false
            manager.requestPinAppWidget(ComponentName(context, providerClass), null, null)
        } catch (_: Exception) {
            false
        }
    }

    fun updateAllWidgets(context: Context) {
        try { CapelaDiariaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { MisterioDiaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { EvangelhoDiaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { RitmoIntencaoWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { TercoRapidoWidgetProvider.updateAll(context) } catch (_: Exception) {}
    }
}
