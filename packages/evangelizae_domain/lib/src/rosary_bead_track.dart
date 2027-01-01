/// Pure-Dart bead track topology for any canonical or future devotion
/// sequence (`buildRosarySequence`, `buildSaoJoseSequence`,
/// `buildLagrimasSequence`, or any custom `List<RosaryStep>`).
///
/// Maps every prayer step to its physical bead shape, run position, landmark
/// label, and structural progress segments without hardcoding devotion enums
/// or group counts.
library;

import 'rosary_engine.dart';

/// Physical bead shape rendered along the prayer rail.
enum RosaryBeadShape {
  crucifix,
  largePater,
  smallAve,
  mysteryMedallion,
  chainSpacer,
  centerMedal,
}

/// Metadata for a single bead/step on the tactile prayer rail.
class RosaryBeadNode {
  const RosaryBeadNode({
    required this.stepIndex,
    required this.shape,
    required this.labelPt,
    this.groupNumber,
    this.indexInRun,
    this.runLength,
    this.emblemText,
  });

  /// 0-based index into the originating `List<RosaryStep>`.
  final int stepIndex;

  /// Physical bead shape to draw at this position.
  final RosaryBeadShape shape;

  /// Decade or group number when inside a grouped section, otherwise null.
  final int? groupNumber;

  /// 1-based position within a contiguous run of matching steps (when > 0).
  final int? indexInRun;

  /// Total length of the contiguous run containing this step (when > 0).
  final int? runLength;

  /// Quiet human-facing landmark caption shown beneath the central cradle.
  final String labelPt;

  /// Optional short emblem rendered inside a medallion or large bead (e.g. 'I').
  final String? emblemText;
}

/// A structural segment of the segmented progress bar (opening, group, closing).
class RosaryTrackSegment {
  const RosaryTrackSegment({
    required this.startIndex,
    required this.endIndex,
    this.groupNumber,
  });

  /// Inclusive 0-based start index of this segment.
  final int startIndex;

  /// Inclusive 0-based end index of this segment.
  final int endIndex;

  /// 1-based group/decade number, or null for opening and closing segments.
  final int? groupNumber;

  int get length => endIndex - startIndex + 1;
}

/// Complete bead track and structural segments derived from a step sequence.
class RosaryBeadTrack {
  const RosaryBeadTrack({
    required this.nodes,
    required this.segments,
  });

  final List<RosaryBeadNode> nodes;
  final List<RosaryTrackSegment> segments;
}

String _toRoman(int n) {
  const numerals = <int, String>{
    1: 'I',
    2: 'II',
    3: 'III',
    4: 'IV',
    5: 'V',
    6: 'VI',
    7: 'VII',
    8: 'VIII',
    9: 'IX',
    10: 'X',
    11: 'XI',
    12: 'XII',
    13: 'XIII',
    14: 'XIV',
    15: 'XV',
  };
  return numerals[n] ?? '$n';
}

/// Builds a generic [RosaryBeadTrack] for any ordered list of [RosaryStep]s.
///
/// Works identically for the Holy Rosary, Terço de São José, Coroa das
/// Lágrimas, and any future chaplet or devotion that emits [RosaryStep]s.
RosaryBeadTrack buildRosaryBeadTrack(List<RosaryStep> steps) {
  if (steps.isEmpty) {
    return const RosaryBeadTrack(nodes: [], segments: []);
  }

  // Pre-compute contiguous run lengths & 1-based positions for steps sharing
  // the same (type, decadeNumber).
  final runPos = List<int>.filled(steps.length, 1);
  final runLen = List<int>.filled(steps.length, 1);

  var runStart = 0;
  while (runStart < steps.length) {
    final s = steps[runStart];
    var runEnd = runStart;
    while (runEnd + 1 < steps.length &&
        steps[runEnd + 1].type == s.type &&
        steps[runEnd + 1].decadeNumber == s.decadeNumber) {
      runEnd++;
    }
    final length = runEnd - runStart + 1;
    for (var j = runStart; j <= runEnd; j++) {
      runPos[j] = j - runStart + 1;
      runLen[j] = length;
    }
    runStart = runEnd + 1;
  }

  // Build bead nodes.
  final nodes = <RosaryBeadNode>[];
  for (var i = 0; i < steps.length; i++) {
    final step = steps[i];
    final pos = runPos[i];
    final len = runLen[i];
    final g = step.decadeNumber;

    late final RosaryBeadShape shape;
    late final String labelPt;
    String? emblemText;

    switch (step.type) {
      case PrayerStepType.signOfCross:
        shape = RosaryBeadShape.crucifix;
        labelPt = step.id == 'intro-offering'
            ? 'Oferecimento · No Crucifixo'
            : 'No Crucifixo';
      case PrayerStepType.creed:
        shape = RosaryBeadShape.crucifix;
        labelPt = 'Credo · No Crucifixo';
      case PrayerStepType.ourFatherPope:
        shape = RosaryBeadShape.largePater;
        labelPt = 'Conta maior · Pai Nosso';
      case PrayerStepType.threeHailMarys:
        shape = RosaryBeadShape.smallAve;
        labelPt = 'Ave Maria $pos de $len';
      case PrayerStepType.gloryBeFatima:
        shape = RosaryBeadShape.chainSpacer;
        labelPt = 'Glória ao Pai';
      case PrayerStepType.mysteryIntro:
        final followedByOurFather =
            i + 1 < steps.length && steps[i + 1].type == PrayerStepType.decadeOurFather;
        if (followedByOurFather) {
          shape = RosaryBeadShape.mysteryMedallion;
          emblemText = g != null ? _toRoman(g) : null;
          labelPt = g != null ? '$gº mistério' : 'Mistério';
        } else {
          shape = RosaryBeadShape.largePater;
          emblemText = g != null ? _toRoman(g) : null;
          labelPt = g != null ? 'Conta maior · $gº grupo' : 'Conta maior';
        }
      case PrayerStepType.decadeOurFather:
        shape = RosaryBeadShape.largePater;
        labelPt = 'Conta maior · Pai Nosso';
      case PrayerStepType.decadeHailMary:
        shape = RosaryBeadShape.smallAve;
        labelPt = step.titlePt.startsWith('Ave Maria')
            ? 'Ave Maria $pos de $len'
            : '$posª de $len contas';
      case PrayerStepType.decadeGloryFatima:
        if (g == null && len > 1) {
          shape = RosaryBeadShape.largePater;
          labelPt = 'Conta maior $pos de $len';
        } else {
          shape = RosaryBeadShape.chainSpacer;
          labelPt = 'Glória ao Pai';
        }
      case PrayerStepType.salveRegina:
        shape = RosaryBeadShape.centerMedal;
        labelPt = step.id == 'closing-thanksgiving'
            ? 'Agradecimento · Na Medalha'
            : 'Na Medalha';
    }

    final isRepeatingBead = step.type == PrayerStepType.threeHailMarys ||
        step.type == PrayerStepType.decadeHailMary ||
        (step.type == PrayerStepType.decadeGloryFatima && g == null && len > 1);

    nodes.add(RosaryBeadNode(
      stepIndex: i,
      shape: shape,
      groupNumber: g,
      indexInRun: isRepeatingBead && len > 1 ? pos : null,
      runLength: isRepeatingBead && len > 1 ? len : null,
      labelPt: labelPt,
      emblemText: emblemText,
    ));
  }

  // Build structural segments: opening (before first grouped step), each
  // contiguous groupNumber run, closing (after last grouped step).
  var firstGroupIdx = -1;
  var lastGroupIdx = -1;
  for (var i = 0; i < steps.length; i++) {
    if (steps[i].decadeNumber != null) {
      if (firstGroupIdx == -1) firstGroupIdx = i;
      lastGroupIdx = i;
    }
  }

  String segmentKeyAt(int i) {
    final g = steps[i].decadeNumber;
    if (g != null) return 'group:$g';
    if (firstGroupIdx == -1 || i < firstGroupIdx) return 'opening';
    if (i > lastGroupIdx) return 'closing';
    // Ungrouped transition step between groups stays grouped under its own span.
    return 'between:$i';
  }

  final segments = <RosaryTrackSegment>[];
  var segStart = 0;
  var segKey = segmentKeyAt(0);
  for (var i = 1; i < steps.length; i++) {
    final nextKey = segmentKeyAt(i);
    if (nextKey != segKey) {
      segments.add(RosaryTrackSegment(
        startIndex: segStart,
        endIndex: i - 1,
        groupNumber: steps[segStart].decadeNumber,
      ));
      segStart = i;
      segKey = nextKey;
    }
  }
  segments.add(RosaryTrackSegment(
    startIndex: segStart,
    endIndex: steps.length - 1,
    groupNumber: steps[segStart].decadeNumber,
  ));

  return RosaryBeadTrack(nodes: nodes, segments: segments);
}
