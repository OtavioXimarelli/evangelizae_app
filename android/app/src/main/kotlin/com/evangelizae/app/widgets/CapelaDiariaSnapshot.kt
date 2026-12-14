package com.evangelizae.app.widgets

import android.content.Context
import android.content.res.Configuration
import com.evangelizae.app.R
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

data class WidgetWeekDay(
    val weekday: String,
    val completed: Boolean,
)

data class WidgetThemeColors(
    val backgroundRes: Int,
    val inkColor: Int,
    val mutedColor: Int,
    val accentColor: Int,
    val prayedDotRes: Int,
    val isDarkSurface: Boolean,
)

data class RenderState(
    val greeting: String?,
    val feast: String?,
    val seasonLabel: String?,
    val mystery: String?,
    val mysteryFruit: String?,
    val devotion: String,
    val devotionLabel: String?,
    val vestmentColorHex: Int,
    val gospelReference: String?,
    val gospelExcerpt: String?,
    val pinnedIntention: String?,
    val progress: String?, // "Passo X de Y" or null
    val currentStep: Int,
    val totalSteps: Int,
    val completedToday: Boolean,
    val action: String, // Rezar / Continuar
    val palette: String,
    val week: List<WidgetWeekDay>,
    val isExpired: Boolean,
    val isEmpty: Boolean,
    val theme: WidgetThemeColors,
)

object CapelaDiariaSnapshot {
    fun todayKey(): String {
        val tz = TimeZone.getTimeZone("America/Sao_Paulo")
        val cal = Calendar.getInstance(tz)
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.US, "%04d-%02d-%02d", y, m, d)
    }

    fun isSystemDark(context: Context): Boolean {
        val mask = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        return mask == Configuration.UI_MODE_NIGHT_YES
    }

    fun resolveTheme(palette: String, isDark: Boolean): WidgetThemeColors {
        return when (palette) {
            "warmPaper" -> WidgetThemeColors(
                backgroundRes = R.drawable.widget_bg_paper,
                inkColor = 0xFF211C18.toInt(),
                mutedColor = 0xFF655D55.toInt(),
                accentColor = 0xFF765521.toInt(),
                prayedDotRes = R.drawable.widget_dot_prayed,
                isDarkSurface = false,
            )
            "systemAuto" -> if (isDark) {
                WidgetThemeColors(
                    backgroundRes = R.drawable.widget_bg_dark,
                    inkColor = 0xFFF6EFE2.toInt(),
                    mutedColor = 0xFFB9AFA2.toInt(),
                    accentColor = 0xFFD0A85F.toInt(),
                    prayedDotRes = R.drawable.widget_dot_prayed_light,
                    isDarkSurface = true,
                )
            } else {
                WidgetThemeColors(
                    backgroundRes = R.drawable.widget_bg_paper,
                    inkColor = 0xFF211C18.toInt(),
                    mutedColor = 0xFF655D55.toInt(),
                    accentColor = 0xFF765521.toInt(),
                    prayedDotRes = R.drawable.widget_dot_prayed,
                    isDarkSurface = false,
                )
            }
            else -> WidgetThemeColors(
                backgroundRes = if (isDark) R.drawable.widget_bg_chapel_dark else R.drawable.widget_bg_chapel,
                inkColor = 0xFFF6EFE2.toInt(),
                mutedColor = 0xFFC8C0B2.toInt(),
                accentColor = 0xFFE7D4A7.toInt(),
                prayedDotRes = R.drawable.widget_dot_prayed_light,
                isDarkSurface = true,
            )
        }
    }

    private fun vestmentColor(raw: String?, isDarkSurface: Boolean): Int {
        return when (raw) {
            "green" -> if (isDarkSurface) 0xFF89A592.toInt() else 0xFF3F5A49.toInt()
            "white" -> if (isDarkSurface) 0xFFE7D4A7.toInt() else 0xFF765521.toInt()
            "red" -> if (isDarkSurface) 0xFFC96F7D.toInt() else 0xFF812638.toInt()
            "purple" -> if (isDarkSurface) 0xFFA99BC4.toInt() else 0xFF5C4A72.toInt()
            "rose" -> 0xFFB56B7A.toInt()
            else -> if (isDarkSurface) 0xFFE7D4A7.toInt() else 0xFF765521.toInt()
        }
    }

    private fun defaultState(palette: String, isDark: Boolean, isExpired: Boolean, isEmpty: Boolean): RenderState {
        val theme = resolveTheme(palette, isDark)
        return RenderState(
            greeting = null,
            feast = null,
            seasonLabel = null,
            mystery = null,
            mysteryFruit = null,
            devotion = "rosario",
            devotionLabel = null,
            vestmentColorHex = vestmentColor(null, theme.isDarkSurface),
            gospelReference = null,
            gospelExcerpt = null,
            pinnedIntention = null,
            progress = null,
            currentStep = 0,
            totalSteps = 0,
            completedToday = false,
            action = "Rezar",
            palette = palette,
            week = defaultWeek(),
            isExpired = isExpired,
            isEmpty = isEmpty,
            theme = theme,
        )
    }

    private fun defaultWeek(): List<WidgetWeekDay> {
        val letters = listOf("S", "T", "Q", "Q", "S", "S", "D")
        return letters.map { WidgetWeekDay(it, false) }
    }

    fun decode(raw: String?, today: String, isDark: Boolean): RenderState {
        if (raw.isNullOrBlank()) return defaultState("chapelGreen", isDark, isExpired = false, isEmpty = true)
        return try {
            val json = JSONObject(raw)
            val schema = json.optInt("schemaVersion", 0)
            if (schema != 1) return defaultState("chapelGreen", isDark, isExpired = false, isEmpty = true)
            val palette = json.optString("palette", "chapelGreen").ifBlank { "chapelGreen" }
            val theme = resolveTheme(palette, isDark)
            val greeting = json.optString("greeting", "").ifBlank { null }
            val pinned = json.optString("pinnedIntention", "").ifBlank { null }
            val preferredDevotion = json.optString("preferredDevotion", "rosario").ifBlank { "rosario" }
            val completedToday = json.optBoolean("completedToday", false)

            val weekList = mutableListOf<WidgetWeekDay>()
            val weekArr = json.optJSONArray("week")
            if (weekArr != null) {
                for (i in 0 until weekArr.length()) {
                    val w = weekArr.optJSONObject(i) ?: continue
                    weekList.add(
                        WidgetWeekDay(
                            weekday = w.optString("weekday", "•").ifBlank { "•" },
                            completed = w.optBoolean("completed", false),
                        ),
                    )
                }
            }
            val normalizedWeek = if (weekList.size == 7) weekList else defaultWeek()

            // Find today's entry in the 7-day rolling schedule
            val days = json.optJSONArray("days")
            var todayDay: JSONObject? = null
            if (days != null) {
                for (i in 0 until days.length()) {
                    val d = days.optJSONObject(i) ?: continue
                    if (d.optString("date") == today) {
                        todayDay = d
                        break
                    }
                }
            }
            if (todayDay == null) {
                return defaultState(palette, isDark, isExpired = true, isEmpty = false).copy(
                    greeting = greeting,
                    pinnedIntention = pinned,
                    week = normalizedWeek,
                    completedToday = completedToday,
                )
            }

            val mystery = todayDay.optString("mysteryLabel", "")
                .ifBlank { todayDay.optString("mysteryType", "").ifBlank { null } }
            val mysteryFruit = todayDay.optString("mysteryFruit", "").ifBlank { null }
            val seasonLabel = todayDay.optString("seasonLabel", "")
                .ifBlank { todayDay.optString("season", "").ifBlank { null } }
            val feast = todayDay.optString("title", "").ifBlank { null }
            val devotionLabel = todayDay.optString("devotionLabel", "").ifBlank { null }
            val vestment = vestmentColor(
                todayDay.optString("vestmentColor", "").ifBlank { null },
                theme.isDarkSurface,
            )

            val gospelObj = todayDay.optJSONObject("gospel")
            val gospelRef = gospelObj?.optString("reference", "")?.ifBlank { null }
            val gospelExcerpt = gospelObj?.optString("excerpt", "")?.ifBlank { null }

            val active = json.optJSONObject("activePrayer")
            var progress: String? = null
            var cur = 0
            var tot = 0
            val action = if (active != null) {
                cur = active.optInt("currentStep", 0)
                tot = active.optInt("totalSteps", 0)
                if (cur > 0 && tot > 0) progress = "Passo $cur de $tot"
                "Continuar"
            } else {
                "Rezar"
            }

            RenderState(
                greeting = greeting,
                feast = feast,
                seasonLabel = seasonLabel,
                mystery = mystery,
                mysteryFruit = mysteryFruit,
                devotion = preferredDevotion,
                devotionLabel = devotionLabel,
                vestmentColorHex = vestment,
                gospelReference = gospelRef,
                gospelExcerpt = gospelExcerpt,
                pinnedIntention = pinned,
                progress = progress,
                currentStep = cur,
                totalSteps = tot,
                completedToday = completedToday,
                action = action,
                palette = palette,
                week = normalizedWeek,
                isExpired = false,
                isEmpty = false,
                theme = theme,
            )
        } catch (_: Exception) {
            defaultState("chapelGreen", isDark, isExpired = false, isEmpty = true)
        }
    }
}
