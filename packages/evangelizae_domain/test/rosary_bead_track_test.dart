import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  test('empty sequence yields empty track', () {
    final track = buildRosaryBeadTrack(const []);
    expect(track.nodes, isEmpty);
    expect(track.segments, isEmpty);
  });

  test('Rosario maps all 75 steps to physical beads and 7 segments', () {
    final steps = buildDevotionSequence(
      DevotionType.rosario,
      mysteryType: MysteryType.gozosos,
    );
    expect(steps.length, 75);

    final track = buildRosaryBeadTrack(steps);
    expect(track.nodes.length, 75);
    expect(track.segments.length, 7); // opening + 5 decades + closing

    // Opening
    expect(track.nodes[0].shape, RosaryBeadShape.crucifix);
    expect(track.nodes[0].labelPt, 'No Crucifixo');
    expect(track.nodes[0].indexInRun, isNull);
    expect(track.nodes[0].runLength, isNull);
    expect(track.nodes[1].shape, RosaryBeadShape.crucifix);
    expect(track.nodes[1].labelPt, 'Oferecimento · No Crucifixo');
    expect(track.nodes[1].indexInRun, isNull);
    expect(track.nodes[1].runLength, isNull);
    expect(track.nodes[2].shape, RosaryBeadShape.crucifix);
    expect(track.nodes[2].labelPt, 'Credo · No Crucifixo');
    expect(track.nodes[3].shape, RosaryBeadShape.largePater);
    expect(track.nodes[3].labelPt, 'Conta maior · Pai Nosso');

    for (var k = 0; k < 3; k++) {
      expect(track.nodes[4 + k].shape, RosaryBeadShape.smallAve);
      expect(track.nodes[4 + k].labelPt, 'Ave Maria ${k + 1} de 3');
      expect(track.nodes[4 + k].indexInRun, k + 1);
      expect(track.nodes[4 + k].runLength, 3);
    }

    expect(track.nodes[7].shape, RosaryBeadShape.chainSpacer);
    expect(track.nodes[7].labelPt, 'Glória ao Pai');

    // First decade
    expect(track.nodes[8].shape, RosaryBeadShape.mysteryMedallion);
    expect(track.nodes[8].emblemText, 'I');
    expect(track.nodes[8].labelPt, '1º mistério');

    expect(track.nodes[9].shape, RosaryBeadShape.largePater);
    expect(track.nodes[9].labelPt, 'Conta maior · Pai Nosso');

    for (var k = 0; k < 10; k++) {
      expect(track.nodes[10 + k].shape, RosaryBeadShape.smallAve);
      expect(track.nodes[10 + k].labelPt, 'Ave Maria ${k + 1} de 10');
      expect(track.nodes[10 + k].groupNumber, 1);
    }

    expect(track.nodes[20].shape, RosaryBeadShape.chainSpacer);
    expect(track.nodes[20].labelPt, 'Glória ao Pai');

    // Closing
    expect(track.nodes[73].shape, RosaryBeadShape.centerMedal);
    expect(track.nodes[73].labelPt, 'Agradecimento · Na Medalha');
    expect(track.nodes[73].indexInRun, isNull);
    expect(track.nodes[73].runLength, isNull);
    expect(track.nodes[74].shape, RosaryBeadShape.centerMedal);
    expect(track.nodes[74].labelPt, 'Na Medalha');
    expect(track.nodes[74].indexInRun, isNull);
    expect(track.nodes[74].runLength, isNull);

    // Segments check
    expect(track.segments.first.startIndex, 0);
    expect(track.segments.first.endIndex, 7);
    expect(track.segments.first.groupNumber, isNull);
    expect(track.segments[1].groupNumber, 1);
    expect(track.segments[5].groupNumber, 5);
    expect(track.segments.last.startIndex, 73);
    expect(track.segments.last.endIndex, 74);
    expect(track.segments.last.groupNumber, isNull);
  });

  test('Sao Jose maps all 64 steps with largePater intros and 7 segments', () {
    final steps = buildDevotionSequence(DevotionType.saoJose);
    expect(steps.length, 64);

    final track = buildRosaryBeadTrack(steps);
    expect(track.nodes.length, 64);
    expect(track.segments.length, 7); // opening + 5 groups + closing

    expect(track.nodes[0].shape, RosaryBeadShape.crucifix);
    expect(track.nodes[6].shape, RosaryBeadShape.largePater);
    expect(track.nodes[6].emblemText, 'I');
    expect(track.nodes[6].labelPt, 'Conta maior · 1º grupo');

    for (var k = 0; k < 10; k++) {
      expect(track.nodes[7 + k].shape, RosaryBeadShape.smallAve);
      expect(track.nodes[7 + k].labelPt, '${k + 1}ª de 10 contas');
    }

    expect(track.nodes[63].shape, RosaryBeadShape.centerMedal);
    expect(track.nodes[63].labelPt, 'Na Medalha');
  });

  test('Lagrimas maps all 63 steps with 7 groups, 3 closing paters and 9 segments', () {
    final steps = buildDevotionSequence(DevotionType.lagrimas);
    expect(steps.length, 63);

    final track = buildRosaryBeadTrack(steps);
    expect(track.nodes.length, 63);
    expect(track.segments.length, 9); // opening + 7 groups + closing

    // Group 1 intro + 7 small beads
    expect(track.nodes[1].shape, RosaryBeadShape.largePater);
    expect(track.nodes[1].emblemText, 'I');
    for (var k = 0; k < 7; k++) {
      expect(track.nodes[2 + k].shape, RosaryBeadShape.smallAve);
      expect(track.nodes[2 + k].labelPt, '${k + 1}ª de 7 contas');
    }

    // 3 closing large beads (indices 57, 58, 59)
    for (var k = 0; k < 3; k++) {
      expect(track.nodes[57 + k].shape, RosaryBeadShape.largePater);
      expect(track.nodes[57 + k].labelPt, 'Conta maior ${k + 1} de 3');
    }

    expect(track.nodes[62].shape, RosaryBeadShape.centerMedal);
  });

  test('generic custom chaplet (3 groups of 5 beads) builds cleanly', () {
    final steps = <RosaryStep>[];
    var num = 1;
    void add(String id, PrayerStepType type, String title, {int? g, int? bead}) {
      steps.add(RosaryStep(
        id: id,
        stepNumber: num++,
        totalSteps: 20,
        type: type,
        titlePt: title,
        titleEn: title,
        prayerTextPt: title,
        prayerTextEn: title,
        decadeNumber: g,
        beadInDecade: bead,
      ));
    }

    add('open', PrayerStepType.signOfCross, 'Sinal da Cruz');
    for (var g = 1; g <= 3; g++) {
      add('g$g-intro', PrayerStepType.mysteryIntro, 'Grupo $g', g: g);
      for (var b = 1; b <= 5; b++) {
        add('g$g-b$b', PrayerStepType.decadeHailMary, 'Jaculatória $b', g: g, bead: b);
      }
    }
    add('close', PrayerStepType.salveRegina, 'Encerramento');

    final track = buildRosaryBeadTrack(steps);
    expect(track.nodes.length, 20);
    expect(track.segments.length, 5); // opening + 3 groups + closing
    expect(track.nodes[0].shape, RosaryBeadShape.crucifix);
    expect(track.nodes[1].shape, RosaryBeadShape.largePater);
    expect(track.nodes[1].emblemText, 'I');
    expect(track.nodes[2].labelPt, '1ª de 5 contas');
    expect(track.nodes[6].labelPt, '5ª de 5 contas');
    expect(track.nodes[13].emblemText, 'III');
    expect(track.nodes[19].shape, RosaryBeadShape.centerMedal);
  });
}
