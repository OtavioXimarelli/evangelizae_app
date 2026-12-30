package dev.ximarelli.evangelizae.widgets

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class LiturgyWidgetUpdaterTest {
    private fun sampleLiturgy(
        date: String,
        title: String = "Terça-feira da 21ª Semana",
        color: String = "GREEN",
        gospelGroups: JSONArray? = null,
        psalmRefrain: String? = "O Senhor é o meu pastor.",
    ): JSONObject {
        val groups = JSONArray().apply {
            if (psalmRefrain != null) {
                put(
                    JSONObject().apply {
                        put("kind", "PSALM")
                        put(
                            "items",
                            JSONArray().put(
                                JSONObject().apply {
                                    put("title", "Salmo Responsorial")
                                    put("reference", "Sl 22")
                                    put("refrain", psalmRefrain)
                                    put("text", "O Senhor é o meu pastor, nada me faltará.")
                                },
                            ),
                        )
                    },
                )
            }
            if (gospelGroups != null) {
                put(
                    JSONObject().apply {
                        put("kind", "GOSPEL")
                        put("items", gospelGroups)
                    },
                )
            } else {
                put(
                    JSONObject().apply {
                        put("kind", "GOSPEL")
                        put(
                            "items",
                            JSONArray().put(
                                JSONObject().apply {
                                    put("title", "Evangelho")
                                    put("reference", "Mt 23, 23-26")
                                    put("text", "Naquele tempo, disse Jesus: Ai de vós, escribas e fariseus hipócritas.")
                                },
                            ),
                        )
                    },
                )
            }
        }
        return JSONObject().apply {
            put("date", date)
            put("title", title)
            put("color", color)
            put("prayers", JSONObject().apply { put("collect", "Oremos.") })
            put("groups", groups)
            put(
                "source",
                JSONObject().apply {
                    put("provider", "Edições CNBB")
                    put("fetchedAt", "${date}T08:00:00.000Z")
                    put("freshness", "LIVE")
                },
            )
        }
    }

    private fun sampleSnapshot(
        firstDate: String = "2026-08-25",
        completedToday: Boolean = true,
        withGospelDays: Int = 1,
        vestmentColor: String = "RED",
    ): JSONObject {
        val week = JSONArray()
        for (offset in 6 downTo 0) {
            val dateKey = LiturgicalCalendarHelper.addDays(firstDate, -offset)
            week.put(
                JSONObject().apply {
                    put("date", dateKey)
                    put("weekday", LiturgicalCalendarHelper.weekdayLabel(dateKey))
                    put("completed", offset == 0 && completedToday || offset == 2)
                    put("isToday", offset == 0)
                },
            )
        }
        val days = JSONArray()
        for (offset in 0 until 7) {
            val dateKey = LiturgicalCalendarHelper.addDays(firstDate, offset)
            days.put(
                JSONObject().apply {
                    put("date", dateKey)
                    put("season", "ordinary")
                    put("seasonLabel", "Tempo Comum")
                    put("title", if (offset < withGospelDays) "Festa $dateKey" else JSONObject.NULL)
                    put("vestmentColor", vestmentColor)
                    put("mysteryType", "dolorosos")
                    put("mysteryLabel", "Mistérios Dolorosos")
                    put("devotion", "rosario")
                    put("devotionLabel", "Santo Rosário")
                    if (offset < withGospelDays) {
                        put(
                            "gospel",
                            JSONObject().apply {
                                put("reference", "Mt 1,1")
                                put("excerpt", "Texto de $dateKey")
                            },
                        )
                    } else {
                        put("gospel", JSONObject.NULL)
                    }
                },
            )
        }
        return JSONObject().apply {
            put("schemaVersion", 1)
            put("generatedAt", "${firstDate}T12:00:00.000Z")
            put("timeZone", "America/Sao_Paulo")
            put("palette", "warmPaper")
            put("firstName", "Ana")
            put("greeting", "Bom dia, Ana.")
            put("preferredDevotion", "rosario")
            put("completedToday", completedToday)
            put("prayedDaysThisWeek", if (completedToday) 2 else 1)
            put("pinnedIntention", "Pela minha família")
            put(
                "activePrayer",
                JSONObject().apply {
                    put("devotion", "rosario")
                    put("currentStep", 12)
                    put("totalSteps", 73)
                },
            )
            put("week", week)
            put("days", days)
        }
    }

    @Test
    fun liturgicalCalendarHelper_computesSeasonsMysteriesAndTimeZones() {
        assertEquals("2026-04-05", LiturgicalCalendarHelper.computeEasterSunday(2026))
        assertEquals("ordinary" to "Tempo Comum", LiturgicalCalendarHelper.computeSeason("2026-08-25"))
        assertEquals("lent" to "Quaresma", LiturgicalCalendarHelper.computeSeason("2026-02-20"))
        assertEquals("easter" to "Tempo Pascal", LiturgicalCalendarHelper.computeSeason("2026-04-10"))
        assertEquals("advent" to "Advento", LiturgicalCalendarHelper.computeSeason("2026-12-06"))
        assertEquals("christmas" to "Natal", LiturgicalCalendarHelper.computeSeason("2026-12-26"))

        // 2026-08-25 is Tuesday -> Dolorosos
        val tuesday = LiturgicalCalendarHelper.computeMystery("2026-08-25")
        assertEquals("dolorosos", tuesday.type)
        assertEquals(5, tuesday.decades.size)
        // 2026-08-24 is Monday -> Gozosos
        assertEquals("gozosos", LiturgicalCalendarHelper.computeMystery("2026-08-24").type)
        // 2026-08-27 is Thursday -> Luminosos
        assertEquals("luminosos", LiturgicalCalendarHelper.computeMystery("2026-08-27").type)
        // 2026-08-26 is Wednesday -> Gloriosos
        assertEquals("gloriosos", LiturgicalCalendarHelper.computeMystery("2026-08-26").type)

        assertEquals(2, LiturgicalCalendarHelper.calendarDayDifference("2026-08-25", "2026-08-27"))
        assertEquals("T", LiturgicalCalendarHelper.weekdayLabel("2026-08-25"))
        assertEquals("D", LiturgicalCalendarHelper.weekdayLabel("2026-08-23"))

        assertTrue(LiturgicalCalendarHelper.isValidIanaTimeZone("America/Sao_Paulo"))
        assertTrue(LiturgicalCalendarHelper.isValidIanaTimeZone("UTC"))
        assertFalse(LiturgicalCalendarHelper.isValidIanaTimeZone("-03:00"))
        assertFalse(LiturgicalCalendarHelper.isValidIanaTimeZone("GMT-03:00"))
        assertEquals("America/Sao_Paulo", LiturgicalCalendarHelper.resolveValidIanaTimeZone("GMT-03:00"))
    }

    @Test
    fun capelaDiariaSnapshot_fixesUppercaseVestmentNullStringsAndRollsWeek() {
        val snap = sampleSnapshot(firstDate = "2026-08-25", completedToday = true, vestmentColor = "RED")
        // Replace a field with explicit JSON null to ensure optNonBlankString ignores it.
        snap.put("pinnedIntention", JSONObject.NULL)
        snap.getJSONArray("days").getJSONObject(0).put("psalmRefrain", JSONObject.NULL)

        // Decode on same day: RED must map to light-surface oxblood (0xFF812638), not fallback accent.
        val sameDay = CapelaDiariaSnapshot.decode(snap.toString(), "2026-08-25", isDark = false)
        assertEquals(0xFF812638.toInt(), sameDay.vestmentColorHex)
        assertNull(sameDay.pinnedIntention)
        assertNull(sameDay.psalmRefrain)
        assertTrue(sameDay.completedToday)
        assertEquals(2, sameDay.prayedDaysThisWeek)

        // Decode 1 day later: week rolls forward, completedToday resets to false, prior completion stays.
        val nextDay = CapelaDiariaSnapshot.decode(snap.toString(), "2026-08-26", isDark = false)
        assertFalse(nextDay.completedToday)
        assertEquals(2, nextDay.prayedDaysThisWeek) // 2026-08-23 and 2026-08-25 stay inside 7-day window
        assertTrue(nextDay.week.last().isToday)
        assertFalse(nextDay.week.last().completed)
        assertTrue(nextDay.week[5].completed) // yesterday (2026-08-25)
    }

    @Test
    fun needsRefreshSnapshot_respectsEmptyExpiredAndFreshStates() {
        assertFalse(LiturgyWidgetUpdater.needsRefreshSnapshot(null, "2026-08-25", null))
        assertFalse(LiturgyWidgetUpdater.needsRefreshSnapshot("", "2026-08-25", null))

        val expired = sampleSnapshot(firstDate = "2026-08-10", withGospelDays = 7).toString()
        assertTrue(LiturgyWidgetUpdater.needsRefreshSnapshot(expired, "2026-08-25", "2026-08-25"))

        val missingTodayGospel = sampleSnapshot(firstDate = "2026-08-25", withGospelDays = 0).toString()
        assertTrue(LiturgyWidgetUpdater.needsRefreshSnapshot(missingTodayGospel, "2026-08-25", "2026-08-25"))

        val onlyOneDay = sampleSnapshot(firstDate = "2026-08-25", withGospelDays = 1).toString()
        assertTrue(LiturgyWidgetUpdater.needsRefreshSnapshot(onlyOneDay, "2026-08-25", "2026-08-24"))

        val freshWindow = sampleSnapshot(firstDate = "2026-08-25", withGospelDays = 7).toString()
        assertFalse(LiturgyWidgetUpdater.needsRefreshSnapshot(freshWindow, "2026-08-25", "2026-08-24"))
    }

    @Test
    fun extractPreferredGospelAndPsalm_preferLongFormAndTruncateCleanly() {
        val longText = "Naquele tempo, disse Jesus aos seus discípulos: " +
            "Permanecei em mim, e eu permanecerei em vós. ".repeat(10)
        val gospelItems = JSONArray().apply {
            put(
                JSONObject().apply {
                    put("title", "Evangelho (forma breve)")
                    put("reference", "Jo 15, 1-4")
                    put("text", "Versão curta.")
                },
            )
            put(
                JSONObject().apply {
                    put("title", "Evangelho (forma longa)")
                    put("reference", "Jo 15, 1-8")
                    put("text", longText)
                },
            )
        }
        val liturgy = sampleLiturgy(
            date = "2026-08-25",
            gospelGroups = gospelItems,
            psalmRefrain = "   O Senhor\n é   o meu pastor.  ",
        )

        val gospel = LiturgyWidgetUpdater.extractPreferredGospel(liturgy)
        assertNotNull(gospel)
        assertEquals("Jo 15, 1-8", gospel!!.first)
        assertNotNull(gospel.second)
        assertTrue(gospel.second!!.length <= 281)
        assertTrue(gospel.second!!.endsWith("…"))

        assertEquals("O Senhor é o meu pastor.", LiturgyWidgetUpdater.extractPsalmRefrain(liturgy))
    }

    @Test
    fun mergeLiturgyIntoSnapshot_rollsExpiredSnapshotPreservesUserStateAndPopulatesDays() {
        val oldSnapshot = sampleSnapshot(firstDate = "2026-08-10", completedToday = true, withGospelDays = 1)
        val cal = Calendar.getInstance(TimeZone.getTimeZone("America/Sao_Paulo")).apply {
            set(2026, Calendar.AUGUST, 25, 9, 30, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val fetched = mapOf(
            "2026-08-25" to sampleLiturgy("2026-08-25", title = "Festa Hoje", color = "WHITE"),
            "2026-08-26" to sampleLiturgy("2026-08-26", title = "Festa Amanhã", color = "RED"),
        )

        val mergedRaw = LiturgyWidgetUpdater.mergeLiturgyIntoSnapshot(
            rawSnapshot = oldSnapshot.toString(),
            fetchedByDate = fetched,
            timeZoneId = "America/Sao_Paulo",
            nowMillis = cal.timeInMillis,
        )
        assertNotNull(mergedRaw)

        val merged = JSONObject(mergedRaw!!)
        assertEquals("Ana", merged.getString("firstName"))
        assertEquals("Bom dia, Ana.", merged.getString("greeting"))
        assertEquals("warmPaper", merged.getString("palette"))
        assertEquals("Pela minha família", merged.getString("pinnedIntention"))
        assertEquals(12, merged.getJSONObject("activePrayer").getInt("currentStep"))
        assertFalse(merged.getBoolean("completedToday"))
        assertEquals(0, merged.getInt("prayedDaysThisWeek"))

        val week = merged.getJSONArray("week")
        assertEquals(7, week.length())
        assertEquals("2026-08-25", week.getJSONObject(6).getString("date"))
        assertTrue(week.getJSONObject(6).getBoolean("isToday"))

        val days = merged.getJSONArray("days")
        assertEquals(7, days.length())
        assertEquals("2026-08-25", days.getJSONObject(0).getString("date"))
        assertEquals("Festa Hoje", days.getJSONObject(0).getString("title"))
        assertEquals("WHITE", days.getJSONObject(0).getString("vestmentColor"))
        assertEquals("O Senhor é o meu pastor.", days.getJSONObject(0).getString("psalmRefrain"))
        assertEquals("Mt 23, 23-26", days.getJSONObject(0).getJSONObject("gospel").getString("reference"))
        assertEquals("2026-08-26", days.getJSONObject(1).getString("date"))
        assertEquals("Festa Amanhã", days.getJSONObject(1).getString("title"))
        assertEquals("RED", days.getJSONObject(1).getString("vestmentColor"))
        assertEquals("2026-08-31", days.getJSONObject(6).getString("date"))
    }
}
