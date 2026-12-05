/// Migration tests for the persisted storage contract — ports of the
/// zustand `migrate` functions from the web repository's stores. The key
/// names, envelope shape, and version numbers are the contract.
library;

import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  final now = DateTime.parse('2026-08-20T21:00:00Z');

  group('prayer-session migrations (key: evangelizae-prayer-session)', () {
    test('version 3 passes through unchanged', () {
      const persisted = <String, Object?>{
        'activeDevotion': 'sao_jose',
        'currentStepIndex': 4,
        'completions': [
          {'id': 'a', 'localDate': '2026-08-20', 'devotion': 'lagrimas'},
        ],
      };
      expect(migratePrayerSession(persisted, 3, now), same(persisted));
    });

    test('version 2 defaults the devotion fields on legacy completions', () {
      const persisted = <String, Object?>{
        'activeMysteryType': 'gloriosos',
        'currentStepIndex': 2,
        'furthestStepIndex': 5,
        'completions': [
          {'id': 'a', 'localDate': '2026-08-19', 'mysteryType': 'gozosos'},
          {'id': 'b', 'localDate': '2026-08-20', 'devotion': 'lagrimas'},
        ],
      };
      final migrated = migratePrayerSession(persisted, 2, now);
      expect(migrated['activeDevotion'], 'rosario');
      expect((migrated['completions'] as List).first['devotion'], 'rosario');
      expect((migrated['completions'] as List).last['devotion'], 'lagrimas');
      expect(migrated['currentStepIndex'], 2);
    });

    test('version 1 reconstructs a full session from the legacy shape', () {
      const persisted = <String, Object?>{
        'activeMysteryType': 'dolorosos',
        'currentStepIndex': 12,
        'intentions': ['pela família'],
        'reflection': 'texto',
        'completions': [
          {'id': 'a', 'localDate': '2026-08-19'},
        ],
      };
      final migrated = migratePrayerSession(persisted, 1, now);
      expect(migrated['activeDevotion'], 'rosario');
      expect(migrated['activeMysteryType'], 'dolorosos');
      expect(migrated['currentStepIndex'], 12);
      expect(migrated['furthestStepIndex'], 12);
      expect(migrated['sessionStartedAt'], isNotNull); // a mid-session legacy user keeps a session
      expect(migrated['isCompleted'], false);
      expect(migrated['intentions'], ['pela família']);
      expect(migrated['reflection'], 'texto');
      expect((migrated['completions'] as List).first['devotion'], 'rosario');
    });

    test('a fresh legacy state has no session start', () {
      final migrated = migratePrayerSession(const <String, Object?>{}, 1, now);
      expect(migrated['currentStepIndex'], 0);
      expect(migrated['sessionStartedAt'], isNull);
    });

    test('the envelope shape matches the web', () {
      final envelope = PersistEnvelope(
        state: const <String, Object?>{'currentStepIndex': 3},
        version: StorageKeys.prayerSessionVersion,
      );
      final json = envelope.toJson();
      expect(json.keys, containsAll(['state', 'version']));
      expect(json['version'], 3);
      final decoded = PersistEnvelope.fromJson(jsonDecode(jsonEncode(json)));
      expect(decoded?.state['currentStepIndex'], 3);
      expect(decoded?.version, StorageKeys.prayerSessionVersion);
    });
  });

  group('preferences migrations (key: evangelizae-preferences)', () {
    test('version 4 passes the booleans through with JS truthiness', () {
      final migrated = migratePreferences({
        'reminderEnabled': true,
        'betaNoticeDismissed': true,
        'rosaryGuideSeen': true,
      }, 4);
      expect(migrated['reminderEnabled'], isTrue);
      expect(migrated['betaNoticeDismissed'], isTrue);
      expect(migrated['rosaryGuideSeen'], isTrue);
    });

    test('older versions default the newer booleans to false', () {
      final fromV1 = migratePreferences({'firstName': 'Ana'}, 1);
      expect(fromV1['reminderEnabled'], isFalse);
      expect(fromV1['betaNoticeDismissed'], isFalse);
      expect(fromV1['rosaryGuideSeen'], isFalse);
      expect(fromV1['firstName'], 'Ana');

      final fromV2 = migratePreferences({'betaNoticeDismissed': true}, 2);
      expect(fromV2['reminderEnabled'], isFalse);
      expect(fromV2['betaNoticeDismissed'], isTrue);
      expect(fromV2['rosaryGuideSeen'], isFalse);

      final fromV3 = migratePreferences({'reminderEnabled': true}, 3);
      expect(fromV3['reminderEnabled'], isTrue);
      expect(fromV3['rosaryGuideSeen'], isFalse);
    });
  });

  group('contract constants never drift silently', () {
    test('the keys and versions match the web repository', () {
      expect(StorageKeys.prayerSession, 'evangelizae-prayer-session');
      expect(StorageKeys.prayerSessionVersion, 3);
      expect(StorageKeys.preferences, 'evangelizae-preferences');
      expect(StorageKeys.preferencesVersion, 4);
      expect(StorageKeys.liturgyCachePrefix, 'evangelizae-liturgy-v3-');
    });
  });

  group('completion decoding honors the contract', () {
    test('legacy completions default to the Rosary', () {
      final completion = prayerCompletionFromJson(<String, Object?>{
        'id': 'rosary-1',
        'localDate': '2026-08-20',
        'completedAt': '2026-08-20T12:00:00.000Z',
      });
      expect(completion.devotion, DevotionType.rosario);
      expect(completion.timeZone, 'America/Sao_Paulo');
      expect(completion.intentions, isNull);
    });

    test('devotion and mystery names keep the web spellings', () {
      expect(devotionTypeNames[DevotionType.saoJose], 'sao_jose');
      expect(devotionTypeNames[DevotionType.lagrimas], 'lagrimas');
      expect(devotionTypeNames[DevotionType.rosario], 'rosario');
    });
  });

  group('envelope codecs round-trip the contract', () {
    test('a prayer session survives encode → envelope → decode unchanged', () {
      var state = initRosary(initialPrayerState(now),
          devotion: DevotionType.saoJose, mysteryType: null, now: now);
      for (var i = 0; i < 25; i++) {
        state = advanceStep(state, 73, now: now);
      }
      state = addIntention(state, 'pela família');
      state = completeRosary(state, now: now);

      final envelope = PersistEnvelope(
        state: prayerSessionToJson(state),
        version: StorageKeys.prayerSessionVersion,
      );
      final decoded = prayerSessionFromEnvelope(
        jsonDecode(jsonEncode(envelope.toJson())), now);

      expect(decoded.activeDevotion, DevotionType.saoJose);
      expect(decoded.activeMysteryType, state.activeMysteryType);
      expect(decoded.currentStepIndex, 25);
      expect(decoded.furthestStepIndex, 25);
      expect(decoded.sessionStartedAt, state.sessionStartedAt);
      expect(decoded.isCompleted, isTrue);
      expect(decoded.intentions, ['pela família']);
      expect(decoded.completions, hasLength(1));
      expect(decoded.completions.single.devotion, DevotionType.saoJose);
      expect(decoded.completions.single.mysteryType, isNull);
      expect(decoded.completions.single.intentions, ['pela família']);
    });

    test('a fresh envelope decodes an unknown persisted shape to defaults', () {
      final decoded = prayerSessionFromEnvelope('not-an-envelope', now);
      expect(decoded.activeDevotion, DevotionType.rosario);
      expect(decoded.currentStepIndex, 0);
      expect(decoded.completions, isEmpty);
    });

    test('preferences round-trip and default on garbage', () {
      final preferences = Preferences.initial.copyWith(
        firstName: 'Ana',
        theme: ThemePreference.dark,
        readerScale: ReaderScale.xl,
        prayerWindow: PrayerWindow.evening,
        onboardedAt: '2026-08-20T21:00:00.000Z',
      );
      final envelope = PersistEnvelope(
        state: preferencesToJson(preferences),
        version: StorageKeys.preferencesVersion,
      );
      final decoded = preferencesFromEnvelope(jsonDecode(jsonEncode(envelope.toJson())));

      expect(decoded.firstName, 'Ana');
      expect(decoded.theme, ThemePreference.dark);
      expect(decoded.readerScale, ReaderScale.xl);
      expect(decoded.prayerWindow, PrayerWindow.evening);
      expect(decoded.onboardedAt, '2026-08-20T21:00:00.000Z');
      expect(decoded.reminderEnabled, isFalse);

      expect(preferencesFromEnvelope(null).firstName, '');
      expect(preferencesFromEnvelope(42).theme, ThemePreference.system);
    });
  });
}
