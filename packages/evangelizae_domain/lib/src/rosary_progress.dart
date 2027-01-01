/// Human-facing progress metadata for a single step of the canonical
/// sequence — port of the web repository's `src/services/rosaryProgress.ts`.
/// Pure presentation data: it never changes the 75-step semantics of the
/// engine.
library;

import 'rosary_engine.dart';

enum RosaryPhase { opening, decades, closing }

const _openingTypes = {
  PrayerStepType.signOfCross,
  PrayerStepType.creed,
  PrayerStepType.ourFatherPope,
  PrayerStepType.threeHailMarys,
  PrayerStepType.gloryBeFatima,
};

class RosaryProgress {
  const RosaryProgress({
    required this.phase,
    required this.stepNumber,
    required this.totalSteps,
    this.decadeNumber,
    this.beadInDecade,
    this.openingHailMary,
  });

  /// Where the step sits in the Rosary structure.
  final RosaryPhase phase;

  /// 1-based step number within the 75-step sequence.
  final int stepNumber;

  /// Total steps of the sequence (75).
  final int totalSteps;

  /// 1–5, only while inside a decade.
  final int? decadeNumber;

  /// 1–10, only on the decade Hail Mary steps.
  final int? beadInDecade;

  /// 1–3, only on the opening Hail Mary steps.
  final int? openingHailMary;
}

/// Derives progress metadata from a single step of the canonical sequence
/// built by [buildRosarySequence] (or the devotion builders).
RosaryProgress getRosaryProgress(RosaryStep step, [DevotionType devotion = DevotionType.rosario]) {
  if (devotion != DevotionType.rosario) {
    final openingCount = devotion == DevotionType.saoJose ? 6 : 1; // cross, creed, OF, 3 HM | opening prayer
    const closingCount = 3; // glory, litany, oremos | closing prayer + 2 jaculatories
    final phase = step.stepNumber <= openingCount
        ? RosaryPhase.opening
        : step.stepNumber > step.totalSteps - closingCount
            ? RosaryPhase.closing
            : RosaryPhase.decades;
    int? decadeNumber;
    int? beadInDecade;
    if (phase == RosaryPhase.decades) {      // group size: sao_jose 11 (1 large + 10 small), lagrimas 8 (1 large + 7 small)
      final groupSize = devotion == DevotionType.saoJose ? 11 : 8;
      final group = (step.stepNumber - openingCount - 1) ~/ groupSize + 1;
      final bead = (step.stepNumber - openingCount - 1) % groupSize + 1;
      decadeNumber = group > (devotion == DevotionType.saoJose ? 5 : 7) ? (devotion == DevotionType.saoJose ? 5 : 7) : group;
      beadInDecade = bead; // bead 1 = large bead
    }
    return RosaryProgress(
      phase: phase,
      stepNumber: step.stepNumber,
      totalSteps: step.totalSteps,
      decadeNumber: decadeNumber,
      beadInDecade: beadInDecade,
    );
  }
  final phase = step.type == PrayerStepType.salveRegina
      ? RosaryPhase.closing
      : _openingTypes.contains(step.type)
          ? RosaryPhase.opening
          : RosaryPhase.decades;
  // Parse the opening Hail Mary index from its id (intro-hail-mary-1..3),
  // falling back to the 75-step offset if a synthetic step omits the suffix.
  int? openingHailMary;
  if (step.type == PrayerStepType.threeHailMarys) {
    openingHailMary = int.tryParse(step.id.split('-').last) ?? (step.stepNumber - 4);
  }
  return RosaryProgress(
    phase: phase,
    stepNumber: step.stepNumber,
    totalSteps: step.totalSteps,
    decadeNumber: phase == RosaryPhase.decades ? step.decadeNumber : null,
    beadInDecade: step.type == PrayerStepType.decadeHailMary ? step.beadInDecade : null,
    openingHailMary: openingHailMary,
  );
}
