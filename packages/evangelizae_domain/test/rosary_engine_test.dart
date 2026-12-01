/// Port of the web repository's `src/services/rosaryEngine.test.ts`.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  test('builds the complete 73-step Rosary for every mystery group', () {
    for (final mystery in MysteryType.values) {
      final steps = buildRosarySequence(mystery);
      expect(steps, hasLength(73));
      expect(steps.every((step) => step.totalSteps == 73), isTrue);
      expect(steps.where((step) => step.type == PrayerStepType.decadeHailMary), hasLength(50));
      expect(steps.last.type, PrayerStepType.salveRegina);
    }
  });

  test('keeps the Rosary identical through the devotion abstraction', () {
    for (final mystery in MysteryType.values) {
      final viaDevotion = buildDevotionSequence(DevotionType.rosario, mysteryType: mystery);
      final direct = buildRosarySequence(mystery);
      expect(viaDevotion.length, direct.length);
      for (var i = 0; i < direct.length; i++) {
        expect(viaDevotion[i].id, direct[i].id);
        expect(viaDevotion[i].stepNumber, direct[i].stepNumber);
        expect(viaDevotion[i].type, direct[i].type);
        expect(viaDevotion[i].prayerTextPt, direct[i].prayerTextPt);
        expect(viaDevotion[i].mystery?.namePt, direct[i].mystery?.namePt);
      }
    }
  });

  test('uses complete canonical repeated prayers', () {
    final steps = buildRosarySequence(MysteryType.gloriosos);
    for (final step in steps.where((item) => item.type == PrayerStepType.decadeOurFather)) {
      expect(step.prayerTextPt, RosaryPrayers.ourFatherPt);
      expect(step.latinText, RosaryPrayers.ourFatherLa);
    }
    for (final step in steps.where((item) => item.type == PrayerStepType.decadeHailMary)) {
      expect(step.prayerTextPt, RosaryPrayers.hailMaryPt);
      expect(step.latinText, RosaryPrayers.hailMaryLa);
    }
  });

  test('keeps Scripture and the contemplative fruit from being repeated in the same step', () {
    final introductions =
        buildRosarySequence(MysteryType.gloriosos).where((step) => step.type == PrayerStepType.mysteryIntro);
    expect(introductions, hasLength(5));
    for (final step in introductions) {
      expect(step.prayerTextPt, startsWith('Palavra de Deus:'));
      expect(step.prayerTextPt, isNot(contains('Fruto da contemplação')));
      expect(step.mystery?.fruitPt, isNotEmpty);
    }
  });

  test('maps weekdays to the traditional daily mysteries', () {
    expect(getDailyMysteryType(DateTime.utc(2026, 8, 17)), MysteryType.gozosos);
    expect(getDailyMysteryType(DateTime.utc(2026, 8, 18)), MysteryType.dolorosos);
    expect(getDailyMysteryType(DateTime.utc(2026, 8, 19)), MysteryType.gloriosos);
    expect(getDailyMysteryType(DateTime.utc(2026, 8, 20)), MysteryType.luminosos);
  });
}
