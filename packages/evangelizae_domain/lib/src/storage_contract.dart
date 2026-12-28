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
/// - Mobile-only UX toggles (`hapticsEnabled`, `osReminderEnabled`,
///   `focusPromptDismissed`, `familiarity`, `preferredDevotion`,
///   `widgetPalette`, `personalizePromptDismissed`, `prayerTapHintSeen`) live
///   under their own `evangelizae-mobile-ux` v4 envelope (migrated losslessly
///   from v1/v2/v3) so the web's `evangelizae-preferences` v4 schema stays
///   100% untouched while export and deletion (`evangelizae-*`) include it.
/// - Persistent *Caderno de Intenções* (`evangelizae-intentions` v1) lives
///   under the `evangelizae-*` prefix so export, import, and total deletion
///   cover it automatically.
/// - Weekly liturgy sync metadata (`evangelizae-liturgy-sync-v1`) tracks the
///   7-day rolling liturgy cache timestamp under the `evangelizae-*` prefix
///   so `PersistenceService.exportJson()`, `importJson()`, and `deleteAll()`
///   cover it automatically.
library;

import 'liturgical_date.dart';
import 'mobile_ux.dart';
import 'preferences.dart';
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

  /// Metadata for the 7-day rolling offline liturgy sync:
  /// `{"lastSyncAt": "<ISO-8601>", "syncedDays": <int>}`.
  static const String liturgySyncMeta = 'evangelizae-liturgy-sync-v1';

  /// Mobile-only UX settings (`MobileUxPreferences`), envelope
  /// `{state: {...}, version: 8}` (migrates cleanly from v1–v7).
  static const String mobileUx = 'evangelizae-mobile-ux';
  static const int mobileUxVersion = 8;

  /// Persistent intention book (`IntentionsBookState`), envelope
  /// `{state: {...}, version: 1}`.
  static const String intentionsBook = 'evangelizae-intentions';
  static const int intentionsBookVersion = 1;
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

// ---------------------------------------------------------------------------
// Envelope codecs — typed state in and out of the persisted contract shape.
// These are the single source of truth for how a session or a preferences
// record is written to (and read back from) the store, so the app and any
// future desktop target share them unchanged.
// ---------------------------------------------------------------------------

Map<String, Object?> prayerCompletionToJson(PrayerCompletion completion) => <String, Object?>{
      'id': completion.id,
      'localDate': completion.localDate,
      'completedAt': completion.completedAt,
      'timeZone': completion.timeZone,
      'devotion': devotionTypeNames[completion.devotion],
      if (completion.mysteryType != null) 'mysteryType': mysteryTypeNames[completion.mysteryType!],
      if (completion.intentions != null) 'intentions': [...completion.intentions!],
      if (completion.reflection != null) 'reflection': completion.reflection,
    };

/// Encodes a prayer session into the persisted `state` payload of the
/// `evangelizae-prayer-session` envelope. Field names and shapes match the
/// web's zustand-persisted state exactly.
Map<String, Object?> prayerSessionToJson(PrayerSessionState state) => <String, Object?>{
      'activeDevotion': devotionTypeNames[state.activeDevotion],
      'activeMysteryType': mysteryTypeNames[state.activeMysteryType],
      'currentStepIndex': state.currentStepIndex,
      'furthestStepIndex': state.furthestStepIndex,
      'sessionStartedAt': state.sessionStartedAt,
      'isCompleted': state.isCompleted,
      'intentions': [...state.intentions],
      'reflection': state.reflection,
      'completions': [for (final completion in state.completions) prayerCompletionToJson(completion)],
    };

/// Decodes the raw persisted envelope (or any legacy version of it) into a
/// typed session state. Applies the contract migrations first; a missing or
/// unparseable envelope yields a fresh session for [now] — the store never
/// fails to open.
PrayerSessionState prayerSessionFromEnvelope(Object? raw, DateTime now) {
  final envelope = PersistEnvelope.fromJson(raw);
  if (envelope == null) return initialPrayerState(now);
  final migrated =
      migratePrayerSession(envelope.state, envelope.version ?? 0, now);
  final completions = migrated['completions'];
  final mystery = migrated['activeMysteryType'];
  return PrayerSessionState(
    activeDevotion: devotionTypeNames.entries
        .firstWhere(
          (entry) => entry.value == migrated['activeDevotion'],
          orElse: () => const MapEntry(DevotionType.rosario, 'rosario'),
        )
        .key,
    activeMysteryType: mysteryTypeNames.entries
        .firstWhere(
          (entry) => entry.value == mystery,
          orElse: () => const MapEntry(MysteryType.gloriosos, 'gloriosos'),
        )
        .key,
    currentStepIndex: migrated['currentStepIndex'] is int ? migrated['currentStepIndex'] as int : 0,
    furthestStepIndex:
        migrated['furthestStepIndex'] is int ? migrated['furthestStepIndex'] as int : 0,
    sessionStartedAt: migrated['sessionStartedAt'] as String?,
    isCompleted: migrated['isCompleted'] == true,
    intentions: migrated['intentions'] is List
        ? List<String>.from(migrated['intentions'] as List)
        : const <String>[],
    reflection: migrated['reflection'] is String ? migrated['reflection'] as String : '',
    completions: completions is List
        ? [
            for (final record in completions)
              if (record is Map) prayerCompletionFromJson(Map<String, Object?>.from(record)),
          ]
        : const <PrayerCompletion>[],
  );
}

const themePreferenceNames = {
  ThemePreference.system: 'system',
  ThemePreference.light: 'light',
  ThemePreference.dark: 'dark',
};

const prayerWindowNames = {
  PrayerWindow.morning: 'morning',
  PrayerWindow.afternoon: 'afternoon',
  PrayerWindow.evening: 'evening',
};

const readerScaleNames = {
  ReaderScale.normal: 'normal',
  ReaderScale.large: 'large',
  ReaderScale.xl: 'xl',
};

/// Encodes preferences into the persisted `state` payload of the
/// `evangelizae-preferences` envelope. Key names match the web exactly.
Map<String, Object?> preferencesToJson(Preferences preferences) => <String, Object?>{
      'firstName': preferences.firstName,
      'prayerWindow': prayerWindowNames[preferences.prayerWindow],
      'reminderTime': preferences.reminderTime,
      'reminderEnabled': preferences.reminderEnabled,
      'theme': themePreferenceNames[preferences.theme],
      'readerScale': readerScaleNames[preferences.readerScale],
      'onboardedAt': preferences.onboardedAt,
      'reminderDismissedDate': preferences.reminderDismissedDate,
      'betaNoticeDismissed': preferences.betaNoticeDismissed,
      'rosaryGuideSeen': preferences.rosaryGuideSeen,
    };

/// Decodes the raw persisted envelope (any legacy version) into typed
/// preferences. A missing or unparseable envelope yields the defaults.
Preferences preferencesFromEnvelope(Object? raw) {
  final envelope = PersistEnvelope.fromJson(raw);
  if (envelope == null) return Preferences.initial;
  final migrated = migratePreferences(envelope.state, envelope.version ?? 0);
  return Preferences(
    firstName: migrated['firstName'] is String ? migrated['firstName'] as String : '',
    prayerWindow: prayerWindowNames.entries
        .firstWhere(
          (entry) => entry.value == migrated['prayerWindow'],
          orElse: () => const MapEntry(PrayerWindow.morning, 'morning'),
        )
        .key,
    reminderTime: migrated['reminderTime'] is String ? migrated['reminderTime'] as String : '07:00',
    reminderEnabled: _jsBoolean(migrated['reminderEnabled']),
    theme: themePreferenceNames.entries
        .firstWhere(
          (entry) => entry.value == migrated['theme'],
          orElse: () => const MapEntry(ThemePreference.system, 'system'),
        )
        .key,
    readerScale: readerScaleNames.entries
        .firstWhere(
          (entry) => entry.value == migrated['readerScale'],
          orElse: () => const MapEntry(ReaderScale.large, 'large'),
        )
        .key,
    onboardedAt: migrated['onboardedAt'] as String?,
    reminderDismissedDate: migrated['reminderDismissedDate'] as String?,
    betaNoticeDismissed: _jsBoolean(migrated['betaNoticeDismissed']),
    rosaryGuideSeen: _jsBoolean(migrated['rosaryGuideSeen']),
  );
}

Map<String, Object?> migrateMobileUx(Map<String, Object?> persisted, int version) {
  final result = Map<String, Object?>.from(persisted);
  if (version < 2) {
    result['familiarity'] = result['familiarity'] ?? 'unset';
    result['preferredDevotion'] = result['preferredDevotion'] ?? 'rosario';
  }
  if (version < 3) {
    result['widgetPalette'] = result['widgetPalette'] ?? 'chapelGreen';
  }
  if (version < 4) {
    result['personalizePromptDismissed'] =
        result['personalizePromptDismissed'] ?? false;
    result['prayerTapHintSeen'] = result['prayerTapHintSeen'] ?? false;
  }
  if (version < 5) {
    result['hapticsEnabled'] = result['hapticsEnabled'] ?? false;
  }
  if (version < 6) {
    result['lastFeedbackPromptDate'] = result['lastFeedbackPromptDate'];
  }
  if (version < 7) {
    result['prayerDisplayMode'] = result['prayerDisplayMode'] ?? 'guided';
    result['prayerLanguageMode'] = result['prayerLanguageMode'] ?? 'pt';
    result['hailMaryClausesEnabled'] =
        result['hailMaryClausesEnabled'] ?? false;
    result['includeClosingLitany'] = result['includeClosingLitany'] ?? false;
    result['mysterySilenceCueEnabled'] =
        result['mysterySilenceCueEnabled'] ?? false;
  }
  if (version < 8) {
    result['autoAdvanceEnabled'] = result['autoAdvanceEnabled'] ?? false;
    result['autoAdvancePace'] = result['autoAdvancePace'] ?? 'moderate';
    result['autoAdvanceCustomSeconds'] =
        result['autoAdvanceCustomSeconds'] ?? kAutoAdvanceDefaultCustomSeconds;
    result['autoAdvanceProportional'] =
        result['autoAdvanceProportional'] ?? true;
  }
  return result;
}

Map<String, Object?> mobileUxToJson(MobileUxPreferences ux) => <String, Object?>{
      'hapticsEnabled': ux.hapticsEnabled,
      'osReminderEnabled': ux.osReminderEnabled,
      'focusPromptDismissed': ux.focusPromptDismissed,
      'familiarity': prayerFamiliarityNames[ux.familiarity],
      'preferredDevotion': devotionTypeNames[ux.preferredDevotion],
      'widgetPalette': widgetPaletteNames[ux.widgetPalette],
      'personalizePromptDismissed': ux.personalizePromptDismissed,
      'prayerTapHintSeen': ux.prayerTapHintSeen,
      'lastFeedbackPromptDate': ux.lastFeedbackPromptDate,
      'prayerDisplayMode': prayerDisplayModeNames[ux.prayerDisplayMode],
      'prayerLanguageMode': prayerLanguageModeNames[ux.prayerLanguageMode],
      'hailMaryClausesEnabled': ux.hailMaryClausesEnabled,
      'includeClosingLitany': ux.includeClosingLitany,
      'mysterySilenceCueEnabled': ux.mysterySilenceCueEnabled,
      'autoAdvanceEnabled': ux.autoAdvanceEnabled,
      'autoAdvancePace': autoAdvancePaceNames[ux.autoAdvancePace],
      'autoAdvanceCustomSeconds': ux.autoAdvanceCustomSeconds,
      'autoAdvanceProportional': ux.autoAdvanceProportional,
    };

MobileUxPreferences mobileUxFromEnvelope(Object? raw) {
  final envelope = PersistEnvelope.fromJson(raw);
  if (envelope == null) return MobileUxPreferences.initial;
  final state = migrateMobileUx(envelope.state, envelope.version ?? 0);
  final paletteName = state['widgetPalette'];
  final palette = widgetPaletteNames.entries
      .firstWhere(
        (entry) => entry.value == paletteName,
        orElse: () => const MapEntry(WidgetPalette.chapelGreen, 'chapelGreen'),
      )
      .key;
  final rawCustomSeconds = state['autoAdvanceCustomSeconds'];
  final customSeconds = rawCustomSeconds is num && !rawCustomSeconds.isNaN
      ? clampAutoAdvanceSeconds(rawCustomSeconds.round())
      : kAutoAdvanceDefaultCustomSeconds;
  final rawProportional = state['autoAdvanceProportional'];
  return MobileUxPreferences(
    hapticsEnabled: _jsBoolean(state['hapticsEnabled']),
    osReminderEnabled: _jsBoolean(state['osReminderEnabled']),
    focusPromptDismissed: _jsBoolean(state['focusPromptDismissed']),
    familiarity: prayerFamiliarityNames.entries
        .firstWhere(
          (entry) => entry.value == state['familiarity'],
          orElse: () => const MapEntry(PrayerFamiliarity.unset, 'unset'),
        )
        .key,
    preferredDevotion: devotionTypeNames.entries
        .firstWhere(
          (entry) => entry.value == state['preferredDevotion'],
          orElse: () => const MapEntry(DevotionType.rosario, 'rosario'),
        )
        .key,
    widgetPalette: palette,
    personalizePromptDismissed: _jsBoolean(state['personalizePromptDismissed']),
    prayerTapHintSeen: _jsBoolean(state['prayerTapHintSeen']),
    lastFeedbackPromptDate: state['lastFeedbackPromptDate'] is String
        ? state['lastFeedbackPromptDate'] as String
        : null,
    prayerDisplayMode: prayerDisplayModeNames.entries
        .firstWhere(
          (entry) => entry.value == state['prayerDisplayMode'],
          orElse: () => const MapEntry(PrayerDisplayMode.guided, 'guided'),
        )
        .key,
    prayerLanguageMode: prayerLanguageModeNames.entries
        .firstWhere(
          (entry) => entry.value == state['prayerLanguageMode'],
          orElse: () => const MapEntry(PrayerLanguageMode.pt, 'pt'),
        )
        .key,
    hailMaryClausesEnabled: _jsBoolean(state['hailMaryClausesEnabled']),
    includeClosingLitany: _jsBoolean(state['includeClosingLitany']),
    mysterySilenceCueEnabled: _jsBoolean(state['mysterySilenceCueEnabled']),
    autoAdvanceEnabled: _jsBoolean(state['autoAdvanceEnabled']),
    autoAdvancePace: autoAdvancePaceNames.entries
        .firstWhere(
          (entry) => entry.value == state['autoAdvancePace'],
          orElse: () =>
              const MapEntry(AutoAdvancePace.moderate, 'moderate'),
        )
        .key,
    autoAdvanceCustomSeconds: customSeconds,
    autoAdvanceProportional:
        rawProportional == null ? true : _jsBoolean(rawProportional),
  );
}
