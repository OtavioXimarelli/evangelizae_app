/// Port of the web repository's `src/services/rosaryProgress.test.ts`.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  test('classifies the opening steps', () {
    final steps = buildRosarySequence(MysteryType.gloriosos);
    expect(steps, hasLength(75));
    final first = getRosaryProgress(steps.first);
    expect(first.phase, RosaryPhase.opening);
    expect(first.stepNumber, 1);
    expect(first.totalSteps, 75);
    final offering = getRosaryProgress(steps[1]);
    expect(offering.phase, RosaryPhase.opening);
    expect(offering.stepNumber, 2);
    expect(offering.decadeNumber, isNull);
    final fourth = getRosaryProgress(steps[3]);
    expect(fourth.phase, RosaryPhase.opening);
    expect(fourth.stepNumber, 4);
    expect(fourth.decadeNumber, isNull);
  });

  test('numbers the opening Hail Marys one to three', () {
    final steps = buildRosarySequence(MysteryType.gozosos);
    expect(getRosaryProgress(steps[4]).openingHailMary, 1);
    expect(getRosaryProgress(steps[5]).openingHailMary, 2);
    expect(getRosaryProgress(steps[6]).openingHailMary, 3);
  });

  test('tracks decade and bead for every decade step of all mystery groups', () {
    for (final type in MysteryType.values) {
      final steps = buildRosarySequence(type);
      for (var decade = 1; decade <= 5; decade += 1) {
        final start = 8 + (decade - 1) * 13;
        final intro = getRosaryProgress(steps[start]);
        expect(intro.phase, RosaryPhase.decades);
        expect(intro.decadeNumber, decade);
        final ourFather = getRosaryProgress(steps[start + 1]);
        expect(ourFather.phase, RosaryPhase.decades);
        expect(ourFather.decadeNumber, decade);
        final firstBead = getRosaryProgress(steps[start + 2]);
        expect(firstBead.decadeNumber, decade);
        expect(firstBead.beadInDecade, 1);
        final lastBead = getRosaryProgress(steps[start + 11]);
        expect(lastBead.decadeNumber, decade);
        expect(lastBead.beadInDecade, 10);
        final glory = getRosaryProgress(steps[start + 12]);
        expect(glory.phase, RosaryPhase.decades);
        expect(glory.decadeNumber, decade);
        expect(glory.beadInDecade, isNull);
      }
    }
  });

  test('classifies the final steps as closing', () {
    final steps = buildRosarySequence(MysteryType.dolorosos);
    final thanksgiving = getRosaryProgress(steps[73]);
    expect(thanksgiving.phase, RosaryPhase.closing);
    expect(thanksgiving.stepNumber, 74);
    expect(thanksgiving.totalSteps, 75);
    final closing = getRosaryProgress(steps[74]);
    expect(closing.phase, RosaryPhase.closing);
    expect(closing.stepNumber, 75);
    expect(closing.totalSteps, 75);
  });
}
