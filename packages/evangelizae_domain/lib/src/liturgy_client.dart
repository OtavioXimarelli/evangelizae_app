/// Daily-liturgy API client with cache honesty — port of the web
/// repository's `src/services/liturgyService.ts`.
///
/// Divergences from the web, documented:
/// - The web's `LITURGY_CLIENT_ONLY` guard (SSR) is meaningless in an app;
///   it is not ported.
/// - The clock and the API base URL are injected (the web reads
///   `NEXT_PUBLIC_API_BASE_URL` and the ambient clock).
/// Everything else — endpoint, query parameters, 12-second timeout, strict
/// response validation, cache-key naming, LIVE/CACHED/EMBEDDED freshness —
/// is identical, because the honesty of these states is a product rule.
// Private fields cannot be named parameters, so the fields are assigned in
// the initializer list on purpose.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'embedded_liturgy.dart';
import 'liturgical_date.dart';
import 'liturgy_dtos.dart';

/// Minimal localStorage-like interface the client persists through. The
/// app layer implements it (Isar-backed). Keeping the string-in/string-out
/// shape is what makes the cache keys a shared data contract with the web.
abstract class KeyValueStore {
  String? getItem(String name);
  void setItem(String name, String value);
  void removeItem(String name);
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
  })  : _apiBaseUrl = apiBaseUrl,
        _store = store,
        _httpClient = httpClient ?? http.Client(),
        _timeout = timeout,
        _now = now ?? DateTime.now;

  static const String cachePrefix = 'evangelizae-liturgy-v3-';
  static const String liturgyPath = '/liturgy/today';
  static const Duration defaultTimeout = Duration(seconds: 12);

  final String Function() _apiBaseUrl;
  final KeyValueStore _store;
  final http.Client _httpClient;
  final Duration _timeout;
  final DateTime Function() _now;

  /// Resolves today's liturgy with the web's exact precedence:
  /// fresh cache (marked CACHED) → API (LIVE) → cache fallback →
  /// dated embedded entries (EMBEDDED) → the original error.
  Future<DailyLiturgy> getDailyLiturgy({bool force = false}) async {
    final date = getDateKeyInTimeZone(_now());
    final embedded = getEmbeddedDailyLiturgy(date);
    DailyLiturgy? cached;
    if (!force) cached = _readCache(date);
    if (cached != null) return cached.asCached();
    try {
      return await _fetchDailyLiturgy(date);
    } catch (error) {
      final fallback = _readCache(date);
      if (fallback != null) return fallback.asCached();
      if (embedded != null) return embedded;
      rethrow;
    }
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
