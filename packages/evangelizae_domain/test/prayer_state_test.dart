/// Port of the web repository's `src/store/prayerState.test.ts` (devotion
/// state, statistics, reminder) and the session reducer semantics.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  final now = DateTime.parse('2026-08-20T21:00:00Z');

  PrayerCompletion completion(String localDate, [String suffix = '1']) => PrayerCompletion(
        id: '$localDate-$suffix',
        localDate: localDate,
        completedAt: '${localDate}T12:00:00.000Z',
        timeZone: 'America/Sao_Paulo',
        devotion: DevotionType.rosario,
        mysteryType: MysteryType.gloriosos,
      );

  group('devotion state', () {
    test('defaults to the Rosary', () {
      expect(initialPrayerState(now).activeDevotion, DevotionType.rosario);
    });

    test('keeps back-compat when initRosary receives a MysteryType', () {
      final state = initRosary(initialPrayerState(now), mysteryType: MysteryType.gloriosos, now: now);
      expect(state.activeDevotion, DevotionType.rosario);
      expect(state.activeMysteryType, MysteryType.gloriosos);
    });

    test('switches devotion when given a DevotionType', () {
      final state = initRosary(initialPrayerState(now), devotion: DevotionType.saoJose, now: now);
      expect(state.activeDevotion, DevotionType.saoJose);
    });

    test('starts a session fresh and records its start', () {
      final state = initRosary(initialPrayerState(now), now: now);
      expect(state.currentStepIndex, 0);
      expect(state.furthestStepIndex, 0);
      expect(state.sessionStartedAt, isNotNull);
      expect(state.isCompleted, isFalse);
      expect(state.intentions, isEmpty);
    });

    test('carries pre-session onboarding intentions into the first session only', () {
      var preSession = initialPrayerState(now);
      preSession = addIntention(preSession, 'Pela minha família');
      preSession = addIntention(preSession, 'Pela paz');
      expect(preSession.sessionStartedAt, isNull);

      final firstStarted = initRosary(preSession, now: now);
      expect(firstStarted.sessionStartedAt, isNotNull);
      expect(firstStarted.intentions, ['Pela minha família', 'Pela paz']);

      // Starting another session over an already-started session resets intentions.
      final restarted = initRosary(firstStarted, now: now);
      expect(restarted.intentions, isEmpty);
    });

    test('advanceStep never passes the final step and keeps the furthest reached', () {
      var state = initRosary(initialPrayerState(now), now: now);
      for (var i = 0; i < 100; i++) {
        state = advanceStep(state, 73, now: now);
      }
      expect(state.currentStepIndex, 72);
      expect(state.furthestStepIndex, 72);
    });

    test('setStep can only revisit already-reached steps', () {
      var state = initRosary(initialPrayerState(now), now: now);
      state = advanceStep(state, 73, now: now);
      state = advanceStep(state, 73, now: now);
      expect(state.currentStepIndex, 2);
      expect(setStep(state, 99).currentStepIndex, 2); // clamped to furthest
      expect(setStep(state, -3).currentStepIndex, 0);
    });

    test('intentions are capped at five and trimmed to 140 characters', () {
      var state = initialPrayerState(now);
      for (var i = 0; i < 7; i++) {
        state = addIntention(state, 'Intenção $i');
      }
      expect(state.intentions, hasLength(5));
      state = addIntention(state, 'x' * 300);
      expect(state.intentions.length, 5); // already full
      final trimmed = addIntention(initialPrayerState(now), 'y' * 300);
      expect(trimmed.intentions.single.length, 140);
    });

    test('completing twice records only one completion', () {
      var state = initRosary(initialPrayerState(now), now: now);
      state = completeRosary(state, now: now);
      state = completeRosary(state, now: now);
      expect(state.completions, hasLength(1));
      expect(state.isCompleted, isTrue);
      expect(state.completions.single.timeZone, 'America/Sao_Paulo');
      expect(state.completions.single.mysteryType, isNotNull);
      expect(state.completions.single.intentions, isNull);
    });

    test('a non-Rosary completion records no mystery type', () {
      var state = initRosary(initialPrayerState(now), devotion: DevotionType.saoJose, now: now);
      state = completeRosary(state, now: now);
      expect(state.completions.single.devotion, DevotionType.saoJose);
      expect(state.completions.single.mysteryType, isNull);
    });

    test('discardSession resets the session but preserves the history', () {
      var state = initRosary(initialPrayerState(now), devotion: DevotionType.lagrimas, now: now);
      state = advanceStep(state, 65, now: now);
      state = completeRosary(state, now: now);
      expect(state.completions, hasLength(1));
      state = discardSession(state, now);
      expect(state.activeDevotion, DevotionType.rosario);
      expect(state.currentStepIndex, 0);
      expect(state.sessionStartedAt, isNull);
      expect(state.isCompleted, isFalse);
      expect(state.completions, hasLength(1)); // history survives a discard
    });
  });

  group('private prayer statistics', () {
    test('counts every complete Rosary but only one streak day per date', () {
      final stats = getPrayerStats([completion('2026-08-20'), completion('2026-08-20', '2')], now);
      expect(stats.totalRosariesPrayed, 2);
      expect(stats.consecutiveDays, 1);
      expect(stats.completedToday, isTrue);
    });

    test('derives a consecutive run from unique calendar dates', () {
      final stats = getPrayerStats(
        [completion('2026-08-18'), completion('2026-08-19'), completion('2026-08-20')],
        now,
      );
      expect(stats.consecutiveDays, 3);
    });

    test('keeps yesterday active but resets an older streak', () {
      expect(
        getPrayerStats([completion('2026-08-19')], DateTime.parse('2026-08-20T11:00:00Z')).consecutiveDays,
        1,
      );
      expect(
        getPrayerStats([completion('2026-08-18')], DateTime.parse('2026-08-20T11:00:00Z')).consecutiveDays,
        0,
      );
    });
  });

  group('in-app reminder', () {
    test('is opt-in and can be enabled explicitly', () {
      expect(Preferences.initial.reminderEnabled, isFalse);
      expect(
        Preferences.initial.copyWith(reminderEnabled: true).reminderEnabled,
        isTrue,
      );
    });

    test('is due after the selected time and can be dismissed for the date', () {
      final instant = DateTime.parse('2026-08-20T12:30:00Z');
      expect(isReminderDue('09:00', null, instant), isTrue);
      expect(isReminderDue('10:00', null, instant), isFalse);
      expect(isReminderDue('09:00', '2026-08-20', instant), isFalse);
    });
  });

  group('beta notice and rosary guide dismissal (web preferencesStore.test)', () {
    test('starts visible and stays hidden once dismissed', () {
      expect(Preferences.initial.betaNoticeDismissed, isFalse);
      expect(dismissBetaNotice(Preferences.initial).betaNoticeDismissed, isTrue);
    });

    test('tracks rosary guide first-time dismissal preference', () {
      expect(Preferences.initial.rosaryGuideSeen, isFalse);
      expect(dismissRosaryGuide(Preferences.initial).rosaryGuideSeen, isTrue);
    });

    test('onboarding completion is recorded once, timestamped', () {
      final done = completeOnboarding(Preferences.initial, now);
      expect(done.onboardedAt, isNotNull);
    });
  });
}
