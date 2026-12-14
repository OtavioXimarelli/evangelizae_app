import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';

/// Lazy-loaded bundled offline liturgy pack (`assets/liturgy/offline_liturgy_pack.json`).
/// Pairs with [LiturgyClient]'s rolling window sync so the app serves:
/// `CACHED` (synced API) → `LIVE` (API) → `EMBEDDED` (bundled offline pack).
class OfflineLiturgyPack {
  OfflineLiturgyPack({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/liturgy/offline_liturgy_pack.json';

  final AssetBundle _bundle;
  Map<String, Object?>? _entries;
  String _coverageLabel = '2026–2027';
  bool _loaded = false;

  String get coverageLabel => _coverageLabel;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await _bundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        if (decoded['coverageLabel'] is String) {
          _coverageLabel = decoded['coverageLabel'] as String;
        }
        if (decoded['entries'] is Map) {
          _entries = Map<String, Object?>.from(decoded['entries'] as Map);
        }
      }
    } catch (_) {
      _entries = const <String, Object?>{};
    }
  }

  Future<DailyLiturgy?> lookup(String date) async {
    await ensureLoaded();
    final map = _entries;
    if (map != null && map.containsKey(date)) {
      final raw = map[date];
      if (isEmbeddedDailyLiturgy(raw, date) || isDailyLiturgy(raw, date)) {
        return dailyLiturgyFromJson(raw);
      }
    }
    return getEmbeddedDailyLiturgy(date);
  }
}
