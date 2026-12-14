/// Holds a single pending deep link until onboarding completes.
class DeepLinkCoordinator {
  static const allowedHosts = {'pray', 'sanctuary', 'liturgy', 'intentions'};

  String? _pending;

  String? get pending => _pending;

  /// Returns the normalized route host if valid, otherwise null (fallback to sanctuary).
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'evangelizae') return null;
    if (uri.query.isNotEmpty || uri.fragment.isNotEmpty) return 'sanctuary';
    final host = uri.host;
    if (allowedHosts.contains(host)) return host;
    return 'sanctuary';
  }

  void hold(String route) => _pending ??= route;

  String? consume() {
    final r = _pending;
    _pending = null;
    return r;
  }
}