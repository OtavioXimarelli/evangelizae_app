/// Phase 4 domain tests: mobile UX preferences persistence (`evangelizae-mobile-ux`
/// v1) and structural haptic boundary rules (`MOBILE_PORT_GUIDE.md` §6.5).
library;

import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  group('MobileUxPreferences persistence', () {
    test('defaults haptics and OS reminder to false', () {
      final store = MemoryStore();
      final service = PersistenceService(store: store);
      final ux = service.loadMobileUx();

      expect(ux.hapticsEnabled, isFalse);
      expect(ux.osReminderEnabled, isFalse);
      expect(ux.focusPromptDismissed, isFalse);
      expect(store.keys(), isEmpty);
    });

    test('round-trips under evangelizae-mobile-ux v1 and participates in export/delete', () {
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
        ),
      );

      final reloaded = PersistenceService(store: store).loadMobileUx();
      expect(reloaded.hapticsEnabled, isTrue);
      expect(reloaded.osReminderEnabled, isTrue);
      expect(reloaded.focusPromptDismissed, isTrue);

      final exported = jsonDecode(service.exportJson()) as Map<String, Object?>;
      final data = exported['data'] as Map<String, Object?>;
      expect(data.containsKey('evangelizae-mobile-ux'), isTrue);
      expect(data.containsKey('evangelizae-preferences'), isFalse);

      service.deleteAll();
      expect(PersistenceService(store: store).loadMobileUx().hapticsEnabled, isFalse);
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
  });
}
