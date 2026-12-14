import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Best-effort native snapshot sync. Never blocks prayer.
Future<void> syncHomeWidgetSnapshot(WidgetRef ref, String json) async {
  try {
    await ref.read(mobileUxPlatformProvider).syncHomeWidgetSnapshot(json);
  } catch (_) {
    // ignore
  }
}

Future<void> clearHomeWidgetSnapshot(WidgetRef ref) async {
  try {
    await ref.read(mobileUxPlatformProvider).clearHomeWidgetSnapshot();
  } catch (_) {
    // ignore
  }
}

/// Coalesces native snapshot writes: dedupes identical payloads and debounces
/// progress-only changes (RF-07). Deletion remains awaited separately.
class HomeWidgetSyncCoordinator {
  HomeWidgetSyncCoordinator(this._ref, this._buildJson);

  final WidgetRef _ref;
  final Future<String> Function() _buildJson;

  String? _lastPayload;
  Timer? _debounce;
  bool _disposed = false;

  void requestSync({bool immediate = false}) {
    if (_disposed) return;
    if (immediate) {
      _debounce?.cancel();
      _flush();
    } else {
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 1), _flush);
    }
  }

  Future<void> _flush() async {
    if (_disposed) return;
    try {
      final payload = await _buildJson();
      if (_disposed) return;
      final comparable = _stripGeneratedAt(payload);
      if (comparable == _lastPayload) return;
      _lastPayload = comparable;
      await syncHomeWidgetSnapshot(_ref, payload);
    } catch (_) {
      // best-effort
    }
  }

  String _stripGeneratedAt(String json) {
    // Remove the volatile generatedAt timestamp so dedupe reflects visible data.
    return json.replaceAll(RegExp(r'"generatedAt"\s*:\s*"[^"]*"'), '"generatedAt":""');
  }

  /// Forces the latest snapshot to be sent now (used after restore).
  void flush() => requestSync(immediate: true);

  void dispose() {
    _disposed = true;
    _debounce?.cancel();
  }
}