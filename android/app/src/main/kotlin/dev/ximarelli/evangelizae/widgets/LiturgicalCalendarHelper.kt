package dev.ximarelli.evangelizae.widgets

import java.util.Calendar
import java.util.GregorianCalendar
import java.util.Locale
import java.util.TimeZone

data class MysteryInfo(
    val type: String,
    val label: String,
    val fruit: String,
    val decades: List<String>,
)

/**
 * Pure-JVM liturgical calendar, rosary mystery, and date helpers mirroring
 * `packages/evangelizae_domain` (`liturgical_date.dart`, `day_context.dart`,
 * and `rosary_engine.dart`) so background Android widget updates remain
 * accurate even when the app has not been opened for days.
 */
object LiturgicalCalendarHelper {
    const val DEFAULT_TIME_ZONE = "America/Sao_Paulo"

    private val NON_IANA_OFFSET_PREFIX = Regex("^(?:[+-]\\d|GMT|UTC[+-])", RegexOption.IGNORE_CASE)
    private val AVAILABLE_TZ_IDS: Set<String> by lazy { TimeZone.getAvailableIDs().toSet() }
    private val WEEKDAY_LABELS = arrayOf("D", "S", "T", "Q", "Q", "S", "S")

    fun isValidIanaTimeZone(candidate: String?): Boolean {
        val trimmed = candidate?.trim().orEmpty()
        if (trimmed.isEmpty()) return false
        if (NON_IANA_OFFSET_PREFIX.containsMatchIn(trimmed)) return false
        if (trimmed != "UTC" && !trimmed.contains('/')) return false
        return AVAILABLE_TZ_IDS.contains(trimmed)
    }

    fun resolveValidIanaTimeZone(candidate: String?): String {
        return if (isValidIanaTimeZone(candidate)) candidate!!.trim() else DEFAULT_TIME_ZONE
    }

    fun todayKey(
        timeZoneId: String? = null,
        nowMillis: Long = System.currentTimeMillis(),
    ): String {
        val tz = TimeZone.getTimeZone(resolveValidIanaTimeZone(timeZoneId))
        val cal = Calendar.getInstance(tz).apply { timeInMillis = nowMillis }
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.US, "%04d-%02d-%02d", y, m, d)
    }

    fun parseDateKeyUtc(dateKey: String): GregorianCalendar? {
        val parts = dateKey.trim().split('-')
        if (parts.size != 3) return null
        val y = parts[0].toIntOrNull() ?: return null
        val m = parts[1].toIntOrNull() ?: return null
        val d = parts[2].toIntOrNull() ?: return null
        if (m !in 1..12 || d !in 1..31) return null
        return GregorianCalendar(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(y, m - 1, d, 12, 0, 0)
            isLenient = false
        }.also {
            try {
                it.timeInMillis
            } catch (_: Exception) {
                return null
            }
        }
    }

    fun formatDateKey(cal: Calendar): String {
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.US, "%04d-%02d-%02d", y, m, d)
    }

    fun addDays(dateKey: String, days: Int): String {
        val cal = parseDateKeyUtc(dateKey) ?: return dateKey
        cal.add(Calendar.DAY_OF_MONTH, days)
        return formatDateKey(cal)
    }

    fun calendarDayDifference(earlier: String, later: String): Int {
        val a = parseDateKeyUtc(earlier) ?: return 0
        val b = parseDateKeyUtc(later) ?: return 0
        val diffMillis = b.timeInMillis - a.timeInMillis
        val dayMillis = 24L * 60L * 60L * 1000L
        return Math.round(diffMillis.toDouble() / dayMillis.toDouble()).toInt()
    }

    /** Returns single-letter pt-BR weekday initial: D, S, T, Q, Q, S, S. */
    fun weekdayLabel(dateKey: String): String {
        val cal = parseDateKeyUtc(dateKey) ?: return "•"
        val dow = cal.get(Calendar.DAY_OF_WEEK) // Calendar.SUNDAY=1 .. SATURDAY=7
        return WEEKDAY_LABELS[(dow - Calendar.SUNDAY).coerceIn(0, 6)]
    }

    private fun utcDate(year: Int, month1Based: Int, day: Int): GregorianCalendar {
        return GregorianCalendar(TimeZone.getTimeZone("UTC")).apply {
            clear()
            set(year, month1Based - 1, day, 12, 0, 0)
        }
    }

    private fun plusDays(base: GregorianCalendar, days: Int): GregorianCalendar {
        return (base.clone() as GregorianCalendar).apply {
            add(Calendar.DAY_OF_MONTH, days)
        }
    }

    /** Meeus/Jones/Butcher algorithm for Gregorian Easter Sunday. */
    fun computeEasterSunday(year: Int): String {
        val a = year % 19
        val b = year / 100
        val c = year % 100
        val d = b / 4
        val e = b % 4
        val f = (b + 8) / 25
        val g = (b - f + 1) / 3
        val h = (19 * a + b - d - g + 15) % 30
        val i = c / 4
        val k = c % 4
        val l = (32 + 2 * e + 2 * i - h - k) % 7
        val m = (a + 11 * h + 22 * l) / 451
        val month = (h + l - 7 * m + 114) / 31
        val day = (h + l - 7 * m + 114) % 31 + 1
        return String.format(Locale.US, "%04d-%02d-%02d", year, month, day)
    }

    /** First Sunday of Advent: the Sunday on or nearest to November 30. */
    private fun computeFirstAdventSunday(year: Int): GregorianCalendar {
        val nov30 = utcDate(year, 11, 30)
        val back = nov30.get(Calendar.DAY_OF_WEEK) - Calendar.SUNDAY // 0..6
        val forward = (7 - back) % 7
        return plusDays(nov30, if (forward < back) forward else -back)
    }

    /**
     * Feast of the Baptism of the Lord closes Christmas time:
     * the Sunday after January 6, or January 7 when Epiphany falls on a Sunday.
     */
    private fun computeBaptismOfTheLord(year: Int): GregorianCalendar {
        val epiphany = utcDate(year, 1, 6)
        val dow = epiphany.get(Calendar.DAY_OF_WEEK) - Calendar.SUNDAY // 0..6
        return if (dow == 0) utcDate(year, 1, 7) else plusDays(epiphany, 7 - dow)
    }

    private data class SeasonSegment(
        val season: String,
        val start: String,
        val end: String,
    )

    private fun buildSeasonSegments(year: Int): List<SeasonSegment> {
        val easterKey = computeEasterSunday(year)
        val easter = parseDateKeyUtc(easterKey)!!
        val ashWednesday = formatDateKey(plusDays(easter, -46))
        val pentecostPlusOne = formatDateKey(plusDays(easter, 50))
        val adventStart = formatDateKey(computeFirstAdventSunday(year))
        val baptismNextYearPlusOne = formatDateKey(plusDays(computeBaptismOfTheLord(year + 1), 1))
        val jan1 = String.format(Locale.US, "%04d-01-01", year)
        val dec25 = String.format(Locale.US, "%04d-12-25", year)

        return listOf(
            SeasonSegment("lent", ashWednesday, easterKey),
            SeasonSegment("easter", easterKey, pentecostPlusOne),
            SeasonSegment("advent", adventStart, dec25),
            SeasonSegment("christmas", dec25, baptismNextYearPlusOne),
            SeasonSegment("ordinary", jan1, ashWednesday),
            SeasonSegment("ordinary", pentecostPlusOne, adventStart),
        )
    }

    fun computeSeason(dateKey: String): Pair<String, String> {
        val cal = parseDateKeyUtc(dateKey) ?: return "ordinary" to "Tempo Comum"
        val year = cal.get(Calendar.YEAR)
        val season = run {
            for (offset in -1..1) {
                for (segment in buildSeasonSegments(year + offset)) {
                    if (dateKey >= segment.start && dateKey < segment.end) {
                        return@run segment.season
                    }
                }
            }
            "ordinary"
        }
        val label = when (season) {
            "advent" -> "Advento"
            "christmas" -> "Natal"
            "lent" -> "Quaresma"
            "easter" -> "Tempo Pascal"
            else -> "Tempo Comum"
        }
        return season to label
    }

    fun computeMystery(dateKey: String): MysteryInfo {
        val cal = parseDateKeyUtc(dateKey)
        val dow = cal?.get(Calendar.DAY_OF_WEEK) ?: Calendar.SUNDAY
        return when (dow) {
            Calendar.MONDAY, Calendar.SATURDAY -> MysteryInfo(
                type = "gozosos",
                label = "Mistérios Gozosos",
                fruit = "A humildade cristã",
                decades = listOf(
                    "A Anunciação do Anjo a Nossa Senhora",
                    "A Visitação de Nossa Senhora a Santa Isabel",
                    "O Nascimento de Nosso Senhor Jesus Cristo em Belém",
                    "A Apresentação do Menino Jesus no Templo",
                    "O Encontro do Menino Jesus no Templo entre os Doutores",
                ),
            )
            Calendar.TUESDAY, Calendar.FRIDAY -> MysteryInfo(
                type = "dolorosos",
                label = "Mistérios Dolorosos",
                fruit = "A contrição pelos nossos pecados",
                decades = listOf(
                    "A Agonia de Jesus no Jardim das Oliveiras",
                    "A Flagelação de Nosso Senhor atado à Coluna",
                    "A Coroação de Espinhos de Nosso Senhor",
                    "Jesus carrega a Cruz a caminho do Calvário",
                    "A Crucificação e Morte de Nosso Senhor Jesus Cristo",
                ),
            )
            Calendar.THURSDAY -> MysteryInfo(
                type = "luminosos",
                label = "Mistérios Luminosos",
                fruit = "A fidelidade às promessas do Batismo",
                decades = listOf(
                    "O Batismo de Jesus no Rio Jordão",
                    "A Autorrevelação nas Bodas de Caná",
                    "O Anúncio do Reino de Deus e o Convite à Conversão",
                    "A Transfiguração de Jesus no Monte Tabor",
                    "A Instituição da Santíssima Eucaristia na Última Ceia",
                ),
            )
            else -> MysteryInfo(
                type = "gloriosos",
                label = "Mistérios Gloriosos",
                fruit = "A virtude teologal da fé viva",
                decades = listOf(
                    "A Triunfante Ressurreição de Jesus Cristo",
                    "A Ascensão de Nosso Senhor ao Céu",
                    "A Vinda do Espírito Santo sobre os Apóstolos no Pentecostes",
                    "A Assunção de Nossa Senhora em Corpo e Alma ao Céu",
                    "A Coroação de Nossa Senhora como Rainha do Céu e da Terra",
                ),
            )
        }
    }

    fun devotionLabel(devotion: String): String {
        return when (devotion) {
            "sao_jose" -> "Terço de São José"
            "lagrimas" -> "Coroa das Lágrimas"
            else -> "Santo Rosário"
        }
    }
}
