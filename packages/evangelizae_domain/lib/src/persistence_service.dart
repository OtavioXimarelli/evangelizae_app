/// Typed persistence over the storage contract — the app-side equivalent of
/// the web's zustand `persist` middleware plus the Settings export/delete
/// actions.
///
/// Behavior mirrored from zustand `persist`:
/// - a missing or unparseable entry hydrates to the initial state (the
///   store never fails to open);
/// - an entry persisted under an older version is migrated on load and
///   immediately written back under the current version.
///
/// Documented divergence: the JSON export shape below is the app's own
/// (`format: evangelizae-export`, one entry per persisted contract key,
/// values decoded). Reconcile with the web export before release.
// Private fields cannot be named parameters, so the fields are assigned in
// the initializer list on purpose.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:convert';

import 'intentions_book.dart';
import 'liturgy_client.dart';
import 'mobile_ux.dart';
import 'preferences.dart';
import 'prayer_state.dart';
import 'storage_contract.dart';

/// A [KeyValueStore] that can also enumerate and bulk-remove keys — what
/// export and total deletion need. Isar backs it on device; [MemoryStore]
/// backs it in tests.
abstract class EnumerableStore implements KeyValueStore {
  /// Every key currently persisted.
  Iterable<String> keys();

  /// Removes every entry whose key starts with [prefix].
  void removeByPrefix(String prefix);
}

/// In-memory [EnumerableStore] for tests and previews.
class MemoryStore implements EnumerableStore {
  MemoryStore([Map<String, String>? initial]) : _entries = {...?initial};

  final Map<String, String> _entries;

  @override
  String? getItem(String name) => _entries[name];

  @override
  void setItem(String name, String value) => _entries[name] = value;

  @override
  void removeItem(String name) => _entries.remove(name);

  @override
  Iterable<String> keys() => List.unmodifiable(_entries.keys);

  @override
  void removeByPrefix(String prefix) => _entries.removeWhere((key, _) => key.startsWith(prefix));
}

class PersistenceService {
  PersistenceService({required EnumerableStore store, DateTime Function()? now})
      : _store = store,
        _now = now ?? DateTime.now;

  /// Every Evangelizae key starts with this prefix; deletion and export
  /// operate on exactly this set (web semantics: "all `evangelizae-*`").
  static const String appKeyPrefix = 'evangelizae-';

  static const String exportFormat = 'evangelizae-export';
  static const int exportVersion = 1;

  final EnumerableStore _store;
  final DateTime Function() _now;

  EnumerableStore get store => _store;

  // -- Prayer session ------------------------------------------------------

  PrayerSessionState loadPrayerSession() {
    final raw = _readJson(StorageKeys.prayerSession);
    final state = prayerSessionFromEnvelope(raw, _now());
    if (_needsWriteBack(raw, StorageKeys.prayerSessionVersion)) savePrayerSession(state);
    return state;
  }

  void savePrayerSession(PrayerSessionState state) => _writeEnvelope(
        StorageKeys.prayerSession,
        prayerSessionToJson(state),
        StorageKeys.prayerSessionVersion,
      );

  // -- Preferences ---------------------------------------------------------

  Preferences loadPreferences() {
    final raw = _readJson(StorageKeys.preferences);
    final preferences = preferencesFromEnvelope(raw);
    if (_needsWriteBack(raw, StorageKeys.preferencesVersion)) savePreferences(preferences);
    return preferences;
  }

  void savePreferences(Preferences preferences) => _writeEnvelope(
        StorageKeys.preferences,
        preferencesToJson(preferences),
        StorageKeys.preferencesVersion,
      );

  // -- Mobile UX -----------------------------------------------------------

  MobileUxPreferences loadMobileUx() {
    final raw = _readJson(StorageKeys.mobileUx);
    final ux = mobileUxFromEnvelope(raw);
    if (_needsWriteBack(raw, StorageKeys.mobileUxVersion)) saveMobileUx(ux);
    return ux;
  }

  void saveMobileUx(MobileUxPreferences ux) => _writeEnvelope(
        StorageKeys.mobileUx,
        mobileUxToJson(ux),
        StorageKeys.mobileUxVersion,
      );

  // -- Intentions book ------------------------------------------------------
  IntentionsBookState loadIntentionsBook() {
    final raw = _readJson(StorageKeys.intentionsBook);
    try {
      final state = intentionsBookFromEnvelope(raw);
      if (_needsWriteBack(raw, StorageKeys.intentionsBookVersion)) saveIntentionsBook(state);
      return state;
    } catch (_) {
      // Lenient local recovery: keep valid entries, do not crash or wipe.
      return recoverIntentionsBook(raw);
    }
  }

  void saveIntentionsBook(IntentionsBookState state) => _writeEnvelope(
        StorageKeys.intentionsBook,
        intentionsBookToJson(state),
        StorageKeys.intentionsBookVersion,
      );

  // -- Data ownership ------------------------------------------------------

  /// Everything Evangelizae keeps on this device, keyed by contract key.
  Map<String, Object?> exportData() {
    final keys = _store.keys().where((key) => key.startsWith(appKeyPrefix)).toList()..sort();
    return <String, Object?>{
      'format': exportFormat,
      'version': exportVersion,
      'exportedAt': jsIsoString(_now()),
      'data': <String, Object?>{
        for (final key in keys) key: _readJson(key) ?? _store.getItem(key),
      },
    };
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert(exportData());

  /// Restores a backup produced by [exportJson]: every `evangelizae-*`
  /// entry in the payload is validated against the export schema and
  /// written back to the store. Returns how many entries were restored.
  ///
  /// Throws [FormatException] when the payload is not a genuine Evangelizae
  /// export, so a random or truncated `.json` file is rejected honestly
  /// instead of corrupting local state.
  int importJson(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const FormatException('not a JSON document');
    }
    if (decoded is! Map) throw const FormatException('not a JSON object');
    if (decoded['format'] != exportFormat) {
      throw const FormatException('format is not "$exportFormat"');
    }
    final version = decoded['version'];
    if (version is! int || version < 1 || version > exportVersion) {
      throw const FormatException('unsupported export version');
    }
    final data = decoded['data'];
    if (data is! Map) throw const FormatException('missing export data');

    // Preflight known value schemas before writing any entries, so a
    // malformed payload cannot produce a partial restore.
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is! String || !key.startsWith(appKeyPrefix)) continue;
      final value = entry.value;
      if (value == null) continue;
      if (!_isValidPersistedValue(key, value)) {
        throw const FormatException('invalid persisted value schema');
      }
    }

    var restored = 0;
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is! String || !key.startsWith(appKeyPrefix)) continue;
      final value = entry.value;
      if (value == null) continue;
      _store.setItem(key, value is String ? value : jsonEncode(value));
      restored += 1;
    }
    return restored;
  }

  /// Complete deletion of all local Evangelizae data.
  void deleteAll() => _store.removeByPrefix(appKeyPrefix);

  // -- Internals -----------------------------------------------------------

  Object? _readJson(String key) {
    final raw = _store.getItem(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  /// A valid envelope persisted under an older (or missing) version is
  /// rewritten after migration, as zustand does after hydration.
  bool _needsWriteBack(Object? raw, int currentVersion) {
    final envelope = PersistEnvelope.fromJson(raw);
    return envelope != null && envelope.version != currentVersion;
  }

  void _writeEnvelope(String key, Map<String, Object?> state, int version) {
    _store.setItem(key, jsonEncode(PersistEnvelope(state: state, version: version).toJson()));
  }

  bool _isValidPersistedValue(String key, Object? value) {
    try {
      if (key == StorageKeys.intentionsBook) {
        intentionsBookFromEnvelope(value);
        return true;
      }
      if (key == StorageKeys.mobileUx) {
        mobileUxFromEnvelope(value);
        return true;
      }
      if (key == StorageKeys.preferences) {
        preferencesFromEnvelope(value);
        return true;
      }
      if (key == StorageKeys.prayerSession) {
        prayerSessionFromEnvelope(value, _now());
        return true;
      }
    } catch (_) {
      return false;
    }
    return true;
  }
}
