/// Prayer session state and private statistics — port of the web
/// repository's `src/store/usePrayerStore.ts`, reduced to pure functions
/// over an immutable state (the store wiring itself lives in the app).
///
/// Divergence from the web: every function that needs "now" takes it
/// explicitly; the web reads the clock implicitly inside the zustand
/// actions.
library;

import 'liturgical_date.dart';
import 'rosary_engine.dart';

class PrayerCompletion {
  const PrayerCompletion({
    required this.id,
    required this.localDate,
    required this.completedAt,
    required this.timeZone,
    required this.devotion,
    this.mysteryType,
    this.intentions,
    this.reflection,
  });

  final String id;
  final String localDate;
  final String completedAt;
  final String timeZone;
  final DevotionType devotion;
  final MysteryType? mysteryType;
  final List<String>? intentions;
  final String? reflection;
}

class PrayerStats {
  const PrayerStats({
    required this.consecutiveDays,
    required this.totalRosariesPrayed,
    required this.lastCompletionDate,
    required this.completedToday,
  });

  final int consecutiveDays;
  final int totalRosariesPrayed;
  final String? lastCompletionDate;
  final bool completedToday;
}

class PrayerSessionState {
  const PrayerSessionState({
    required this.activeDevotion,
    required this.activeMysteryType,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.sessionStartedAt,
    required this.isCompleted,
    required this.intentions,
    required this.reflection,
    required this.completions,
  });

  final DevotionType activeDevotion;
  final MysteryType activeMysteryType;
  final int currentStepIndex;
  final int furthestStepIndex;
  final String? sessionStartedAt;
  final bool isCompleted;
  final List<String> intentions;
  final String reflection;
  final List<PrayerCompletion> completions;
}

PrayerSessionState initialPrayerState(DateTime now) {
  return PrayerSessionState(
    activeDevotion: DevotionType.rosario,
    activeMysteryType: getDailyMysteryType(getCalendarDateInTimeZone(now)),
    currentStepIndex: 0,
    furthestStepIndex: 0,
    sessionStartedAt: null,
    isCompleted: false,
    intentions: const [],
    reflection: '',
    completions: const [],
  );
}

/// Private prayer statistics. Counts every complete Rosary but only one
/// streak day per calendar date; the streak stays alive through yesterday
/// and resets on an older gap.
PrayerStats getPrayerStats(List<PrayerCompletion> completions, DateTime now) {
  final uniqueDates = completions.map((item) => item.localDate).toSet().toList()
    ..sort((a, b) => b.compareTo(a));
  final today = getLocalDateKey(now);
  var consecutiveDays = 0;

  if (uniqueDates.isNotEmpty) {
    final distanceFromToday = calendarDayDifference(uniqueDates.first, today);
    if (distanceFromToday <= 1) {
      consecutiveDays = 1;
      for (var index = 1; index < uniqueDates.length; index += 1) {
        if (calendarDayDifference(uniqueDates[index], uniqueDates[index - 1]) == 1) {
          consecutiveDays += 1;
        } else {
          break;
        }
      }
    }
  }

  return PrayerStats(
    consecutiveDays: consecutiveDays,
    totalRosariesPrayed: completions.length,
    lastCompletionDate: uniqueDates.isEmpty ? null : uniqueDates.first,
    completedToday: uniqueDates.isNotEmpty && uniqueDates.first == today,
  );
}

/// Starts (or restarts) a devotion session. Mirrors the web's overloaded
/// `initRosary(devotionOrMystery?, mysteryType?)`: pass [devotion] to
/// select a non-Rosary devotion, [mysteryType] to pin the Rosary's
/// mysteries, neither for today's Rosary.
///
/// When [preservePreSessionIntentions] is true (default) and no session has
/// been started yet (`sessionStartedAt == null && !isCompleted`), any
/// intentions prepared beforehand (e.g. during onboarding) are carried into
/// the first active session rather than discarded.
PrayerSessionState initRosary(
  PrayerSessionState state, {
  DevotionType? devotion,
  MysteryType? mysteryType,
  bool preservePreSessionIntentions = true,
  required DateTime now,
}) {
  final resolvedDevotion = devotion ?? DevotionType.rosario;
  final carryIntentions = preservePreSessionIntentions &&
      state.sessionStartedAt == null &&
      !state.isCompleted &&
      state.intentions.isNotEmpty;
  return PrayerSessionState(
    activeDevotion: resolvedDevotion,
    activeMysteryType: mysteryType ?? getDailyMysteryType(getCalendarDateInTimeZone(now)),
    currentStepIndex: 0,
    furthestStepIndex: 0,
    sessionStartedAt: jsIsoString(now),
    isCompleted: false,
    intentions: carryIntentions ? [...state.intentions] : const [],
    reflection: '',
    completions: state.completions,
  );
}

PrayerSessionState advanceStep(PrayerSessionState state, int totalSteps, {required DateTime now}) {
  if (state.currentStepIndex >= totalSteps - 1) return state;
  final nextIndex = state.currentStepIndex + 1;
  return PrayerSessionState(
    activeDevotion: state.activeDevotion,
    activeMysteryType: state.activeMysteryType,
    currentStepIndex: nextIndex,
    furthestStepIndex: state.furthestStepIndex > nextIndex ? state.furthestStepIndex : nextIndex,
    sessionStartedAt: state.sessionStartedAt ?? jsIsoString(now),
    isCompleted: state.isCompleted,
    intentions: state.intentions,
    reflection: state.reflection,
    completions: state.completions,
  );
}

PrayerSessionState previousStep(PrayerSessionState state) {
  final next = state.currentStepIndex - 1;
  return _with(
    state,
    currentStepIndex: next < 0 ? 0 : next,
  );
}

PrayerSessionState setStep(PrayerSessionState state, int index) {
  var next = index < 0 ? 0 : index;
  if (next > state.furthestStepIndex) next = state.furthestStepIndex;
  return _with(state, currentStepIndex: next);
}

PrayerSessionState addIntention(PrayerSessionState state, String intention) {
  var value = intention.trim();
  if (value.length > 140) value = value.substring(0, 140);
  if (value.isEmpty || state.intentions.length >= 5) return state;
  return _with(state, intentions: [...state.intentions, value]);
}

PrayerSessionState removeIntention(PrayerSessionState state, int index) {
  return _with(
    state,
    intentions: [
      for (var i = 0; i < state.intentions.length; i++)
        if (i != index) state.intentions[i],
    ],
  );
}

PrayerSessionState setReflection(PrayerSessionState state, String reflection) {
  if (!state.isCompleted || state.completions.isEmpty) {
    return _with(state, reflection: reflection);
  }
  final completions = [...state.completions];
  final last = completions.last;
  completions[completions.length - 1] = PrayerCompletion(
    id: last.id,
    localDate: last.localDate,
    completedAt: last.completedAt,
    timeZone: last.timeZone,
    devotion: last.devotion,
    mysteryType: last.mysteryType,
    intentions: last.intentions,
    reflection: reflection,
  );
  return _with(state, reflection: reflection, completions: completions);
}

PrayerSessionState completeRosary(PrayerSessionState state, {required DateTime now}) {
  if (state.isCompleted) return state;
  final completion = PrayerCompletion(
    id: 'rosary-${now.millisecondsSinceEpoch}',
    localDate: getLocalDateKey(now),
    completedAt: jsIsoString(now),
    timeZone: getResolvedTimeZone(),
    devotion: state.activeDevotion,
    mysteryType: state.activeDevotion == DevotionType.rosario ? state.activeMysteryType : null,
    intentions: state.intentions.isNotEmpty ? [...state.intentions] : null,
  );
  return _with(
    state,
    isCompleted: true,
    completions: [...state.completions, completion],
  );
}

/// Discards the in-progress session but — exactly like the web's partial
/// zustand update — preserves the completion history.
PrayerSessionState discardSession(PrayerSessionState state, DateTime now) {
  return PrayerSessionState(
    activeDevotion: DevotionType.rosario,
    activeMysteryType: getDailyMysteryType(getCalendarDateInTimeZone(now)),
    currentStepIndex: 0,
    furthestStepIndex: 0,
    sessionStartedAt: null,
    isCompleted: false,
    intentions: const [],
    reflection: '',
    completions: state.completions,
  );
}

/// Formats an instant exactly like JavaScript's `Date.prototype.toISOString`
/// (always three-digit milliseconds, `Z` suffix). Persisted timestamps are
/// part of the data contract shared with the web app.
String jsIsoString(DateTime instant) {
  final utc = instant.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  String three(int value) => value.toString().padLeft(3, '0');
  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-${two(utc.day)}'
      'T${two(utc.hour)}:${two(utc.minute)}:${two(utc.second)}.${three(utc.millisecond)}Z';
}

PrayerSessionState _with(
  PrayerSessionState state, {
  int? currentStepIndex,
  int? furthestStepIndex,
  String? sessionStartedAt,
  bool? isCompleted,
  List<String>? intentions,
  String? reflection,
  List<PrayerCompletion>? completions,
}) {
  return PrayerSessionState(
    activeDevotion: state.activeDevotion,
    activeMysteryType: state.activeMysteryType,
    currentStepIndex: currentStepIndex ?? state.currentStepIndex,
    furthestStepIndex: furthestStepIndex ?? state.furthestStepIndex,
    sessionStartedAt: sessionStartedAt ?? state.sessionStartedAt,
    isCompleted: isCompleted ?? state.isCompleted,
    intentions: intentions ?? state.intentions,
    reflection: reflection ?? state.reflection,
    completions: completions ?? state.completions,
  );
}
