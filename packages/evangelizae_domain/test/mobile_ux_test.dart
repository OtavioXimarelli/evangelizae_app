/// Phase 4 domain tests: mobile UX preferences persistence (`evangelizae-mobile-ux`
/// v1) and structural haptic boundary rules (`MOBILE_PORT_GUIDE.md` §6.5).
library;

import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  group('MobileUxPreferences persistence', () {
    test('defaults haptics to true and OS reminder to false for new installs', () {
      final store = MemoryStore();
      final service = PersistenceService(store: store);
      final ux = service.loadMobileUx();

      expect(ux.hapticsEnabled, isTrue);
      expect(ux.osReminderEnabled, isFalse);
      expect(ux.focusPromptDismissed, isFalse);
      expect(ux.familiarity, PrayerFamiliarity.unset);
      expect(ux.preferredDevotion, DevotionType.rosario);
      expect(store.keys(), isEmpty);
    });

    test('round-trips under evangelizae-mobile-ux v2 and participates in export/delete', () {
      final store = MemoryStore();
      final service = PersistenceService(
        store: store,
        now: () => DateTime.parse('2026-08-25T10:00:00Z'),
      );

      service.saveMobileUx(
        MobileUxPreferences.initial.copyWith(
          hapticsEnabled: true,
          osReminderEnabled: true,
          focusPromptDismissed: true,
          familiarity: PrayerFamiliarity.regular,
          preferredDevotion: DevotionType.saoJose,
        ),
      );

      final reloaded = PersistenceService(store: store).loadMobileUx();
      expect(reloaded.hapticsEnabled, isTrue);
      expect(reloaded.osReminderEnabled, isTrue);
      expect(reloaded.focusPromptDismissed, isTrue);
      expect(reloaded.familiarity, PrayerFamiliarity.regular);
      expect(reloaded.preferredDevotion, DevotionType.saoJose);

      final exported = jsonDecode(service.exportJson()) as Map<String, Object?>;
      final data = exported['data'] as Map<String, Object?>;
      expect(data.containsKey('evangelizae-mobile-ux'), isTrue);
      expect(data.containsKey('evangelizae-preferences'), isFalse);

      service.deleteAll();
      expect(PersistenceService(store: store).loadMobileUx().hapticsEnabled, isTrue);
      expect(
        PersistenceService(store: store).loadMobileUx().familiarity,
        PrayerFamiliarity.unset,
      );
    });

    test('migrates legacy evangelizae-mobile-ux v1 envelopes losslessly to v2', () {
      final store = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': true,
            'osReminderEnabled': false,
            'focusPromptDismissed': true,
          },
          'version': 1,
        }),
      });

      final service = PersistenceService(store: store);
      final migrated = service.loadMobileUx();
      expect(migrated.hapticsEnabled, isTrue);
      expect(migrated.osReminderEnabled, isFalse);
      expect(migrated.focusPromptDismissed, isTrue);
      expect(migrated.familiarity, PrayerFamiliarity.unset);
      expect(migrated.preferredDevotion, DevotionType.rosario);

      final persistedRaw = jsonDecode(store.getItem(StorageKeys.mobileUx)!) as Map<String, Object?>;
      expect(persistedRaw['version'], StorageKeys.mobileUxVersion);
      expect(migrated.widgetPalette, WidgetPalette.chapelGreen);
    });

    test('migrates v2 to v3 defaulting widgetPalette to chapelGreen and round-trips warmPaper', () {
      final store = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': true,
            'osReminderEnabled': true,
            'focusPromptDismissed': false,
            'familiarity': 'returning',
            'preferredDevotion': 'lagrimas',
          },
          'version': 2,
        }),
      });

      final service = PersistenceService(store: store);
      final migrated = service.loadMobileUx();
      expect(migrated.familiarity, PrayerFamiliarity.returning);
      expect(migrated.preferredDevotion, DevotionType.lagrimas);
      expect(migrated.widgetPalette, WidgetPalette.chapelGreen);

      service.saveMobileUx(migrated.copyWith(widgetPalette: WidgetPalette.warmPaper));
      final exported = service.exportJson();
      service.deleteAll();
      expect(service.loadMobileUx().widgetPalette, WidgetPalette.chapelGreen);

      service.importJson(exported);
      expect(service.loadMobileUx().widgetPalette, WidgetPalette.warmPaper);
    });

    test('migrates v3 to v4 defaulting personalizePromptDismissed and prayerTapHintSeen to false and round-trips', () {
      final store = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': true,
            'osReminderEnabled': false,
            'focusPromptDismissed': false,
            'familiarity': 'beginner',
            'preferredDevotion': 'rosario',
            'widgetPalette': 'chapelGreen',
          },
          'version': 3,
        }),
      });

      final service = PersistenceService(store: store);
      final migrated = service.loadMobileUx();
      expect(migrated.personalizePromptDismissed, isFalse);
      expect(migrated.prayerTapHintSeen, isFalse);

      service.saveMobileUx(
        migrated.copyWith(
          personalizePromptDismissed: true,
          prayerTapHintSeen: true,
        ),
      );
      final reloaded = service.loadMobileUx();
      expect(reloaded.personalizePromptDismissed, isTrue);
      expect(reloaded.prayerTapHintSeen, isTrue);
    });

    test('migrates v4 to v5 preserving false or missing hapticsEnabled while existing true stays true', () {
      final omittedStore = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'osReminderEnabled': false,
            'focusPromptDismissed': false,
          },
          'version': 4,
        }),
      });
      expect(PersistenceService(store: omittedStore).loadMobileUx().hapticsEnabled, isFalse);

      final explicitFalseStore = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': false,
            'osReminderEnabled': false,
          },
          'version': 4,
        }),
      });
      expect(PersistenceService(store: explicitFalseStore).loadMobileUx().hapticsEnabled, isFalse);

      final explicitTrueStore = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': true,
            'osReminderEnabled': false,
          },
          'version': 4,
        }),
      });
      expect(PersistenceService(store: explicitTrueStore).loadMobileUx().hapticsEnabled, isTrue);
    });

    test('migrates v5 to v6 defaulting lastFeedbackPromptDate to null and round-trips', () {
      final store = MemoryStore({
        StorageKeys.mobileUx: jsonEncode({
          'state': {
            'hapticsEnabled': true,
            'osReminderEnabled': false,
          },
          'version': 5,
        }),
      });
      final service = PersistenceService(store: store);
      final migrated = service.loadMobileUx();
      expect(migrated.hapticsEnabled, isTrue);
      expect(migrated.lastFeedbackPromptDate, isNull);

      service.saveMobileUx(migrated.copyWith(lastFeedbackPromptDate: '2026-08-25'));
      expect(service.loadMobileUx().lastFeedbackPromptDate, '2026-08-25');
    });
  });

  group('shouldShowCompletionFeedbackPrompt', () {
    test('returns true initially, hides for 6 days, returns true at day 7', () {
      final now = DateTime.parse('2026-08-25T15:00:00Z');
      expect(shouldShowCompletionFeedbackPrompt(null, now), isTrue);
      expect(shouldShowCompletionFeedbackPrompt('', now), isTrue);
      expect(shouldShowCompletionFeedbackPrompt('invalid-date', now), isTrue);
      expect(shouldShowCompletionFeedbackPrompt('2026-08-25', now), isFalse);
      expect(shouldShowCompletionFeedbackPrompt('2026-08-19', now), isFalse);
      expect(shouldShowCompletionFeedbackPrompt('2026-08-18', now), isTrue);
    });
  });

  group('shouldTriggerStepHaptic (§6.5)', () {
    test('never triggers on Hail Mary beads and triggers only on mystery intros + closing', () {
      final steps = buildRosarySequence(MysteryType.gozosos);
      expect(steps, hasLength(73));

      final hapticSteps = steps.where(shouldTriggerStepHaptic).toList();
      // 5 mystery contemplations + 1 Salve Regina = 6 structural boundaries.
      expect(hapticSteps, hasLength(6));

      for (final step in steps) {
        if (step.type == PrayerStepType.threeHailMarys ||
            step.type == PrayerStepType.decadeHailMary) {
          expect(
            shouldTriggerStepHaptic(step),
            isFalse,
            reason: 'Hail Mary bead ${step.id} must never emit haptics',
          );
        }
      }
    });

    test('never triggers on small beads in São José or Lágrimas devotions', () {
      for (final step in buildSaoJoseSequence()) {
        if (step.type == PrayerStepType.decadeHailMary ||
            step.type == PrayerStepType.threeHailMarys) {
          expect(shouldTriggerStepHaptic(step), isFalse);
        }
      }
      for (final step in buildLagrimasSequence()) {
        if (step.type == PrayerStepType.decadeHailMary) {
          expect(shouldTriggerStepHaptic(step), isFalse);
        }
      }
    });

    test('hapticKindForStep classifies Ave beads as beadLight and mystery/closing as boundaryMedium', () {
      final steps = buildRosarySequence(MysteryType.gozosos);
      final intro = steps.firstWhere((s) => s.type == PrayerStepType.mysteryIntro);
      final hailMary = steps.firstWhere((s) => s.type == PrayerStepType.decadeHailMary);
      final salve = steps.firstWhere((s) => s.type == PrayerStepType.salveRegina);

      expect(hapticKindForStep(intro), PrayerHapticKind.boundaryMedium);
      expect(hapticKindForStep(hailMary), PrayerHapticKind.beadLight);
      expect(hapticKindForStep(salve), PrayerHapticKind.boundaryMedium);
    });
  });
}
