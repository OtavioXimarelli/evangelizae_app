package dev.ximarelli.evangelizae.widgets

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Background daily-liturgy fetcher and snapshot merger for Android home-screen
 * widgets. Pure JVM helpers allow thorough unit testing without Robolectric.
 */
object LiturgyWidgetUpdater {
    const val PREFS_NAME = "evangelizae_widget"
    const val KEY_SNAPSHOT = "snapshot"
    const val KEY_API_BASE_URL = "api_base_url"
    const val KEY_LAST_BG_SYNC_DATE = "last_bg_sync_date"
    const val KEY_BG_LITURGY_CACHE = "bg_liturgy_cache_json"
    const val DEFAULT_API_BASE_URL = "https://api.evangelizae.com/api/v1"
    private const val WINDOW_DAYS = 7
    private const val TIMEOUT_MS = 15_000
    private const val GOSPEL_LIMIT = 280
    private const val PSALM_LIMIT = 180

    private val VALID_COLORS = setOf("GREEN", "WHITE", "RED", "PURPLE", "ROSE")
    private val VALID_KINDS = setOf("FIRST_READING", "PSALM", "SECOND_READING", "GOSPEL", "EXTRA")
    private val VALID_PRAYER_KEYS = setOf("collect", "offerings", "communion")
    private val VALID_ANTIPHON_KEYS = setOf("entrance", "communion")
    private val WHITESPACE = Regex("\\s+")
    private val LONG_GOSPEL_MARKER = Regex("\\b(long[ao]|complet[ao]|extens[ao]|integral)\\b")
    private val SHORT_GOSPEL_MARKER = Regex("\\b(breve|curt[ao]|reduzid[ao]|resumid[ao])\\b")

    sealed class FetchResult {
        data class Success(val byDate: Map<String, JSONObject>) : FetchResult()
        data object TransientFailure : FetchResult()
        data object PermanentFailure : FetchResult()
    }

    enum class SyncOutcome {
        SKIPPED,
        UP_TO_DATE,
        UPDATED,
        TRANSIENT_FAILURE,
        PERMANENT_FAILURE,
    }

    fun resolveApiBaseUrl(raw: String): String {
        val trimmed = raw.trim().trimEnd('/')
        if (trimmed.isEmpty()) return ""
        return try {
            val url = URL(trimmed)
            if (url.path.isNullOrEmpty() || url.path == "/") {
                "$trimmed/api/v1"
            } else {
                trimmed
            }
        } catch (_: Exception) {
            trimmed
        }
    }

    private fun stripDiacriticsLower(raw: String): String {
        val out = StringBuilder(raw.length)
        for (ch in raw.lowercase(Locale.ROOT).trim()) {
            val mapped = when (ch) {
                'á', 'à', 'â', 'ã', 'ä' -> 'a'
                'é', 'è', 'ê', 'ë' -> 'e'
                'í', 'ì', 'î', 'ï' -> 'i'
                'ó', 'ò', 'ô', 'õ', 'ö' -> 'o'
                'ú', 'ù', 'û', 'ü' -> 'u'
                'ç' -> 'c'
                else -> ch
            }
            out.append(mapped)
        }
        return out.toString().replace(WHITESPACE, " ")
    }

    private fun gospelFormTier(reading: JSONObject): Int {
        val title = reading.optNonBlankString("title").orEmpty()
        val ref = reading.optNonBlankString("reference").orEmpty()
        val haystack = stripDiacriticsLower("$title $ref")
        val hasLong = LONG_GOSPEL_MARKER.containsMatchIn(haystack)
        val hasShort = SHORT_GOSPEL_MARKER.containsMatchIn(haystack)
        return when {
            hasLong && !hasShort -> 1
            hasShort && !hasLong -> -1
            else -> 0
        }
    }

    private fun isValidReading(obj: JSONObject?): Boolean {
        if (obj == null) return false
        if (!obj.has("title") || obj.isNull("title") || obj.opt("title") !is String) return false
        if (!obj.has("text") || obj.isNull("text") || obj.opt("text") !is String) return false
        if (obj.has("reference") && !obj.isNull("reference") && obj.opt("reference") !is String) return false
        if (obj.has("refrain") && !obj.isNull("refrain") && obj.opt("refrain") !is String) return false
        return true
    }

    private fun isValidGroup(obj: JSONObject?): Boolean {
        if (obj == null) return false
        val kind = obj.optNonBlankString("kind") ?: return false
        if (!VALID_KINDS.contains(kind)) return false
        val items = obj.optJSONArray("items") ?: return false
        if (items.length() == 0) return false
        for (i in 0 until items.length()) {
            if (!isValidReading(items.optJSONObject(i))) return false
        }
        return true
    }

    private fun isValidReflection(obj: JSONObject?): Boolean {
        if (obj == null) return false
        if (obj.optNonBlankString("text") == null) return false
        if (obj.optNonBlankString("attribution") == null) return false
        if (obj.has("reference") && !obj.isNull("reference") && obj.opt("reference") !is String) return false
        return true
    }

    private fun isValidAntiphons(obj: JSONObject?): Boolean {
        if (obj == null) return false
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            if (!VALID_ANTIPHON_KEYS.contains(k)) return false
            if (!obj.isNull(k) && obj.opt(k) !is String) return false
        }
        return true
    }

    private fun isValidIsoTimestamp(raw: String): Boolean {
        return try {
            java.time.OffsetDateTime.parse(raw)
            true
        } catch (_: Exception) {
            try {
                java.time.Instant.parse(raw)
                true
            } catch (_: Exception) {
                // Fallback for older API levels without java.time desugaring if any
                Regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}").containsMatchIn(raw)
            }
        }
    }

    /** Strict contract validator matching `isDailyLiturgy` in `liturgy_dtos.dart`. */
    fun isValidDailyLiturgy(obj: JSONObject?, expectedDate: String): Boolean {
        if (obj == null) return false
        if (obj.optNonBlankString("date") != expectedDate) return false
        if (obj.optNonBlankString("title") == null) return false
        val color = obj.optNonBlankString("color") ?: return false
        if (!VALID_COLORS.contains(color)) return false

        val prayers = obj.optJSONObject("prayers") ?: return false
        val prayerKeys = prayers.keys()
        while (prayerKeys.hasNext()) {
            val k = prayerKeys.next()
            if (!VALID_PRAYER_KEYS.contains(k)) return false
            if (!prayers.isNull(k) && prayers.opt(k) !is String) return false
        }

        val groups = obj.optJSONArray("groups") ?: return false
        if (groups.length() == 0) return false
        for (i in 0 until groups.length()) {
            if (!isValidGroup(groups.optJSONObject(i))) return false
        }

        if (obj.has("reflection") && !obj.isNull("reflection") && !isValidReflection(obj.optJSONObject("reflection"))) {
            return false
        }
        if (obj.has("antiphons") && !obj.isNull("antiphons") && !isValidAntiphons(obj.optJSONObject("antiphons"))) {
            return false
        }

        val source = obj.optJSONObject("source") ?: return false
        if (source.optNonBlankString("provider") == null) return false
        val fetchedAt = source.optNonBlankString("fetchedAt") ?: return false
        if (!isValidIsoTimestamp(fetchedAt)) return false
        val freshness = source.optNonBlankString("freshness") ?: return false
        return freshness == "LIVE" || freshness == "CACHED"
    }

    private fun truncateAtWordBoundary(raw: String, limit: Int): String? {
        val text = raw.trim().replace(WHITESPACE, " ")
        if (text.isEmpty()) return null
        if (text.length <= limit) return text
        var cut = limit
        while (cut > 0 && text[cut - 1] != ' ') {
            cut -= 1
        }
        if (cut == 0) cut = limit
        if (cut > 0 && Character.isHighSurrogate(text[cut - 1])) {
            cut -= 1
        }
        return text.substring(0, cut).trimEnd() + "…"
    }

    /**
     * Exact port of `selectPreferredGospelFromLiturgy` + `extractGospelExcerpt`:
     * prefers long form over short form, breaks ties by text length, and
     * truncates at a word boundary at 280 characters.
     */
    fun extractPreferredGospel(liturgy: JSONObject?): Pair<String?, String?>? {
        if (liturgy == null) return null
        val groups = liturgy.optJSONArray("groups") ?: return null
        val candidates = mutableListOf<JSONObject>()
        for (i in 0 until groups.length()) {
            val g = groups.optJSONObject(i) ?: continue
            if (g.optNonBlankString("kind") != "GOSPEL") continue
            val items = g.optJSONArray("items") ?: continue
            for (j in 0 until items.length()) {
                val item = items.optJSONObject(j) ?: continue
                candidates.add(item)
            }
        }
        if (candidates.isEmpty()) return null
        var best = candidates[0]
        var bestTier = gospelFormTier(best)
        var bestLen = best.optNonBlankString("text")?.length ?: 0
        for (i in 1 until candidates.size) {
            val candidate = candidates[i]
            val tier = gospelFormTier(candidate)
            val len = candidate.optNonBlankString("text")?.length ?: 0
            if (tier > bestTier || (tier == bestTier && len > bestLen)) {
                best = candidate
                bestTier = tier
                bestLen = len
            }
        }
        val ref = best.optNonBlankString("reference")
        val excerpt = best.optNonBlankString("text")?.let { truncateAtWordBoundary(it, GOSPEL_LIMIT) }
        return ref to excerpt
    }

    /** Exact port of `extractPsalmRefrain` from `home_widget_snapshot.dart`. */
    fun extractPsalmRefrain(liturgy: JSONObject?): String? {
        if (liturgy == null) return null
        val groups = liturgy.optJSONArray("groups") ?: return null
        for (i in 0 until groups.length()) {
            val g = groups.optJSONObject(i) ?: continue
            if (g.optNonBlankString("kind") != "PSALM") continue
            val items = g.optJSONArray("items") ?: continue
            if (items.length() == 0) continue
            val refrain = items.optJSONObject(0)?.optNonBlankString("refrain") ?: continue
            return truncateAtWordBoundary(refrain, PSALM_LIMIT)
        }
        return null
    }

    /**
     * Returns true when the persisted widget snapshot needs a background API
     * fetch for `today` (never returns true for an empty/cleared snapshot so
     * fresh installs and wiped devices stay quiet).
     */
    fun needsRefreshSnapshot(
        rawSnapshot: String?,
        today: String,
        lastBgSyncDate: String?,
    ): Boolean {
        if (rawSnapshot.isNullOrBlank()) return false
        return try {
            val json = JSONObject(rawSnapshot)
            if (json.optInt("schemaVersion", 0) != 1) return false
            val days = json.optJSONArray("days") ?: return true
            if (days.length() == 0) return true

            val byDate = mutableMapOf<String, JSONObject>()
            for (i in 0 until days.length()) {
                val d = days.optJSONObject(i) ?: continue
                val dateKey = d.optNonBlankString("date") ?: continue
                byDate[dateKey] = d
            }

            val todayObj = byDate[today] ?: return true
            val hasTodayTitle = todayObj.optNonBlankString("title") != null
            val hasTodayExcerpt = todayObj.optJSONObject("gospel")?.optNonBlankString("excerpt") != null
            if (!hasTodayTitle || !hasTodayExcerpt) return true

            if (lastBgSyncDate != today) {
                val firstDate = days.optJSONObject(0)?.optNonBlankString("date")
                if (firstDate != today) return true
                var upcomingWithGospel = 0
                for (offset in 0 until WINDOW_DAYS) {
                    val key = LiturgicalCalendarHelper.addDays(today, offset)
                    val obj = byDate[key] ?: continue
                    if (obj.optJSONObject("gospel")?.optNonBlankString("excerpt") != null) {
                        upcomingWithGospel += 1
                    }
                }
                if (upcomingWithGospel < 2) return true
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun computeLiveGreeting(firstName: String?, timeZoneId: String, nowMillis: Long): String {
        val tz = TimeZone.getTimeZone(LiturgicalCalendarHelper.resolveValidIanaTimeZone(timeZoneId))
        val hour = Calendar.getInstance(tz).apply { timeInMillis = nowMillis }.get(Calendar.HOUR_OF_DAY)
        val base = when (hour) {
            in 0..4 -> "Boa madrugada"
            in 5..11 -> "Bom dia"
            in 12..17 -> "Boa tarde"
            else -> "Boa noite"
        }
        val clean = firstName?.trim().orEmpty()
        return if (clean.isNotEmpty()) "$base, $clean." else "$base."
    }

    private fun formatIsoUtc(nowMillis: Long): String {
        val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        fmt.timeZone = TimeZone.getTimeZone("UTC")
        return fmt.format(Date(nowMillis))
    }

    /**
     * Merges freshly fetched `DailyLiturgy` payloads into the existing widget
     * snapshot JSON, rolling `week` and `days` forward to `[today .. today+6]`
     * while preserving all user preferences, intentions, and active prayer.
     */
    fun mergeLiturgyIntoSnapshot(
        rawSnapshot: String,
        fetchedByDate: Map<String, JSONObject>,
        timeZoneId: String,
        nowMillis: Long = System.currentTimeMillis(),
    ): String? {
        return try {
            val resolvedTz = LiturgicalCalendarHelper.resolveValidIanaTimeZone(timeZoneId)
            val today = LiturgicalCalendarHelper.todayKey(resolvedTz, nowMillis)
            val existing = JSONObject(rawSnapshot)
            if (existing.optInt("schemaVersion", 0) != 1) return null

            val palette = existing.optNonBlankString("palette") ?: "chapelGreen"
            val firstName = existing.optNonBlankString("firstName")
            val preferredDevotion = existing.optNonBlankString("preferredDevotion") ?: "rosario"
            val devotionLabel = LiturgicalCalendarHelper.devotionLabel(preferredDevotion)
            val pinnedIntention = existing.optNonBlankString("pinnedIntention")
            val activePrayer = existing.optJSONObject("activePrayer")

            // Roll week forward to [today-6 .. today]
            val existingCompletedByDate = mutableMapOf<String, Boolean>()
            var lastWeekDate: String? = null
            val existingWeek = existing.optJSONArray("week")
            if (existingWeek != null) {
                for (i in 0 until existingWeek.length()) {
                    val item = existingWeek.optJSONObject(i) ?: continue
                    val d = item.optNonBlankString("date") ?: continue
                    existingCompletedByDate[d] = item.optBoolean("completed", false)
                    lastWeekDate = d
                }
            }

            val dayDiff = if (lastWeekDate != null) {
                LiturgicalCalendarHelper.calendarDayDifference(lastWeekDate, today)
            } else {
                0
            }
            val newWeek = JSONArray()
            var prayedCount = 0
            for (offset in 6 downTo 0) {
                val dateKey = LiturgicalCalendarHelper.addDays(today, -offset)
                val completed = if (lastWeekDate != null && dayDiff in 0..6) {
                    existingCompletedByDate[dateKey] ?: false
                } else {
                    false
                }
                if (completed) prayedCount += 1
                newWeek.put(
                    JSONObject().apply {
                        put("date", dateKey)
                        put("weekday", LiturgicalCalendarHelper.weekdayLabel(dateKey))
                        put("completed", completed)
                        put("isToday", offset == 0)
                    },
                )
            }
            val completedToday = if (lastWeekDate != null && lastWeekDate < today) {
                false
            } else {
                existing.optBoolean("completedToday", false)
            }

            // Index existing day entries so we keep cached liturgy when not overwritten
            val existingDaysByDate = mutableMapOf<String, JSONObject>()
            val existingDays = existing.optJSONArray("days")
            if (existingDays != null) {
                for (i in 0 until existingDays.length()) {
                    val d = existingDays.optJSONObject(i) ?: continue
                    val dateKey = d.optNonBlankString("date") ?: continue
                    existingDaysByDate[dateKey] = d
                }
            }

            val newDays = JSONArray()
            for (offset in 0 until WINDOW_DAYS) {
                val dateKey = LiturgicalCalendarHelper.addDays(today, offset)
                val (seasonKey, seasonLabel) = LiturgicalCalendarHelper.computeSeason(dateKey)
                val mystery = LiturgicalCalendarHelper.computeMystery(dateKey)
                val fetched = fetchedByDate[dateKey]
                val prevDay = existingDaysByDate[dateKey]

                val dayObj = JSONObject().apply {
                    put("date", dateKey)
                    put("season", seasonKey)
                    put("seasonLabel", seasonLabel)
                    put("mysteryType", mystery.type)
                    put("mysteryLabel", mystery.label)
                    put("mysteryFruit", mystery.fruit)
                    put("decades", JSONArray(mystery.decades))
                    put("devotion", preferredDevotion)
                    put("devotionLabel", devotionLabel)

                    if (fetched != null) {
                        put("title", fetched.optNonBlankString("title"))
                        put("vestmentColor", fetched.optNonBlankString("color"))
                        val psalmRefrain = extractPsalmRefrain(fetched)
                        if (psalmRefrain != null) {
                            put("psalmRefrain", psalmRefrain)
                        }
                        val gospel = extractPreferredGospel(fetched)
                        if (gospel != null) {
                            put(
                                "gospel",
                                JSONObject().apply {
                                    if (gospel.first != null) put("reference", gospel.first)
                                    if (gospel.second != null) put("excerpt", gospel.second)
                                },
                            )
                        } else {
                            put("gospel", JSONObject.NULL)
                        }
                        val src = fetched.optJSONObject("source")
                        if (src != null) {
                            put(
                                "source",
                                JSONObject().apply {
                                    put("provider", src.optNonBlankString("provider"))
                                    put("fetchedAt", src.optNonBlankString("fetchedAt"))
                                    put("freshness", src.optNonBlankString("freshness"))
                                },
                            )
                        } else {
                            put("source", JSONObject.NULL)
                        }
                    } else if (prevDay != null) {
                        prevDay.optNonBlankString("title")?.let { put("title", it) }
                        prevDay.optNonBlankString("vestmentColor")?.let { put("vestmentColor", it) }
                        prevDay.optNonBlankString("psalmRefrain")?.let { put("psalmRefrain", it) }
                        if (prevDay.has("gospel") && !prevDay.isNull("gospel")) {
                            put("gospel", prevDay.optJSONObject("gospel"))
                        } else {
                            put("gospel", JSONObject.NULL)
                        }
                        if (prevDay.has("source") && !prevDay.isNull("source")) {
                            put("source", prevDay.optJSONObject("source"))
                        } else {
                            put("source", JSONObject.NULL)
                        }
                    } else {
                        put("title", JSONObject.NULL)
                        put("vestmentColor", JSONObject.NULL)
                        put("gospel", JSONObject.NULL)
                        put("source", JSONObject.NULL)
                    }
                }
                newDays.put(dayObj)
            }

            JSONObject().apply {
                put("schemaVersion", 1)
                put("generatedAt", formatIsoUtc(nowMillis))
                put("timeZone", resolvedTz)
                put("palette", palette)
                if (firstName != null) put("firstName", firstName)
                put("greeting", computeLiveGreeting(firstName, resolvedTz, nowMillis))
                put("preferredDevotion", preferredDevotion)
                put("completedToday", completedToday)
                put("prayedDaysThisWeek", prayedCount)
                if (activePrayer != null) put("activePrayer", activePrayer)
                if (pinnedIntention != null) put("pinnedIntention", pinnedIntention)
                put("week", newWeek)
                put("days", newDays)
            }.toString()
        } catch (_: Exception) {
            null
        }
    }

    private data class HttpResponseData(val statusCode: Int, val body: String)

    private fun httpGet(urlString: String, timeZoneId: String): HttpResponseData {
        val conn = (URL(urlString).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = TIMEOUT_MS
            readTimeout = TIMEOUT_MS
            setRequestProperty("X-Timezone", timeZoneId)
            setRequestProperty("Accept-Language", "pt-BR")
            setRequestProperty("Accept", "application/json")
        }
        return try {
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val body = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            HttpResponseData(code, body)
        } finally {
            conn.disconnect()
        }
    }

    private fun isInvalidRequestBody(body: String): Boolean {
        return try {
            JSONObject(body).optNonBlankString("code") == "INVALID_REQUEST"
        } catch (_: Exception) {
            false
        }
    }

    fun fetchLiturgyFromApi(
        baseUrl: String,
        today: String,
        timeZoneId: String,
    ): FetchResult {
        val normalizedBase = resolveApiBaseUrl(baseUrl)
        if (normalizedBase.isEmpty()) return FetchResult.PermanentFailure
        val resolvedTz = LiturgicalCalendarHelper.resolveValidIanaTimeZone(timeZoneId)

        var sawPermanent = false
        var sawTransient = false
        val fetched = mutableMapOf<String, JSONObject>()

        // 1. Try 7-day rolling window endpoint
        try {
            val encodedFrom = URLEncoder.encode(today, "UTF-8")
            val windowUrl = "$normalizedBase/liturgy/window?from=$encodedFrom&days=$WINDOW_DAYS"
            val resp = httpGet(windowUrl, resolvedTz)
            if (resp.statusCode in 200..299) {
                val trimmed = resp.body.trim()
                val arr: JSONArray? = when {
                    trimmed.startsWith("[") -> JSONArray(trimmed)
                    trimmed.startsWith("{") -> JSONObject(trimmed).optJSONArray("items")
                    else -> null
                }
                if (arr != null) {
                    for (i in 0 until arr.length()) {
                        val item = arr.optJSONObject(i) ?: continue
                        val itemDate = item.optNonBlankString("date") ?: continue
                        if (isValidDailyLiturgy(item, itemDate)) {
                            fetched[itemDate] = item
                        }
                    }
                }
            } else if (resp.statusCode == 400 && isInvalidRequestBody(resp.body)) {
                return FetchResult.PermanentFailure
            } else if (resp.statusCode >= 500 || resp.statusCode == 429) {
                sawTransient = true
            }
        } catch (_: Exception) {
            sawTransient = true
        }

        // 2. Fallback to /liturgy/today when window returned nothing valid
        if (fetched.isEmpty()) {
            try {
                val todayUrl = "$normalizedBase/liturgy/today"
                val resp = httpGet(todayUrl, resolvedTz)
                if (resp.statusCode in 200..299) {
                    val obj = JSONObject(resp.body)
                    if (isValidDailyLiturgy(obj, today)) {
                        fetched[today] = obj
                    } else {
                        sawTransient = true
                    }
                } else if (resp.statusCode == 400 && isInvalidRequestBody(resp.body)) {
                    sawPermanent = true
                } else {
                    sawTransient = true
                }
            } catch (_: Exception) {
                sawTransient = true
            }
        }

        return when {
            fetched.isNotEmpty() -> FetchResult.Success(fetched)
            sawPermanent && !sawTransient -> FetchResult.PermanentFailure
            else -> FetchResult.TransientFailure
        }
    }

    fun saveApiBaseUrl(context: Context, rawUrl: String) {
        val resolved = resolveApiBaseUrl(rawUrl)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_API_BASE_URL, resolved)
            .apply()
    }

    fun needsRefresh(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawSnapshot = prefs.getString(KEY_SNAPSHOT, null)
        if (rawSnapshot.isNullOrBlank()) return false
        val deviceTz = LiturgicalCalendarHelper.resolveValidIanaTimeZone(TimeZone.getDefault().id)
        val today = LiturgicalCalendarHelper.todayKey(deviceTz)
        val lastBgSyncDate = prefs.getString(KEY_LAST_BG_SYNC_DATE, null)
        return needsRefreshSnapshot(rawSnapshot, today, lastBgSyncDate)
    }

    fun consumeBackgroundLiturgyCache(context: Context): Map<String, String> {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawCache = prefs.getString(KEY_BG_LITURGY_CACHE, null)
        if (rawCache.isNullOrBlank()) return emptyMap()
        return try {
            val obj = JSONObject(rawCache)
            val out = mutableMapOf<String, String>()
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = obj.optString(k, "")
                if (k.length == 10 && v.isNotBlank()) {
                    out[k] = v
                }
            }
            prefs.edit().remove(KEY_BG_LITURGY_CACHE).apply()
            out
        } catch (_: Exception) {
            prefs.edit().remove(KEY_BG_LITURGY_CACHE).apply()
            emptyMap()
        }
    }

    fun clearBackgroundState(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_LAST_BG_SYNC_DATE)
            .remove(KEY_BG_LITURGY_CACHE)
            .apply()
    }

    fun syncNow(context: Context): SyncOutcome {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawSnapshot = prefs.getString(KEY_SNAPSHOT, null)
        if (rawSnapshot.isNullOrBlank()) return SyncOutcome.SKIPPED

        val apiBaseUrl = if (prefs.contains(KEY_API_BASE_URL)) {
            prefs.getString(KEY_API_BASE_URL, "").orEmpty()
        } else {
            DEFAULT_API_BASE_URL
        }
        val normalizedBase = resolveApiBaseUrl(apiBaseUrl)
        if (normalizedBase.isEmpty()) return SyncOutcome.SKIPPED

        val nowMillis = System.currentTimeMillis()
        val tzId = LiturgicalCalendarHelper.resolveValidIanaTimeZone(TimeZone.getDefault().id)
        val today = LiturgicalCalendarHelper.todayKey(tzId, nowMillis)
        val lastBgSyncDate = prefs.getString(KEY_LAST_BG_SYNC_DATE, null)

        if (!needsRefreshSnapshot(rawSnapshot, today, lastBgSyncDate)) {
            WidgetRefreshManager.updateAllWidgets(context)
            return SyncOutcome.UP_TO_DATE
        }

        return when (val result = fetchLiturgyFromApi(normalizedBase, today, tzId)) {
            is FetchResult.Success -> {
                val merged = mergeLiturgyIntoSnapshot(rawSnapshot, result.byDate, tzId, nowMillis)
                if (merged != null) {
                    val existingCache = try {
                        val raw = prefs.getString(KEY_BG_LITURGY_CACHE, null)
                        if (raw.isNullOrBlank()) JSONObject() else JSONObject(raw)
                    } catch (_: Exception) {
                        JSONObject()
                    }
                    val pruneBefore = LiturgicalCalendarHelper.addDays(today, -1)
                    val prunedCache = JSONObject()
                    val oldKeys = existingCache.keys()
                    while (oldKeys.hasNext()) {
                        val k = oldKeys.next()
                        if (k.length == 10 && k >= pruneBefore) {
                            prunedCache.put(k, existingCache.optString(k, ""))
                        }
                    }
                    for ((dateKey, obj) in result.byDate) {
                        prunedCache.put(dateKey, obj.toString())
                    }
                    prefs.edit()
                        .putString(KEY_SNAPSHOT, merged)
                        .putString(KEY_LAST_BG_SYNC_DATE, today)
                        .putString(KEY_BG_LITURGY_CACHE, prunedCache.toString())
                        .apply()
                }
                WidgetRefreshManager.updateAllWidgets(context)
                SyncOutcome.UPDATED
            }
            FetchResult.TransientFailure -> {
                WidgetRefreshManager.updateAllWidgets(context)
                SyncOutcome.TRANSIENT_FAILURE
            }
            FetchResult.PermanentFailure -> {
                WidgetRefreshManager.updateAllWidgets(context)
                SyncOutcome.PERMANENT_FAILURE
            }
        }
    }
}
