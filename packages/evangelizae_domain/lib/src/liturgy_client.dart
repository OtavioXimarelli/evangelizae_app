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
  const LiturgyException(this.code);

  /// Stable error code, identical to the web: `LITURGY_API_<status>`,
  /// `LITURGY_RESPONSE_INVALID`, `LITURGY_API_TIMEOUT`,
  /// `LITURGY_API_URL_MISSING`.
  final String code;

  @override
  String toString() => 'LiturgyException($code)';
}

class LiturgyClient {
  LiturgyClient({
    required String Function() apiBaseUrl,
    required KeyValueStore store,
    http.Client? httpClient,
    Duration timeout = defaultTimeout,
    DateTime Function()? now,
    OfflineLiturgyLookup? offlinePackLookup,
  })  : _apiBaseUrl = apiBaseUrl,
        _store = store,
        _httpClient = httpClient ?? http.Client(),
        _timeout = timeout,
        _now = now ?? DateTime.now,
        _offlinePackLookup = offlinePackLookup;

  static const String cachePrefix = 'evangelizae-liturgy-v3-';
  static const String liturgyPath = '/liturgy/today';
  static const String liturgyWindowPath = '/liturgy/window';
  static const Duration defaultTimeout = Duration(seconds: 12);
  static const int weeklyWindowDays = 7;
  static const int defaultKeepPastDays = 7;

  final String Function() _apiBaseUrl;
  final KeyValueStore _store;
  final http.Client _httpClient;
  final Duration _timeout;
  final DateTime Function() _now;
  final OfflineLiturgyLookup? _offlinePackLookup;

  /// Resolves today's liturgy with honest freshness precedence:
  /// fresh cache (marked CACHED) → API (LIVE) → cache fallback (CACHED) →
  /// bundled offline pack / embedded entries (EMBEDDED) → the original error.
  Future<DailyLiturgy> getDailyLiturgy({bool force = false}) async {
    final date = getDateKeyInTimeZone(_now());
    DailyLiturgy? cached;
    if (!force) cached = _readCache(date);
    if (cached != null) return cached.asCached();
    try {
      return await _fetchDailyLiturgy(date);
    } catch (_) {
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
    if (days <= 0) return 0;
    final baseUrl = _apiBaseUrl().trim();
    if (baseUrl.isEmpty) return 0;
    final fromDate = getDateKeyInTimeZone(_now());
    final url = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$liturgyWindowPath').replace(
      queryParameters: {
        'from': fromDate,
        'days': '$days',
        'timezone': kLiturgicalTimeZone,
        'locale': 'pt-BR',
      },
    );
    try {
      final response = await _httpClient.get(url).timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return 0;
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
      return written;
    } catch (_) {
      return 0;
    }
  }

  /// Removes cached liturgy entries older than [keepPastDays] before today in
  /// `America/Sao_Paulo` so local device storage stays bounded.
  int pruneStaleCache(EnumerableStore enumerable, {int keepPastDays = defaultKeepPastDays}) {
    final todayCal = getCalendarDateInTimeZone(_now());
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
  int countUpcomingCachedDays(EnumerableStore enumerable) {
    final todayKey = getDateKeyInTimeZone(_now());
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
  /// `America/Sao_Paulo`) have a validated liturgy entry cached in [_store].
  int countCachedInWindow({int windowDays = weeklyWindowDays}) {
    if (windowDays <= 0) return 0;
    final todayCal = getCalendarDateInTimeZone(_now());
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
  /// - `>= windowDays` calendar days have elapsed in `America/Sao_Paulo`, or
  /// - today's reading is missing from cache.
  bool shouldSyncWeeklyWindow({int windowDays = weeklyWindowDays}) {
    final meta = readSyncMeta();
    if (meta.lastSyncAt == null) return true;
    final lastSyncInstant = DateTime.tryParse(meta.lastSyncAt!);
    if (lastSyncInstant == null) return true;
    final todayKey = getLocalDateKey(_now());
    final daysSinceSync = calendarDayDifference(
      getLocalDateKey(lastSyncInstant),
      todayKey,
    );
    if (daysSinceSync >= windowDays) return true;
    if (_readCache(todayKey) == null) return true;
    return false;
  }

  /// Fetches and caches the upcoming [days] window from `/liturgy/window`,
  /// falling back to `/liturgy/today` when the window endpoint is unavailable
  /// (e.g. `404`). Updates [StorageKeys.liturgySyncMeta] only when at least one
  /// day is stored; if offline or failing, leaves existing metadata untouched.
  Future<int> syncWeeklyWindow({int days = weeklyWindowDays}) async {
    var written = await prefetchUpcomingDays(days: days);
    if (written == 0) {
      try {
        await _fetchDailyLiturgy(getDateKeyInTimeZone(_now()));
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
  void clearLiturgyCache() {
    _store.removeItem(_cacheKey(getDateKeyInTimeZone(_now())));
  }

  Future<DailyLiturgy> _fetchDailyLiturgy(String date) async {
    final baseUrl = _apiBaseUrl().trim();
    if (baseUrl.isEmpty) throw const LiturgyException('LITURGY_API_URL_MISSING');
    final url = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$liturgyPath').replace(
      queryParameters: {'timezone': kLiturgicalTimeZone, 'locale': 'pt-BR'},
    );
    final response = await _httpClient
        .get(url)
        .timeout(_timeout, onTimeout: () => throw const LiturgyException('LITURGY_API_TIMEOUT'));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LiturgyException('LITURGY_API_${response.statusCode}');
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
