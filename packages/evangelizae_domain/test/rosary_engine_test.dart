/// Port of the web repository's `src/services/rosaryEngine.test.ts`.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  test('builds the complete 75-step Rosary for every mystery group', () {
    for (final mystery in MysteryType.values) {
      final steps = buildRosarySequence(mystery);
      expect(steps, hasLength(75));
      expect(steps.every((step) => step.totalSteps == 75), isTrue);
      expect(steps.first.id, 'intro-cross');
      expect(steps.first.prayerTextPt, 'Em nome do Pai, do Filho e do Espírito Santo. Amém.');
      expect(steps.first.prayerTextPt, isNot(contains('Oferecimento')));
      expect(steps[1].id, 'intro-offering');
      expect(steps[1].stepNumber, 2);
      expect(
        steps[1].prayerTextPt,
        'Divino Jesus, nós Vos oferecemos este terço que vamos rezar, meditando nos mistérios da Vossa redenção. Concedei-nos, por intercessão da Virgem Maria, Mãe de Deus e nossa Mãe, as virtudes que nos são necessárias para bem rezá-lo e a graça de ganharmos as indulgências desta santa devoção.',
      );
      expect(steps[73].id, 'closing-thanksgiving');
      expect(steps[73].stepNumber, 74);
      expect(
        steps[73].prayerTextPt,
        'Infinitas graças vos damos, soberana Rainha, pelos benefícios que todos os dias recebemos de vossas mãos liberais. Dignai-vos agora e para sempre tomar-nos debaixo de vosso poderoso amparo, e para mais vos obrigar, vos saudamos com uma Salve-Rainha.',
      );
      expect(steps.where((step) => step.type == PrayerStepType.decadeHailMary), hasLength(50));
      expect(steps.last.id, 'closing-salve-regina');
      expect(steps.last.titlePt, 'Salve-Rainha');
      expect(steps.last.type, PrayerStepType.salveRegina);
    }
  });

  test('isolates new Rosary prayers from São José and Lágrimas devotions', () {
    final saoJose = buildSaoJoseSequence();
    expect(saoJose, hasLength(64));
    expect(saoJose.any((s) => s.id == 'intro-offering' || s.id == 'closing-thanksgiving'), isFalse);
    expect(saoJose.any((s) => s.prayerTextPt.contains('Divino Jesus')), isFalse);
    expect(saoJose.any((s) => s.prayerTextPt.contains('Infinitas graças')), isFalse);
    expect(saoJose.first.id, 'intro-cross');
    expect(saoJose.last.id, 'closing-oremos');

    final lagrimas = buildLagrimasSequence();
    expect(lagrimas, hasLength(63));
    expect(lagrimas.any((s) => s.id == 'intro-offering' || s.id == 'closing-thanksgiving'), isFalse);
    expect(lagrimas.any((s) => s.prayerTextPt.contains('Divino Jesus')), isFalse);
    expect(lagrimas.any((s) => s.prayerTextPt.contains('Infinitas graças')), isFalse);
    expect(lagrimas.first.id, 'intro-opening');
    expect(lagrimas.last.id, 'closing-jac-2');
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
