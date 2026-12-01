/// The persisted storage contract shared with the web app — port of the
/// zustand `persist` configuration in the web repository's
/// `src/store/usePrayerStore.ts` and `src/store/usePreferencesStore.ts`
/// plus the liturgy cache prefix from `src/services/liturgyService.ts`.
///
/// **This is a public data contract.** Key names, envelope shape, and
/// migration versions must stay web-compatible or the divergence must be
/// documented here explicitly — never drift silently.
///
/// Documented divergences:
/// - The web's `evangelizae_onboarded` cookie is a browser routing aid;
///   the app decides onboarding from `preferences.onboardedAt` alone, so
///   the cookie is not ported.
/// - The web's multi-tab `createReconciledPreferenceStorage` merge layer
///   is a browser concern (two tabs racing on one store); a mobile app
///   has a single writer, so it is not ported. Single-field updates
///    otherwise behave identically.
library;

import 'liturgical_date.dart';
import 'prayer_state.dart';
import 'rosary_engine.dart';

class StorageKeys {
  const StorageKeys._();

  /// Zustand-persisted prayer session (`usePrayerStore`), envelope
  /// `{state: {...}, version: 3}`.
  static const String prayerSession = 'evangelizae-prayer-session';
  static const int prayerSessionVersion = 3;

  /// Zustand-persisted preferences (`usePreferencesStore`), envelope
  /// `{state: {...}, version: 4}`.
  static const String preferences = 'evangelizae-preferences';
  static const int preferencesVersion = 4;

  /// Per-date validated liturgy cache: raw `DailyLiturgy` JSON.
  static const String liturgyCachePrefix = 'evangelizae-liturgy-v3-';
}

class PersistEnvelope {
  const PersistEnvelope({required this.state, this.version});

  final Map<String, Object?> state;
  final int? version;

  Map<String, Object?> toJson() => {
        'state': state,
        if (version != null) 'version': version,
      };

  static PersistEnvelope? fromJson(Object? value) {
    if (value is! Map || value['state'] is! Map) return null;
    final version = value['version'];
    return PersistEnvelope(
      state: Map<String, Object?>.from(value['state'] as Map),
      version: version is int ? version : null,
    );
  }
}

/// JavaScript `Boolean(v)` coercion, used by the web migrations.
bool _jsBoolean(Object? value) {
  if (value == null || identical(value, false)) return false;
  if (value is bool) return value;
  if (value is num) return value != 0 && !value.isNaN;
  if (value is String) return value.isNotEmpty;
  return true;
}

/// Ports the prayer-session `migrate(persistedState, version)` of the web.
/// Operates on the raw persisted map exactly as zustand does, so the
/// migration matrix is testable against the same fixtures.
Map<String, Object?> migratePrayerSession(Map<String, Object?> persisted, int version, DateTime now) {
  if (version >= 3) return persisted;
  if (version >= 2) {
    final completions = persisted['completions'] is List
        ? [
            for (final completion in persisted['completions'] as List)
              {...?_asRecord(completion), 'devotion': _asRecord(completion)?['devotion'] ?? 'rosario'},
          ]
        : <Object?>[];
    return {
      ...persisted,
      'activeDevotion': persisted['activeDevotion'] ?? 'rosario',
      'completions': completions,
    };
  }
  final legacy = persisted;
  final currentStepIndex = legacy['currentStepIndex'] is int ? legacy['currentStepIndex'] as int : 0;
  final legacyMystery = legacy['activeMysteryType'];
  return {
    'activeDevotion': 'rosario',
    'activeMysteryType': legacyMystery is String && mysteryTypeNames.values.contains(legacyMystery)
        ? legacyMystery
        : mysteryTypeNames[getDailyMysteryType(getCalendarDateInTimeZone(now))],
    'currentStepIndex': currentStepIndex,
    'furthestStepIndex': currentStepIndex,
    'sessionStartedAt': currentStepIndex != 0 ? jsIsoString(now) : null,
    'isCompleted': false,
    'intentions': legacy['intentions'] is List ? legacy['intentions'] : <Object?>[],
    'reflection': legacy['reflection'] is String ? legacy['reflection'] : '',
    'completions': legacy['completions'] is List
        ? [
            for (final completion in legacy['completions'] as List)
              {...?_asRecord(completion), 'devotion': _asRecord(completion)?['devotion'] ?? 'rosario'},
          ]
        : <Object?>[],
  };
}

Map<String, Object?>? _asRecord(Object? value) =>
    value is Map ? Map<String, Object?>.from(value) : null;

/// Ports the preferences `migrate(persisted, version)` of the web.
Map<String, Object?> migratePreferences(Map<String, Object?> persisted, int version) {
  return {
    ...persisted,
    'reminderEnabled': version >= 3 ? _jsBoolean(persisted['reminderEnabled']) : false,
    'betaNoticeDismissed': version >= 2 ? _jsBoolean(persisted['betaNoticeDismissed']) : false,
    'rosaryGuideSeen': version >= 4 ? _jsBoolean(persisted['rosaryGuideSeen']) : false,
  };
}

/// Decodes a persisted prayer-session envelope into typed state, applying
/// the contract migrations. Returns the migrated raw state (the app store
/// consumes it from there).
Map<String, Object?> loadPrayerSession(Map<String, Object?> persisted, int version, DateTime now) {
  return migratePrayerSession(persisted, version, now);
}

/// Decodes a completion record into a typed [PrayerCompletion], filling
/// contract defaults exactly like the web migrations.
PrayerCompletion prayerCompletionFromJson(Map<String, Object?> value) {
  final mystery = value['mysteryType'];
  return PrayerCompletion(
    id: value['id'] as String? ?? '',
    localDate: value['localDate'] as String? ?? '',
    completedAt: value['completedAt'] as String? ?? '',
    timeZone: value['timeZone'] as String? ?? kLiturgicalTimeZone,
    devotion: devotionTypeNames.entries
        .firstWhere(
          (entry) => entry.value == value['devotion'],
          orElse: () => const MapEntry(DevotionType.rosario, 'rosario'),
        )
        .key,
    mysteryType: mystery == null
        ? null
        : mysteryTypeNames.entries
            .firstWhere(
              (entry) => entry.value == mystery,
              orElse: () => const MapEntry(MysteryType.gloriosos, 'gloriosos'),
            )
            .key,
    intentions: value['intentions'] is List
        ? List<String>.from(value['intentions'] as List)
        : null,
    reflection: value['reflection'] as String?,
  );
}
