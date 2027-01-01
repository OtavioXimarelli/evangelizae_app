/// Persistence service tests: hydration, zustand-style migration write-back,
/// corrupt-data resilience, reopen round trips, export, and total deletion.
library;

import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  final now = DateTime.parse('2026-08-20T21:00:00Z');
  PersistenceService serviceOver(MemoryStore store) => PersistenceService(store: store, now: () => now);

  Map<String, Object?> envelopeAt(MemoryStore store, String key) =>
      jsonDecode(store.getItem(key)!) as Map<String, Object?>;

  group('hydration', () {
    test('an empty store yields defaults and writes nothing', () {
      final store = MemoryStore();
      final service = serviceOver(store);

      final session = service.loadPrayerSession();
      final preferences = service.loadPreferences();

      expect(session.currentStepIndex, 0);
      expect(session.sessionStartedAt, isNull);
      expect(session.completions, isEmpty);
      expect(preferences.firstName, '');
      expect(preferences.readerScale, ReaderScale.large);
      expect(store.keys(), isEmpty);
    });

    test('corrupt JSON never prevents the app from opening', () {
      final store = MemoryStore({
        StorageKeys.prayerSession: '{not json',
        StorageKeys.preferences: '"just a string"',
      });
      final service = serviceOver(store);

      expect(service.loadPrayerSession().currentStepIndex, 0);
      expect(service.loadPreferences().theme, ThemePreference.system);
    });
  });

  group('reopen round trip', () {
    test('an in-progress session survives closing and reopening', () {
      final store = MemoryStore();
      final first = serviceOver(store);

      var state = initRosary(first.loadPrayerSession(), now: now);
      for (var i = 0; i < 12; i++) {
        state = advanceStep(state, 75, now: now);
      }
      state = addIntention(state, 'pelos doentes');
      first.savePrayerSession(state);

      // A brand-new service over the same store == app relaunch.
      final reopened = serviceOver(store).loadPrayerSession();
      expect(reopened.currentStepIndex, 12);
      expect(reopened.furthestStepIndex, 12);
      expect(reopened.sessionStartedAt, state.sessionStartedAt);
      expect(reopened.intentions, ['pelos doentes']);
      expect(reopened.isCompleted, isFalse);
      // Confirm resumed index stays safely in range for the 75-step Rosary.
      final steps = buildRosarySequence(reopened.activeMysteryType);
      expect(reopened.currentStepIndex.clamp(0, steps.length - 1), 12);
    });

    test('preferences survive closing and reopening', () {
      final store = MemoryStore();
      serviceOver(store).savePreferences(
        completeOnboarding(Preferences.initial.copyWith(firstName: 'João', theme: ThemePreference.dark), now),
      );

      final reopened = serviceOver(store).loadPreferences();
      expect(reopened.firstName, 'João');
      expect(reopened.theme, ThemePreference.dark);
      expect(reopened.onboardedAt, '2026-08-20T21:00:00.000Z');
    });

    test('saved envelopes carry the contract key and current version', () {
      final store = MemoryStore();
      final service = serviceOver(store);
      service.savePrayerSession(service.loadPrayerSession());
      service.savePreferences(service.loadPreferences());

      expect(envelopeAt(store, 'evangelizae-prayer-session')['version'], 3);
      expect(envelopeAt(store, 'evangelizae-preferences')['version'], 4);
      expect((envelopeAt(store, 'evangelizae-preferences')['state'] as Map).keys, containsAll([
        'firstName',
        'prayerWindow',
        'reminderTime',
        'reminderEnabled',
        'theme',
        'readerScale',
        'onboardedAt',
        'reminderDismissedDate',
        'betaNoticeDismissed',
        'rosaryGuideSeen',
      ]));
    });
  });

  group('migration write-back (zustand persist semantics)', () {
    test('a legacy v0 prayer session is migrated and rewritten as v3', () {
      final store = MemoryStore({
        StorageKeys.prayerSession: jsonEncode({
          'state': {
            'activeMysteryType': 'dolorosos',
            'currentStepIndex': 7,
            'intentions': ['pela paz'],
            'completions': [
              {'id': 'old', 'localDate': '2026-08-18', 'mysteryType': 'gozosos'},
            ],
          },
          'version': 0,
        }),
      });

      final session = serviceOver(store).loadPrayerSession();
      expect(session.activeDevotion, DevotionType.rosario);
      expect(session.activeMysteryType, MysteryType.dolorosos);
      expect(session.currentStepIndex, 7);
      expect(session.furthestStepIndex, 7);
      expect(session.intentions, ['pela paz']);
      expect(session.completions.single.devotion, DevotionType.rosario);

      final rewritten = envelopeAt(store, StorageKeys.prayerSession);
      expect(rewritten['version'], 3);
      expect((rewritten['state'] as Map)['activeDevotion'], 'rosario');
    });

    test('v2 preferences gain the v3/v4 flags as false and are rewritten as v4', () {
      final store = MemoryStore({
        StorageKeys.preferences: jsonEncode({
          'state': {
            'firstName': 'Maria',
            'theme': 'light',
            'reminderEnabled': true,
            'betaNoticeDismissed': true,
            'rosaryGuideSeen': true,
          },
          'version': 2,
        }),
      });

      final preferences = serviceOver(store).loadPreferences();
      expect(preferences.firstName, 'Maria');
      expect(preferences.theme, ThemePreference.light);
      expect(preferences.reminderEnabled, isFalse, reason: 'introduced in v3');
      expect(preferences.betaNoticeDismissed, isTrue, reason: 'kept since v2');
      expect(preferences.rosaryGuideSeen, isFalse, reason: 'introduced in v4');
      expect(envelopeAt(store, StorageKeys.preferences)['version'], 4);
    });

    test('a current-version envelope is not rewritten', () {
      const raw = '{"state":{"firstName":"Ana"},"version":4}';
      final store = MemoryStore({StorageKeys.preferences: raw});
      serviceOver(store).loadPreferences();
      expect(store.getItem(StorageKeys.preferences), raw);
    });
  });

  group('data ownership', () {
    MemoryStore populated() {
      final store = MemoryStore({
        'evangelizae-liturgy-v3-2026-08-20': '{"date":"2026-08-20"}',
        'some-other-app-key': 'untouched',
      });
      final service = serviceOver(store);
      service.savePreferences(Preferences.initial.copyWith(firstName: 'Ana'));
      service.savePrayerSession(completeRosary(initRosary(service.loadPrayerSession(), now: now), now: now));
      return store;
    }

    test('export contains every evangelizae-* key, decoded, and nothing else', () {
      final export = jsonDecode(serviceOver(populated()).exportJson()) as Map<String, Object?>;

      expect(export['format'], 'evangelizae-export');
      expect(export['version'], 1);
      expect(export['exportedAt'], '2026-08-20T21:00:00.000Z');
      final data = export['data'] as Map<String, Object?>;
      expect(data.keys, [
        'evangelizae-liturgy-v3-2026-08-20',
        'evangelizae-prayer-session',
        'evangelizae-preferences',
      ]);
      expect(((data['evangelizae-preferences'] as Map)['state'] as Map)['firstName'], 'Ana');
      expect((((data['evangelizae-prayer-session'] as Map)['state'] as Map)['completions'] as List), hasLength(1));
    });

    test('deleteAll removes every evangelizae-* key and leaves others alone', () {
      final store = populated();
      final service = serviceOver(store)..deleteAll();

      expect(store.keys(), ['some-other-app-key']);
      expect(service.loadPreferences().firstName, '');
      expect(service.loadPrayerSession().completions, isEmpty);
      expect((jsonDecode(service.exportJson()) as Map)['data'], isEmpty);
    });

    test('importJson round-trips a full backup into a fresh device', () {
      final backup = serviceOver(populated()).exportJson();
      final restored = MemoryStore({'some-other-app-key': 'untouched'});
      final service = serviceOver(restored);

      expect(service.importJson(backup), 3);

      expect(service.loadPreferences().firstName, 'Ana');
      expect(service.loadPrayerSession().completions, hasLength(1));
      expect(service.loadPrayerSession().completions.single.devotion, DevotionType.rosario);
      expect(restored.getItem('evangelizae-liturgy-v3-2026-08-20'), '{"date":"2026-08-20"}');
      expect(restored.keys(), contains('some-other-app-key'));
    });

    test('importJson overwrites existing entries with the backup values', () {
      final backup = serviceOver(populated()).exportJson();
      final store = MemoryStore();
      final service = serviceOver(store);
      service.savePreferences(Preferences.initial.copyWith(firstName: 'Outro'));

      service.importJson(backup);

      expect(service.loadPreferences().firstName, 'Ana');
    });

    test('importJson rejects payloads that are not genuine exports', () {
      final service = serviceOver(MemoryStore());

      expect(() => service.importJson('{not json'), throwsFormatException);
      expect(() => service.importJson('["array"]'), throwsFormatException);
      expect(
        () => service.importJson('{"format":"something-else","version":1,"data":{}}'),
        throwsFormatException,
      );
      expect(
        () => service.importJson('{"format":"evangelizae-export","version":99,"data":{}}'),
        throwsFormatException,
      );
      expect(
        () => service.importJson('{"format":"evangelizae-export","version":1}'),
        throwsFormatException,
      );
    });

    test('importJson ignores entries outside the evangelizae-* prefix', () {
      final store = MemoryStore({'foreign-key': 'keep'});
      final service = serviceOver(store);

      final restored = service.importJson(jsonEncode({
        'format': PersistenceService.exportFormat,
        'version': PersistenceService.exportVersion,
        'exportedAt': '2026-08-20T21:00:00.000Z',
        'data': {
          'foreign-key': {'evil': true},
          'evangelizae-preferences': {'state': {'firstName': 'Ana'}, 'version': 4},
        },
      }));

      expect(restored, 1);
      expect(store.getItem('foreign-key'), 'keep');
      expect(service.loadPreferences().firstName, 'Ana');
    });
  });
}
