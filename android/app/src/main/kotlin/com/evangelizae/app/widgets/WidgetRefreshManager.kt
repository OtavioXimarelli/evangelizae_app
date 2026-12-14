package com.evangelizae.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.evangelizae.app.MainActivity

object WidgetRefreshManager {
    fun loadState(context: Context): RenderState {
        val prefs = context.getSharedPreferences("evangelizae_widget", Context.MODE_PRIVATE)
        val raw = prefs.getString("snapshot", null)
        val today = CapelaDiariaSnapshot.todayKey()
        val isDark = CapelaDiariaSnapshot.isSystemDark(context)
        return CapelaDiariaSnapshot.decode(raw, today, isDark)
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

    fun updateAllWidgets(context: Context) {
        try { CapelaDiariaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { MisterioDiaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { EvangelhoDiaWidgetProvider.updateAll(context) } catch (_: Exception) {}
        try { RitmoIntencaoWidgetProvider.updateAll(context) } catch (_: Exception) {}
    }
}
