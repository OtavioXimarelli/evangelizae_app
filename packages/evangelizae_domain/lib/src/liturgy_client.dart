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
  Future<int> prefetchUpcomingDays({int days = 14}) async {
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
  int pruneStaleCache(EnumerableStore enumerable, {int keepPastDays = 30}) {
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
