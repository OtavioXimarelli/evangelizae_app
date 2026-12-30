package dev.ximarelli.evangelizae.widgets

import android.content.Context
import android.content.res.Configuration
import dev.ximarelli.evangelizae.R
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

data class WidgetWeekDay(
    val weekday: String,
    val completed: Boolean,
    val isToday: Boolean = false,
)

data class WidgetThemeColors(
    val backgroundRes: Int,
    val innerCardRes: Int,
    val chipBgRes: Int,
    val archEmblemRes: Int,
    val progressBarRes: Int,
    val inkColor: Int,
    val mutedColor: Int,
    val accentColor: Int,
    val prayedDotRes: Int,
    val emptyDotRes: Int,
    val todayDotRes: Int,
    val todayPrayedDotRes: Int,
    val activeBeadRes: Int,
    val paterBeadRes: Int,
    val isDarkSurface: Boolean,
)

data class RenderState(
    val firstName: String?,
    val greeting: String?,
    val liveGreeting: String?,
    val feast: String?,
    val seasonLabel: String?,
    val mystery: String?,
    val mysteryFruit: String?,
    val decades: List<String>,
    val psalmRefrain: String?,
    val devotion: String,
    val devotionLabel: String?,
    val vestmentColorHex: Int,
    val gospelReference: String?,
    val gospelExcerpt: String?,
    val pinnedIntention: String?,
    val progress: String?, // "Passo X de Y" or null
    val positionLabel: String?, // "1º mistério · Ave Maria 4 de 10" or null
    val activeDecade: Int?,
    val activeBeadInDecade: Int?,
    val totalBeadsInDecade: Int?,
    val activeMysteryName: String?,
    val activeMysteryFruit: String?,
    val currentStep: Int,
    val totalSteps: Int,
    val completedToday: Boolean,
    val prayedDaysThisWeek: Int,
    val action: String, // Rezar / Continuar
    val palette: String,
    val week: List<WidgetWeekDay>,
    val isExpired: Boolean,
    val isEmpty: Boolean,
    val theme: WidgetThemeColors,
)

internal fun JSONObject.optNonBlankString(key: String): String? {
    if (!has(key) || isNull(key)) return null
    val value = optString(key, "").trim()
    return value.ifEmpty { null }
}

object CapelaDiariaSnapshot {
    fun todayKey(timeZoneId: String? = null): String {
        return LiturgicalCalendarHelper.todayKey(timeZoneId)
    }

    /** Computes a fresh time-of-day greeting on every widget render tick. */
    fun computeLiveGreeting(
        firstName: String?,
        fallback: String?,
        timeZoneId: String? = null,
    ): String? {
        val tz = TimeZone.getTimeZone(LiturgicalCalendarHelper.resolveValidIanaTimeZone(timeZoneId))
        val hour = Calendar.getInstance(tz).get(Calendar.HOUR_OF_DAY)
        val base = when (hour) {
            in 0..4 -> "Boa madrugada"
            in 5..11 -> "Bom dia"
            in 12..17 -> "Boa tarde"
            else -> "Boa noite"
        }
        val cleanName = firstName?.trim().orEmpty()
        if (cleanName.isNotEmpty()) return "$base, $cleanName."
        return fallback ?: "$base."
    }

    fun isSystemDark(context: Context): Boolean {
        val mask = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        return mask == Configuration.UI_MODE_NIGHT_YES
    }

    fun resolveTheme(palette: String, isDark: Boolean): WidgetThemeColors {
        val useLight = palette == "warmPaper" || (palette == "systemAuto" && !isDark)
        if (useLight) {
            return WidgetThemeColors(
                backgroundRes = R.drawable.widget_bg_paper,
                innerCardRes = R.drawable.widget_inner_paper,
                chipBgRes = R.drawable.widget_chip_paper,
                archEmblemRes = R.drawable.widget_arch_emblem_light,
                progressBarRes = R.drawable.widget_progress_bar_light,
                inkColor = 0xFF211C18.toInt(),
                mutedColor = 0xFF655D55.toInt(),
                accentColor = 0xFF765521.toInt(),
                prayedDotRes = R.drawable.widget_dot_prayed,
                emptyDotRes = R.drawable.widget_dot_empty_light,
                todayDotRes = R.drawable.widget_dot_today_light,
                todayPrayedDotRes = R.drawable.widget_dot_today_prayed_light,
                activeBeadRes = R.drawable.widget_bead_active,
                paterBeadRes = R.drawable.widget_bead_pater_light,
                isDarkSurface = false,
            )
        }
        if (palette == "systemAuto") {
            return WidgetThemeColors(
                backgroundRes = R.drawable.widget_bg_dark,
                innerCardRes = R.drawable.widget_inner_dark,
                chipBgRes = R.drawable.widget_chip_dark,
                archEmblemRes = R.drawable.widget_arch_emblem,
                progressBarRes = R.drawable.widget_progress_bar,
                inkColor = 0xFFF6EFE2.toInt(),
                mutedColor = 0xFFB9AFA2.toInt(),
                accentColor = 0xFFD0A85F.toInt(),
                prayedDotRes = R.drawable.widget_dot_prayed_light,
                emptyDotRes = R.drawable.widget_dot_empty,
                todayDotRes = R.drawable.widget_dot_today_dark,
                todayPrayedDotRes = R.drawable.widget_dot_today_prayed_dark,
                activeBeadRes = R.drawable.widget_bead_active_dark,
                paterBeadRes = R.drawable.widget_bead_pater,
                isDarkSurface = true,
            )
        }
        return WidgetThemeColors(
            backgroundRes = if (isDark) R.drawable.widget_bg_chapel_dark else R.drawable.widget_bg_chapel,
            innerCardRes = R.drawable.widget_inner_chapel,
            chipBgRes = R.drawable.widget_chip_chapel,
            archEmblemRes = R.drawable.widget_arch_emblem,
            progressBarRes = R.drawable.widget_progress_bar,
            inkColor = 0xFFF6EFE2.toInt(),
            mutedColor = 0xFFC8C0B2.toInt(),
            accentColor = 0xFFE7D4A7.toInt(),
            prayedDotRes = R.drawable.widget_dot_prayed_light,
            emptyDotRes = R.drawable.widget_dot_empty,
            todayDotRes = R.drawable.widget_dot_today_dark,
            todayPrayedDotRes = R.drawable.widget_dot_today_prayed_dark,
            activeBeadRes = R.drawable.widget_bead_active_dark,
            paterBeadRes = R.drawable.widget_bead_pater,
            isDarkSurface = true,
        )
    }

    private fun vestmentColor(raw: String?, isDarkSurface: Boolean): Int {
        return when (raw?.lowercase(Locale.US)) {
            "green" -> if (isDarkSurface) 0xFF89A592.toInt() else 0xFF3F5A49.toInt()
            "white" -> if (isDarkSurface) 0xFFE7D4A7.toInt() else 0xFF765521.toInt()
            "red" -> if (isDarkSurface) 0xFFDF858A.toInt() else 0xFF812638.toInt()
            "purple" -> if (isDarkSurface) 0xFFA99BC4.toInt() else 0xFF5C4A72.toInt()
            "rose" -> if (isDarkSurface) 0xFFDF858A.toInt() else 0xFF9E475B.toInt()
            else -> if (isDarkSurface) 0xFFE7D4A7.toInt() else 0xFF765521.toInt()
        }
    }

    private fun defaultState(palette: String, isDark: Boolean, isExpired: Boolean, isEmpty: Boolean): RenderState {
        val theme = resolveTheme(palette, isDark)
        return RenderState(
            firstName = null,
            greeting = null,
            liveGreeting = null,
            feast = null,
            seasonLabel = null,
            mystery = null,
            mysteryFruit = null,
            decades = emptyList(),
            psalmRefrain = null,
            devotion = "rosario",
            devotionLabel = null,
            vestmentColorHex = vestmentColor(null, theme.isDarkSurface),
            gospelReference = null,
            gospelExcerpt = null,
            pinnedIntention = null,
            progress = null,
            positionLabel = null,
            activeDecade = null,
            activeBeadInDecade = null,
            totalBeadsInDecade = null,
            activeMysteryName = null,
            activeMysteryFruit = null,
            currentStep = 0,
            totalSteps = 0,
            completedToday = false,
            prayedDaysThisWeek = 0,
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
        return letters.mapIndexed { idx, label -> WidgetWeekDay(label, false, isToday = idx == 6) }
    }

    fun decode(raw: String?, isDark: Boolean): RenderState {
        val deviceTz = LiturgicalCalendarHelper.resolveValidIanaTimeZone(TimeZone.getDefault().id)
        val tzId = if (!raw.isNullOrBlank()) {
            try {
                val json = JSONObject(raw)
                val snapTz = json.optNonBlankString("timeZone")
                if (snapTz != null && LiturgicalCalendarHelper.isValidIanaTimeZone(snapTz)) {
                    snapTz
                } else {
                    deviceTz
                }
            } catch (_: Exception) {
                deviceTz
            }
        } else {
            deviceTz
        }
        return decode(raw, todayKey(tzId), isDark)
    }

    fun decode(raw: String?, today: String, isDark: Boolean): RenderState {
        if (raw.isNullOrBlank()) return defaultState("chapelGreen", isDark, isExpired = false, isEmpty = true)
        return try {
            val json = JSONObject(raw)
            val schema = json.optInt("schemaVersion", 0)
            if (schema != 1) return defaultState("chapelGreen", isDark, isExpired = false, isEmpty = true)
            val tzId = json.optNonBlankString("timeZone")
                ?.takeIf { LiturgicalCalendarHelper.isValidIanaTimeZone(it) }
                ?: LiturgicalCalendarHelper.resolveValidIanaTimeZone(TimeZone.getDefault().id)
            val palette = json.optNonBlankString("palette") ?: "chapelGreen"
            val theme = resolveTheme(palette, isDark)
            val firstName = json.optNonBlankString("firstName")
            val greeting = json.optNonBlankString("greeting")
            val liveGreeting = computeLiveGreeting(firstName, greeting, tzId)
            val pinned = json.optNonBlankString("pinnedIntention")
            val preferredDevotion = json.optNonBlankString("preferredDevotion") ?: "rosario"
            var completedToday = json.optBoolean("completedToday", false)

            val rawWeek = mutableListOf<Triple<String?, String, Boolean>>()
            val weekArr = json.optJSONArray("week")
            if (weekArr != null) {
                for (i in 0 until weekArr.length()) {
                    val w = weekArr.optJSONObject(i) ?: continue
                    rawWeek.add(
                        Triple(
                            w.optNonBlankString("date"),
                            w.optNonBlankString("weekday") ?: "•",
                            w.optBoolean("completed", false),
                        ),
                    )
                }
            }
            val lastWeekDate = rawWeek.lastOrNull()?.first
            val normalizedWeek: List<WidgetWeekDay>
            val prayedDaysThisWeek: Int
            if (rawWeek.size == 7 && lastWeekDate != null && lastWeekDate < today) {
                val dayDiff = LiturgicalCalendarHelper.calendarDayDifference(lastWeekDate, today)
                val completedByDate = mutableMapOf<String, Boolean>()
                for (entry in rawWeek) {
                    val dateKey = entry.first ?: continue
                    completedByDate[dateKey] = entry.third
                }
                val rolled = mutableListOf<WidgetWeekDay>()
                for (offset in 6 downTo 0) {
                    val dateKey = LiturgicalCalendarHelper.addDays(today, -offset)
                    val completed = if (dayDiff in 1..6) {
                        completedByDate[dateKey] ?: false
                    } else {
                        false
                    }
                    rolled.add(
                        WidgetWeekDay(
                            weekday = LiturgicalCalendarHelper.weekdayLabel(dateKey),
                            completed = completed,
                            isToday = offset == 0,
                        ),
                    )
                }
                normalizedWeek = rolled
                completedToday = false
                prayedDaysThisWeek = rolled.count { it.completed }
            } else {
                normalizedWeek = if (rawWeek.size == 7) {
                    rawWeek.mapIndexed { idx, entry ->
                        WidgetWeekDay(
                            weekday = entry.second,
                            completed = entry.third,
                            isToday = idx == 6,
                        )
                    }
                } else {
                    defaultWeek()
                }
                prayedDaysThisWeek = if (json.has("prayedDaysThisWeek")) {
                    json.optInt("prayedDaysThisWeek", normalizedWeek.count { it.completed })
                } else {
                    normalizedWeek.count { it.completed }
                }
            }

            // Find today's entry in the 7-day rolling schedule
            val days = json.optJSONArray("days")
            var todayDay: JSONObject? = null
            if (days != null) {
                for (i in 0 until days.length()) {
                    val d = days.optJSONObject(i) ?: continue
                    if (d.optNonBlankString("date") == today) {
                        todayDay = d
                        break
                    }
                }
            }
            if (todayDay == null) {
                return defaultState(palette, isDark, isExpired = true, isEmpty = false).copy(
                    firstName = firstName,
                    greeting = greeting,
                    liveGreeting = liveGreeting,
                    pinnedIntention = pinned,
                    week = normalizedWeek,
                    completedToday = completedToday,
                    prayedDaysThisWeek = prayedDaysThisWeek,
                )
            }

            val mystery = todayDay.optNonBlankString("mysteryLabel")
                ?: todayDay.optNonBlankString("mysteryType")
            val mysteryFruit = todayDay.optNonBlankString("mysteryFruit")
            val psalmRefrain = todayDay.optNonBlankString("psalmRefrain")
            val decadesList = mutableListOf<String>()
            val decadesArr = todayDay.optJSONArray("decades")
            if (decadesArr != null) {
                for (i in 0 until decadesArr.length()) {
                    if (decadesArr.isNull(i)) continue
                    val item = decadesArr.optString(i, "").trim()
                    if (item.isNotEmpty()) decadesList.add(item)
                }
            }
            val seasonLabel = todayDay.optNonBlankString("seasonLabel")
                ?: todayDay.optNonBlankString("season")
            val feast = todayDay.optNonBlankString("title")
            val devotionLabel = todayDay.optNonBlankString("devotionLabel")
            val vestment = vestmentColor(
                todayDay.optNonBlankString("vestmentColor"),
                theme.isDarkSurface,
            )

            val gospelObj = todayDay.optJSONObject("gospel")
            val gospelRef = gospelObj?.optNonBlankString("reference")
            val gospelExcerpt = gospelObj?.optNonBlankString("excerpt")

            val active = json.optJSONObject("activePrayer")
            var progress: String? = null
            var positionLabel: String? = null
            var activeDecade: Int? = null
            var activeBeadInDecade: Int? = null
            var totalBeadsInDecade: Int? = null
            var activeMysteryName: String? = null
            var activeMysteryFruit: String? = null
            var cur = 0
            var tot = 0
            val action = if (active != null) {
                cur = active.optInt("currentStep", 0)
                tot = active.optInt("totalSteps", 0)
                if (cur > 0 && tot > 0) progress = "Passo $cur de $tot"
                positionLabel = active.optNonBlankString("positionLabel")
                if (active.has("activeDecade") && !active.isNull("activeDecade")) {
                    activeDecade = active.optInt("activeDecade")
                }
                if (active.has("activeBeadInDecade") && !active.isNull("activeBeadInDecade")) {
                    activeBeadInDecade = active.optInt("activeBeadInDecade")
                }
                if (active.has("totalBeadsInDecade") && !active.isNull("totalBeadsInDecade")) {
                    totalBeadsInDecade = active.optInt("totalBeadsInDecade")
                }
                activeMysteryName = active.optNonBlankString("activeMysteryName")
                activeMysteryFruit = active.optNonBlankString("activeMysteryFruit")
                "Continuar"
            } else {
                "Rezar"
            }

            RenderState(
                firstName = firstName,
                greeting = greeting,
                liveGreeting = liveGreeting,
                feast = feast,
                seasonLabel = seasonLabel,
                mystery = mystery,
                mysteryFruit = mysteryFruit,
                decades = decadesList,
                psalmRefrain = psalmRefrain,
                devotion = preferredDevotion,
                devotionLabel = devotionLabel,
                vestmentColorHex = vestment,
                gospelReference = gospelRef,
                gospelExcerpt = gospelExcerpt,
                pinnedIntention = pinned,
                progress = progress,
                positionLabel = positionLabel,
                activeDecade = activeDecade,
                activeBeadInDecade = activeBeadInDecade,
                totalBeadsInDecade = totalBeadsInDecade,
                activeMysteryName = activeMysteryName,
                activeMysteryFruit = activeMysteryFruit,
                currentStep = cur,
                totalSteps = tot,
                completedToday = completedToday,
                prayedDaysThisWeek = prayedDaysThisWeek,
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
