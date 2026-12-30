/// Daily-liturgy API client with hybrid offline support and cache honesty —
/// port of the web repository's `src/services/liturgyService.ts` extended with:
/// 1. Option 1: Silent rolling multi-day window prefetch (`/liturgy/window`)
///    and stale cache pruning (`evangelizae-liturgy-v3-*`).
/// 2. Option 2: Pluggable bundled offline lectionary pack lookup (`EMBEDDED`),
///    preserving pure-Dart isolation in `evangelizae_domain`.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'embedded_liturgy.dart';
import 'liturgical_date.dart';
import 'liturgy_dtos.dart';
import 'persistence_service.dart' show EnumerableStore;
import 'prayer_state.dart' show jsIsoString;
import 'storage_contract.dart' show StorageKeys;

/// Minimal localStorage-like interface the client persists through. The
/// app layer implements it (Isar-backed). Keeping the string-in/string-out
/// shape is what makes the cache keys a shared data contract with the web.
abstract class KeyValueStore {
  String? getItem(String name);
  void setItem(String name, String value);
  void removeItem(String name);
}

/// Optional callback injected by the mobile app to resolve a bundled offline
/// liturgy pack entry (`assets/liturgy/offline_liturgy_pack.json`) by ISO date.
typedef OfflineLiturgyLookup = FutureOr<DailyLiturgy?> Function(String date);

/// Optional callback providing the device's IANA time zone (e.g.
/// `America/Sao_Paulo`). Invalid values fall back to [kLiturgicalTimeZone].
typedef TimeZoneProvider = FutureOr<String?> Function();

/// Optional callback providing the app's current locale tag (e.g. `pt-BR`).
typedef LocaleProvider = String? Function();

/// Normalizes a locale tag for the `Accept-Language` header. Until the API
/// supports additional locales, always returns `pt-BR` so raw OS locales such
/// as `pt` or `en-US` never trigger `400 INVALID_REQUEST`.
String normalizeLiturgyLocale(String? raw) {
  final normalized = raw?.replaceAll('_', '-').trim() ?? '';
  if (normalized == LiturgyClient.defaultLocale) {
    return LiturgyClient.defaultLocale;
  }
  return LiturgyClient.defaultLocale;
}

/// Metadata persisted under [StorageKeys.liturgySyncMeta] tracking when the
/// 7-day rolling liturgy cache was last synchronized.
class LiturgySyncMeta {
  const LiturgySyncMeta({
    required this.lastSyncAt,
    required this.syncedDays,
  });

  final String? lastSyncAt;
  final int syncedDays;

  static const empty = LiturgySyncMeta(lastSyncAt: null, syncedDays: 0);
}

class LiturgyException implements Exception {
  const LiturgyException(
    this.code, {
    this.statusCode,
    this.apiCode,
    this.message,
  });

  /// Stable error code: structured API code (`INVALID_REQUEST`,
  /// `LITURGY_UNAVAILABLE`, `STORAGE_UNAVAILABLE`) when returned by the
  /// backend, otherwise `LITURGY_API_<status>`, `LITURGY_RESPONSE_INVALID`,
  /// `LITURGY_API_TIMEOUT`, or `LITURGY_API_URL_MISSING`.
  final String code;
  final int? statusCode;
  final String? apiCode;
  final String? message;

  bool get isInvalidRequest => apiCode == 'INVALID_REQUEST' || code == 'INVALID_REQUEST';
  bool get isLiturgyUnavailable =>
      apiCode == 'LITURGY_UNAVAILABLE' || code == 'LITURGY_UNAVAILABLE';
  bool get isStorageUnavailable =>
      apiCode == 'STORAGE_UNAVAILABLE' || code == 'STORAGE_UNAVAILABLE';

  @override
  String toString() => statusCode != null
      ? 'LiturgyException($code, status=$statusCode, apiCode=$apiCode, message=$message)'
      : 'LiturgyException($code)';
}

class LiturgyClient {
  LiturgyClient({
    required String Function() apiBaseUrl,
    required KeyValueStore store,
    http.Client? httpClient,
    Duration timeout = defaultTimeout,
    DateTime Function()? now,
    OfflineLiturgyLookup? offlinePackLookup,
    TimeZoneProvider? timeZoneProvider,
    LocaleProvider? localeProvider,
  })  : _apiBaseUrl = apiBaseUrl,
        _store = store,
        _httpClient = httpClient ?? http.Client(),
        _timeout = timeout,
        _now = now ?? DateTime.now,
        _offlinePackLookup = offlinePackLookup,
        _timeZoneProvider = timeZoneProvider,
        _localeProvider = localeProvider;

  static const String cachePrefix = 'evangelizae-liturgy-v3-';
  static const String liturgyPath = '/liturgy/today';
  static const String liturgyWindowPath = '/liturgy/window';
  static const String defaultLocale = 'pt-BR';
  static const Duration defaultTimeout = Duration(seconds: 15);
  static const int weeklyWindowDays = 7;
  static const int defaultKeepPastDays = 7;

  final String Function() _apiBaseUrl;
  final KeyValueStore _store;
  final http.Client _httpClient;
  final Duration _timeout;
  final DateTime Function() _now;
  final OfflineLiturgyLookup? _offlinePackLookup;
  final TimeZoneProvider? _timeZoneProvider;
  final LocaleProvider? _localeProvider;
  String _lastResolvedTimeZone = kLiturgicalTimeZone;

  /// Resolves the active IANA time zone from [_timeZoneProvider], falling back
  /// to [kLiturgicalTimeZone] if unavailable or invalid.
  Future<String> resolveTimeZone() async {
    String? candidate;
    if (_timeZoneProvider != null) {
      try {
        candidate = await _timeZoneProvider();
      } catch (_) {
        candidate = null;
      }
    }
    final resolved = resolveValidIanaTimeZone(candidate);
    _lastResolvedTimeZone = resolved;
    return resolved;
  }

  Map<String, String> _requestHeaders(String timeZone) => <String, String>{
        'X-Timezone': timeZone,
        'Accept-Language': normalizeLiturgyLocale(_localeProvider?.call()),
        'Accept': 'application/json',
      };

  LiturgyException _apiExceptionFromResponse(http.Response response) {
    String? apiCode;
    String? message;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final rawCode = decoded['code'];
        if (rawCode is String && rawCode.trim().isNotEmpty) {
          apiCode = rawCode.trim();
        }
        final rawMessage = decoded['message'];
        if (rawMessage is String && rawMessage.trim().isNotEmpty) {
          message = rawMessage.trim();
        }
      }
    } catch (_) {
      // Non-JSON or empty error body — keep fallback LITURGY_API_<status>.
    }
    return LiturgyException(
      apiCode ?? 'LITURGY_API_${response.statusCode}',
      statusCode: response.statusCode,
      apiCode: apiCode,
      message: message,
    );
  }

  /// Resolves today's liturgy with honest freshness precedence:
  /// fresh cache (marked CACHED) → API (LIVE) → cache fallback (CACHED) →
  /// bundled offline pack / embedded entries (EMBEDDED) → the original error.
  ///
  /// When the backend explicitly responds with `400 INVALID_REQUEST` or
  /// `503 LITURGY_UNAVAILABLE`, the exception is always rethrown rather than
  /// substituting cached or embedded content.
  Future<DailyLiturgy> getDailyLiturgy({bool force = false}) async {
    final timeZone = await resolveTimeZone();
    final date = getDateKeyInTimeZone(_now(), timeZone: timeZone);
    DailyLiturgy? cached;
    if (!force) cached = _readCache(date);
    if (cached != null) return cached.asCached();
    try {
      return await _fetchDailyLiturgy(date, timeZone);
    } catch (error) {
      if (error is LiturgyException &&
          (error.isInvalidRequest || error.isLiturgyUnavailable)) {
        rethrow;
      }
      final fallback = _readCache(date);
      if (fallback != null) return fallback.asCached();
      if (_offlinePackLookup != null) {
        final fromPack = await _offlinePackLookup(date);
        if (fromPack != null) return fromPack;
      }
      final embedded = getEmbeddedDailyLiturgy(date);
      if (embedded != null) return embedded;
      rethrow;
    }
  }

  /// Option 1 — Quietly prefetches and caches the upcoming [days] window from
  /// `/liturgy/window` whenever online. Silently returns `0` if offline or if
  /// the server has not enabled the rolling window endpoint yet (`404`).
  Future<int> prefetchUpcomingDays({int days = weeklyWindowDays}) async {
    final result = await _prefetchUpcomingDaysInternal(days: days);
    return result.written;
  }

  Future<({int written, bool invalidRequest})> _prefetchUpcomingDaysInternal({
    int days = weeklyWindowDays,
    String? timeZone,
  }) async {
    if (days <= 0) return (written: 0, invalidRequest: false);
    final baseUrl = _apiBaseUrl().trim();
    if (baseUrl.isEmpty) return (written: 0, invalidRequest: false);
    final resolvedTz = timeZone ?? await resolveTimeZone();
    final fromDate = getDateKeyInTimeZone(_now(), timeZone: resolvedTz);
    final url = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$liturgyWindowPath').replace(
      queryParameters: {
        'from': fromDate,
        'days': '$days',
      },
    );
    try {
      final response = await _httpClient
          .get(url, headers: _requestHeaders(resolvedTz))
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final exception = _apiExceptionFromResponse(response);
        return (written: 0, invalidRequest: exception.isInvalidRequest);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final rawItems = switch (decoded) {
        final List<Object?> list => list,
        {'items': final List<Object?> list} => list,
        _ => const <Object?>[],
      };
      var written = 0;
      for (final raw in rawItems) {
        if (raw is Map && raw['date'] is String) {
          final itemDate = raw['date'] as String;
          if (isDailyLiturgy(raw, itemDate)) {
            _writeCache(dailyLiturgyFromJson(raw));
            written += 1;
          }
        }
      }
      return (written: written, invalidRequest: false);
    } catch (_) {
      return (written: 0, invalidRequest: false);
    }
  }

  /// Removes cached liturgy entries older than [keepPastDays] before today in
  /// [timeZone] (or the last resolved device IANA zone) so local storage
  /// stays bounded.
  int pruneStaleCache(
    EnumerableStore enumerable, {
    int keepPastDays = defaultKeepPastDays,
    String? timeZone,
  }) {
    final tz = timeZone != null ? resolveValidIanaTimeZone(timeZone) : _lastResolvedTimeZone;
    final todayCal = getCalendarDateInTimeZone(_now(), timeZone: tz);
    final cutoff = todayCal.subtract(Duration(days: keepPastDays));
    final cutoffKey =
        '${cutoff.year.toString().padLeft(4, '0')}-${cutoff.month.toString().padLeft(2, '0')}-${cutoff.day.toString().padLeft(2, '0')}';

    final staleKeys = <String>[];
    for (final key in enumerable.keys()) {
      if (!key.startsWith(cachePrefix)) continue;
      final datePart = key.substring(cachePrefix.length);
      if (datePart.length == 10 && datePart.compareTo(cutoffKey) < 0) {
        staleKeys.add(key);
      }
    }
    for (final key in staleKeys) {
      enumerable.removeItem(key);
    }
    return staleKeys.length;
  }

  /// Counts how many dates from today onward have validated liturgy entries
  /// cached locally in [enumerable].
  int countUpcomingCachedDays(EnumerableStore enumerable, {String? timeZone}) {
    final tz = timeZone != null ? resolveValidIanaTimeZone(timeZone) : _lastResolvedTimeZone;
    final todayKey = getDateKeyInTimeZone(_now(), timeZone: tz);
    var count = 0;
    for (final key in enumerable.keys()) {
      if (!key.startsWith(cachePrefix)) continue;
      final datePart = key.substring(cachePrefix.length);
      if (datePart.length == 10 && datePart.compareTo(todayKey) >= 0) {
        if (_readCache(datePart) != null) {
          count += 1;
        }
      }
    }
    return count;
  }

  /// Resolves an offline daily liturgy without network access:
  /// validated per-date cache → injected offline pack → built-in embedded
  /// entries → null.
  Future<DailyLiturgy?> getOfflineDailyLiturgy(String date) async {
    final cached = _readCache(date);
    if (cached != null) return cached;
    if (_offlinePackLookup != null) {
      final fromPack = await _offlinePackLookup(date);
      if (fromPack != null) return fromPack;
    }
    return getEmbeddedDailyLiturgy(date);
  }

  /// Synchronous variant of [getOfflineDailyLiturgy] when no async pack
  /// lookup is needed.
  DailyLiturgy? getOfflineDailyLiturgySync(String date) {
    final cached = _readCache(date);
    if (cached != null) return cached;
    return getEmbeddedDailyLiturgy(date);
  }

  /// Alias.
  Future<DailyLiturgy?> resolveOfflineDailyLiturgy(String date) =>
      getOfflineDailyLiturgy(date);

  /// Reads the persisted 7-day rolling liturgy sync metadata from [_store].
  LiturgySyncMeta readSyncMeta() {
    try {
      final raw = _store.getItem(StorageKeys.liturgySyncMeta);
      if (raw == null) return LiturgySyncMeta.empty;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return LiturgySyncMeta.empty;
      final lastSyncAt = decoded['lastSyncAt'] is String ? decoded['lastSyncAt'] as String : null;
      final syncedDays = decoded['syncedDays'] is int ? decoded['syncedDays'] as int : 0;
      return LiturgySyncMeta(lastSyncAt: lastSyncAt, syncedDays: syncedDays);
    } catch (_) {
      return LiturgySyncMeta.empty;
    }
  }

  void _writeSyncMeta(LiturgySyncMeta meta) {
    try {
      _store.setItem(
        StorageKeys.liturgySyncMeta,
        jsonEncode({
          'lastSyncAt': meta.lastSyncAt,
          'syncedDays': meta.syncedDays,
        }),
      );
    } catch (_) {
      return;
    }
  }

  /// Counts how many days in `[today .. today + windowDays - 1]` (in
  /// [timeZone], or the last resolved device IANA zone) have a validated
  /// liturgy entry cached in [_store].
  int countCachedInWindow({int windowDays = weeklyWindowDays, String? timeZone}) {
    if (windowDays <= 0) return 0;
    final tz = timeZone != null ? resolveValidIanaTimeZone(timeZone) : _lastResolvedTimeZone;
    final todayCal = getCalendarDateInTimeZone(_now(), timeZone: tz);
    var count = 0;
    for (var offset = 0; offset < windowDays; offset += 1) {
      final dateKey = getDateKeyFromLocalDate(todayCal.add(Duration(days: offset)));
      if (_readCache(dateKey) != null) {
        count += 1;
      }
    }
    return count;
  }

  /// Returns `true` when the 7-day rolling liturgy cache is due for a sync:
  /// - never synced or invalid `lastSyncAt`,
  /// - `>= windowDays` calendar days have elapsed in [timeZone], or
  /// - today's reading is missing from cache.
  bool shouldSyncWeeklyWindow({int windowDays = weeklyWindowDays, String? timeZone}) {
    final meta = readSyncMeta();
    if (meta.lastSyncAt == null) return true;
    final lastSyncInstant = DateTime.tryParse(meta.lastSyncAt!);
    if (lastSyncInstant == null) return true;
    final tz = timeZone != null ? resolveValidIanaTimeZone(timeZone) : _lastResolvedTimeZone;
    final todayKey = getLocalDateKey(_now(), timeZone: tz);
    final daysSinceSync = calendarDayDifference(
      getLocalDateKey(lastSyncInstant, timeZone: tz),
      todayKey,
    );
    if (daysSinceSync >= windowDays) return true;
    if (_readCache(todayKey) == null) return true;
    return false;
  }

  /// Fetches and caches the upcoming [days] window from `/liturgy/window`,
  /// falling back to `/liturgy/today` when the window endpoint is unavailable
  /// (e.g. `404`). Never falls back when `/liturgy/window` responds with
  /// `400 INVALID_REQUEST`. Updates [StorageKeys.liturgySyncMeta] only when at
  /// least one day is stored; if offline or failing, leaves existing metadata
  /// untouched.
  Future<int> syncWeeklyWindow({int days = weeklyWindowDays}) async {
    final timeZone = await resolveTimeZone();
    final prefetchResult = await _prefetchUpcomingDaysInternal(
      days: days,
      timeZone: timeZone,
    );
    var written = prefetchResult.written;
    if (written == 0 && !prefetchResult.invalidRequest) {
      try {
        await _fetchDailyLiturgy(
          getDateKeyInTimeZone(_now(), timeZone: timeZone),
          timeZone,
        );
        written = 1;
      } catch (_) {
        written = 0;
      }
    }
    if (written > 0) {
      _writeSyncMeta(
        LiturgySyncMeta(
          lastSyncAt: jsIsoString(_now()),
          syncedDays: written,
        ),
      );
    }
    return written;
  }

  /// Removes today's cached entry, forcing the next request to hit the API.
  void clearLiturgyCache({String? timeZone}) {
    final tz = timeZone != null ? resolveValidIanaTimeZone(timeZone) : _lastResolvedTimeZone;
    _store.removeItem(_cacheKey(getDateKeyInTimeZone(_now(), timeZone: tz)));
  }

  /// Validates and ingests background-fetched liturgy JSON payloads keyed by
  /// `YYYY-MM-DD` into the local store. Updates [StorageKeys.liturgySyncMeta]
  /// when at least one valid entry is stored and existing metadata is missing
  /// or older than today. Returns the number of valid entries ingested.
  int ingestCachedPayloads(Map<String, String> rawByDate) {
    if (rawByDate.isEmpty) return 0;
    var ingested = 0;
    for (final entry in rawByDate.entries) {
      final dateKey = entry.key.trim();
      if (dateKey.length != 10) continue;
      try {
        final decoded = jsonDecode(entry.value);
        if (isDailyLiturgy(decoded, dateKey)) {
          _writeCache(dailyLiturgyFromJson(decoded));
          ingested += 1;
        }
      } catch (_) {
        // Ignore malformed background entries without poisoning cache.
      }
    }
    if (ingested > 0) {
      final meta = readSyncMeta();
      final todayKey = getLocalDateKey(_now(), timeZone: _lastResolvedTimeZone);
      final lastSyncInstant =
          meta.lastSyncAt == null ? null : DateTime.tryParse(meta.lastSyncAt!);
      final isOlderThanToday = lastSyncInstant == null ||
          calendarDayDifference(
                getLocalDateKey(lastSyncInstant, timeZone: _lastResolvedTimeZone),
                todayKey,
              ) >
              0;
      if (isOlderThanToday) {
        _writeSyncMeta(
          LiturgySyncMeta(
            lastSyncAt: jsIsoString(_now()),
            syncedDays: countCachedInWindow(),
          ),
        );
      }
    }
    return ingested;
  }

  Future<DailyLiturgy> _fetchDailyLiturgy(String date, String timeZone) async {
    final baseUrl = _apiBaseUrl().trim();
    if (baseUrl.isEmpty) throw const LiturgyException('LITURGY_API_URL_MISSING');
    final url = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$liturgyPath');
    final response = await _httpClient
        .get(url, headers: _requestHeaders(timeZone))
        .timeout(_timeout, onTimeout: () => throw const LiturgyException('LITURGY_API_TIMEOUT'));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiExceptionFromResponse(response);
    }
    final Object? value;
    try {
      value = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const LiturgyException('LITURGY_RESPONSE_INVALID');
    }
    if (!isDailyLiturgy(value, date)) throw const LiturgyException('LITURGY_RESPONSE_INVALID');
    final liturgy = dailyLiturgyFromJson(value);
    _writeCache(liturgy);
    return liturgy;
  }

  String _cacheKey(String date) => '$cachePrefix$date';

  DailyLiturgy? _readCache(String date) {
    try {
      final raw = _store.getItem(_cacheKey(date));
      if (raw == null) return null;
      final value = jsonDecode(raw);
      if (!isDailyLiturgy(value, date)) return null;
      return dailyLiturgyFromJson(value);
    } catch (_) {
      return null;
    }
  }

  void _writeCache(DailyLiturgy liturgy) {
    try {
      _store.setItem(_cacheKey(liturgy.date), jsonEncode(liturgy.toJson()));
    } catch (_) {
      return;
    }
  }
}
