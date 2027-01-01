/// The complete guided Rosary — originally ported from the web repository's
/// `src/services/rosaryEngine.ts` and updated for mobile (`EVG-000`). The
/// 75-step semantics are the spiritual and technical heart of the product:
/// never remove prayers or steps to simplify implementation (see
/// `MOBILE_PORT_GUIDE.md` §4).
library;

import 'devotions/lagrimas.dart';
import 'devotions/sao_jose.dart';

enum MysteryType { gozosos, luminosos, dolorosos, gloriosos }

const mysteryTypeNames = {
  MysteryType.gozosos: 'gozosos',
  MysteryType.luminosos: 'luminosos',
  MysteryType.dolorosos: 'dolorosos',
  MysteryType.gloriosos: 'gloriosos',
};

/// A prayer devotion supported by the app. The 5-decade Rosary is one
/// devotion among several; each devotion owns its own step builder and
/// progress model. JSON names keep the web storage contract (`sao_jose`,
/// `lagrimas`).
enum DevotionType { rosario, saoJose, lagrimas }

const devotionTypeNames = {
  DevotionType.rosario: 'rosario',
  DevotionType.saoJose: 'sao_jose',
  DevotionType.lagrimas: 'lagrimas',
};

class DevotionDefinition {
  const DevotionDefinition({required this.id, required this.segments, required this.hasMysteries});

  final DevotionType id;
  final int segments;
  final bool hasMysteries;
}

class DecadeMystery {
  const DecadeMystery({
    required this.decadeNumber,
    required this.namePt,
    required this.nameEn,
    required this.scripturePt,
    required this.scriptureEn,
    required this.fruitPt,
    required this.fruitEn,
    this.meditationPt,
    this.meditationEn,
  });

  /// Optional meditation text for the decade (content supplied later).
  final String? meditationPt;
  final String? meditationEn;

  final int decadeNumber;
  final String namePt;
  final String nameEn;
  final String scripturePt;
  final String scriptureEn;
  final String fruitPt;
  final String fruitEn;
}

class RosaryMysteryGroup {
  const RosaryMysteryGroup({
    required this.type,
    required this.titlePt,
    required this.titleEn,
    required this.daysPt,
    required this.daysEn,
    required this.decades,
  });

  final MysteryType type;
  final String titlePt;
  final String titleEn;
  final String daysPt;
  final String daysEn;
  final List<DecadeMystery> decades;
}

enum PrayerStepType {
  signOfCross,
  creed,
  ourFatherPope,
  threeHailMarys,
  gloryBeFatima,
  mysteryIntro,
  decadeOurFather,
  decadeHailMary,
  decadeGloryFatima,
  salveRegina,
}

const prayerStepTypeNames = {
  PrayerStepType.signOfCross: 'sign_of_cross',
  PrayerStepType.creed: 'creed',
  PrayerStepType.ourFatherPope: 'our_father_pope',
  PrayerStepType.threeHailMarys: 'three_hail_marys',
  PrayerStepType.gloryBeFatima: 'glory_be_fatima',
  PrayerStepType.mysteryIntro: 'mystery_intro',
  PrayerStepType.decadeOurFather: 'decade_our_father',
  PrayerStepType.decadeHailMary: 'decade_hail_mary',
  PrayerStepType.decadeGloryFatima: 'decade_glory_fatima',
  PrayerStepType.salveRegina: 'salve_regina',
};

class RosaryStep {
  const RosaryStep({
    required this.id,
    required this.stepNumber,
    required this.totalSteps,
    required this.type,
    required this.titlePt,
    required this.titleEn,
    required this.prayerTextPt,
    required this.prayerTextEn,
    this.latinText,
    this.decadeNumber,
    this.beadInDecade,
    this.mystery,
  });

  final String id;
  final int stepNumber;
  final int totalSteps;
  final PrayerStepType type;
  final String titlePt;
  final String titleEn;
  final String prayerTextPt;
  final String prayerTextEn;
  final String? latinText;
  final int? decadeNumber;
  final int? beadInDecade; // 1 to 10
  final DecadeMystery? mystery;
}

class RosaryPrayers {
  const RosaryPrayers._();

  static const String ourFatherPt =
      'Pai Nosso que estais nos céus, santificado seja o vosso nome; venha a nós o vosso reino; seja feita a vossa vontade, assim na terra como no céu. O pão nosso de cada dia nos dai hoje; perdoai-nos as nossas ofensas, assim como nós perdoamos a quem nos tem ofendido; e não nos deixeis cair em tentação, mas livrai-nos do mal. Amém.';
  static const String ourFatherEn =
      'Our Father, who art in heaven, hallowed be Thy name; Thy kingdom come; Thy will be done on earth as it is in heaven. Give us this day our daily bread; and forgive us our trespasses as we forgive those who trespass against us; and lead us not into temptation, but deliver us from evil. Amen.';
  static const String ourFatherLa =
      'Pater noster, qui es in caelis, sanctificetur nomen tuum. Adveniat regnum tuum. Fiat voluntas tua, sicut in caelo et in terra. Panem nostrum quotidianum da nobis hodie, et dimitte nobis debita nostra, sicut et nos dimittimus debitoribus nostris. Et ne nos inducas in tentationem, sed libera nos a malo. Amen.';
  static const String hailMaryPt =
      'Ave Maria, cheia de graça, o Senhor é convosco; bendita sois vós entre as mulheres e bendito é o fruto do vosso ventre, Jesus. Santa Maria, Mãe de Deus, rogai por nós, pecadores, agora e na hora da nossa morte. Amém.';
  static const String hailMaryEn =
      'Hail Mary, full of grace, the Lord is with thee; blessed art thou among women, and blessed is the fruit of thy womb, Jesus. Holy Mary, Mother of God, pray for us sinners, now and at the hour of our death. Amen.';
  static const String hailMaryLa =
      'Ave Maria, gratia plena, Dominus tecum. Benedicta tu in mulieribus, et benedictus fructus ventris tui, Iesus. Sancta Maria, Mater Dei, ora pro nobis peccatoribus, nunc et in hora mortis nostrae. Amen.';
  static const String gloryFatimaPt =
      'Glória ao Pai, ao Filho e ao Espírito Santo. Como era no princípio, agora e sempre. Amém.\n\nOração de Fátima: Ó meu Jesus, perdoai-nos, livrai-nos do fogo do inferno; levai as almas todas para o Céu e socorrei principalmente as que mais precisarem da vossa misericórdia.';
  static const String gloryFatimaEn =
      'Glory be to the Father, and to the Son, and to the Holy Spirit. As it was in the beginning, is now, and ever shall be, world without end. Amen.\n\nFatima Prayer: O my Jesus, forgive us our sins, save us from the fires of hell, lead all souls to Heaven, especially those most in need of Thy mercy.';
  static const String gloryLa =
      'Gloria Patri, et Filio, et Spiritui Sancto. Sicut erat in principio, et nunc, et semper, et in saecula saeculorum. Amen.';
  static const String rosaryOfferingPt =
      'Divino Jesus, nós Vos oferecemos este terço que vamos rezar, meditando nos mistérios da Vossa redenção. Concedei-nos, por intercessão da Virgem Maria, Mãe de Deus e nossa Mãe, as virtudes que nos são necessárias para bem rezá-lo e a graça de ganharmos as indulgências desta santa devoção.';
  static const String rosaryThanksgivingPt =
      'Infinitas graças vos damos, soberana Rainha, pelos benefícios que todos os dias recebemos de vossas mãos liberais. Dignai-vos agora e para sempre tomar-nos debaixo de vosso poderoso amparo, e para mais vos obrigar, vos saudamos com uma Salve-Rainha.';
}

// Coverage ignore is not needed: keep names exportable for tests.

const Map<MysteryType, RosaryMysteryGroup> rosaryMysteries = {
  MysteryType.gozosos: RosaryMysteryGroup(
    type: MysteryType.gozosos,
    titlePt: 'Mistérios Gozosos (A Encarnação)',
    titleEn: 'Joyful Mysteries (The Incarnation)',
    daysPt: 'segunda-feira e sábado',
    daysEn: 'Monday & Saturday',
    decades: [
      DecadeMystery(
        decadeNumber: 1,
        namePt: 'A Anunciação do Anjo a Nossa Senhora',
        nameEn: 'The Annunciation of the Angel to Mary',
        scripturePt:
            'E o Anjo disse-lhe: "Não temas, Maria, pois encontraste graça diante de Deus. Eis que conceberás e darás à luz um filho..." (Lc 1, 30-31)',
        scriptureEn:
            'And the angel said to her, "Do not be afraid, Mary, for you have found favor with God..." (Lk 1:30-31)',
        fruitPt: 'A humildade cristã',
        fruitEn: 'Christian Humility',
      ),
      DecadeMystery(
        decadeNumber: 2,
        namePt: 'A Visitação de Nossa Senhora a Santa Isabel',
        nameEn: 'The Visitation of Mary to St. Elizabeth',
        scripturePt:
            'E aconteceu que, apenas Isabel ouviu a saudação de Maria, a criança exultou no seu seio... (Lc 1, 41)',
        scriptureEn:
            'And when Elizabeth heard the greeting of Mary, the baby leaped in her womb... (Lk 1:41)',
        fruitPt: 'A caridade para com o próximo',
        fruitEn: 'Fraternal Charity',
      ),
      DecadeMystery(
        decadeNumber: 3,
        namePt: 'O Nascimento de Nosso Senhor Jesus Cristo em Belém',
        nameEn: 'The Nativity of Our Lord Jesus Christ',
        scripturePt:
            'E deu à luz o seu filho primogênito, envolveu-o em panos e deitou-o numa manjedoura... (Lc 2, 7)',
        scriptureEn:
            'And she gave birth to her firstborn son and wrapped him in swaddling cloths and laid him in a manger... (Lk 2:7)',
        fruitPt: 'O desapego das coisas do mundo',
        fruitEn: 'Detachment from worldly things',
      ),
      DecadeMystery(
        decadeNumber: 4,
        namePt: 'A Apresentação do Menino Jesus no Templo',
        nameEn: 'The Presentation of the Child Jesus in the Temple',
        scripturePt:
            'E Simeão abençoou-os e disse a Maria: "Uma espada de dor trespassará a tua alma..." (Lc 2, 34-35)',
        scriptureEn:
            'And Simeon blessed them and said to Mary his mother: "A sword will pierce through your own soul also..." (Lk 2:34-35)',
        fruitPt: 'A obediência e a pureza',
        fruitEn: 'Obedience and Purity of Heart',
      ),
      DecadeMystery(
        decadeNumber: 5,
        namePt: 'O Encontro do Menino Jesus no Templo entre os Doutores',
        nameEn: 'The Finding of the Child Jesus in the Temple',
        scripturePt:
            'E decorridos três dias, encontraram-no no Templo, sentado no meio dos doutores... (Lc 2, 46)',
        scriptureEn:
            'After three days they found him in the temple, sitting among the teachers... (Lk 2:46)',
        fruitPt: 'O fervor na busca de Deus',
        fruitEn: 'Fervor in seeking God',
      ),
    ],
  ),
  MysteryType.luminosos: RosaryMysteryGroup(
    type: MysteryType.luminosos,
    titlePt: 'Mistérios Luminosos (A Vida Pública de Jesus)',
    titleEn: 'Luminous Mysteries (The Public Life of Jesus)',
    daysPt: 'quinta-feira',
    daysEn: 'Thursday',
    decades: [
      DecadeMystery(
        decadeNumber: 1,
        namePt: 'O Batismo de Jesus no Rio Jordão',
        nameEn: 'The Baptism of Jesus in the River Jordan',
        scripturePt:
            'E abriu-se o céu e ouviu-se uma voz: "Este é o meu Filho amado, em quem me comprazo." (Mt 3, 17)',
        scriptureEn:
            'And behold, a voice from heaven said, "This is my beloved Son, with whom I am well pleased." (Mt 3:17)',
        fruitPt: 'A fidelidade às promessas do Batismo',
        fruitEn: 'Fidelity to Baptismal promises',
      ),
      DecadeMystery(
        decadeNumber: 2,
        namePt: 'A Autorrevelação nas Bodas de Caná',
        nameEn: 'The Wedding at Cana',
        scripturePt:
            'Sua Mãe disse aos serventes: "Fazei tudo o que Ele vos disser." (Jo 2, 5)',
        scriptureEn:
            'His mother said to the servants, "Do whatever he tells you." (Jn 2:5)',
        fruitPt: 'A confiança filial na intercessão de Maria',
        fruitEn: 'Filial trust in Mary’s intercession',
      ),
      DecadeMystery(
        decadeNumber: 3,
        namePt: 'O Anúncio do Reino de Deus e o Convite à Conversão',
        nameEn: 'The Proclamation of the Kingdom and Call to Conversion',
        scripturePt:
            '"O tempo está cumprido e o Reino de Deus está próximo. Arrependei-vos e crede no Evangelho." (Mc 1, 15)',
        scriptureEn:
            '"The time is fulfilled, and the kingdom of God is at hand; repent and believe in the gospel." (Mk 1:15)',
        fruitPt: 'O arrependimento e a confissão dos pecados',
        fruitEn: 'Sincere Repentance and Conversion',
      ),
      DecadeMystery(
        decadeNumber: 4,
        namePt: 'A Transfiguração de Jesus no Monte Tabor',
        nameEn: 'The Transfiguration on Mount Tabor',
        scripturePt:
            'E transfigurou-se diante deles; o seu rosto resplandeceu como o sol e as suas vestes tornaram-se brancas... (Mt 17, 2)',
        scriptureEn:
            'And he was transfigured before them, and his face shone like the sun... (Mt 17:2)',
        fruitPt: 'O desejo da santidade e da contemplação',
        fruitEn: 'Desire for holiness and divine light',
      ),
      DecadeMystery(
        decadeNumber: 5,
        namePt: 'A Instituição da Santíssima Eucaristia na Última Ceia',
        nameEn: 'The Institution of the Holy Eucharist',
        scripturePt:
            '"Tomai e comei, isto é o meu Corpo... Tomai e bebei, isto é o meu Sangue da Nova Aliança." (Mt 26, 26-28)',
        scriptureEn:
            '"Take, eat; this is my body... Drink of it, all of you, for this is my blood of the covenant..." (Mt 26:26-28)',
        fruitPt: 'A adoração e o fervor eucarístico',
        fruitEn: 'Eucharistic Adoration and Devotion',
      ),
    ],
  ),
  MysteryType.dolorosos: RosaryMysteryGroup(
    type: MysteryType.dolorosos,
    titlePt: 'Mistérios Dolorosos (A Paixão de Nosso Senhor)',
    titleEn: 'Sorrowful Mysteries (The Passion of Christ)',
    daysPt: 'terça-feira e sexta-feira',
    daysEn: 'Tuesday & Friday',
    decades: [
      DecadeMystery(
        decadeNumber: 1,
        namePt: 'A Agonia de Jesus no Jardim das Oliveiras',
        nameEn: 'The Agony of Jesus in the Garden of Gethsemane',
        scripturePt:
            'E, posto em agonia, orava mais intensamente. E o seu suor tornou-se como gotas de sangue... (Lc 22, 44)',
        scriptureEn:
            'And being in agony he prayed more earnestly; and his sweat became like great drops of blood... (Lk 22:44)',
        fruitPt: 'A contrição pelos nossos pecados',
        fruitEn: 'Sorrow for sin and conformity to God’s will',
      ),
      DecadeMystery(
        decadeNumber: 2,
        namePt: 'A Flagelação de Nosso Senhor atado à Coluna',
        nameEn: 'The Scourging at the Pillar',
        scripturePt: 'Então Pilatos tomou a Jesus e mandou flagelá-lo. (Jo 19, 1)',
        scriptureEn: 'Then Pilate took Jesus and flogged him. (Jn 19:1)',
        fruitPt: 'A mortificação dos sentidos e a pureza corporal',
        fruitEn: 'Mortification of the flesh and purity',
      ),
      DecadeMystery(
        decadeNumber: 3,
        namePt: 'A Coroação de Espinhos de Nosso Senhor',
        nameEn: 'The Crowning with Thorns',
        scripturePt:
            'E os soldados, tecendo uma coroa de espinhos, puseram-lha na cabeça e vestiram-no com um manto de púrpura... (Jo 19, 2)',
        scriptureEn:
            'And the soldiers twisted together a crown of thorns and put it on his head... (Jn 19:2)',
        fruitPt: 'O desprezo pelas honras mundanas e pela soberba',
        fruitEn: 'Moral courage and humility',
      ),
      DecadeMystery(
        decadeNumber: 4,
        namePt: 'Jesus carrega a Cruz a caminho do Calvário',
        nameEn: 'The Carrying of the Cross to Calvary',
        scripturePt:
            'E, levando a sua cruz, Jesus saiu para o lugar chamado Calvário... (Jo 19, 17)',
        scriptureEn:
            'And he went out, bearing his own cross, to the place called the place of a skull... (Jn 19:17)',
        fruitPt: 'A paciência nas tribulações e nas cruzes diárias',
        fruitEn: 'Patience in enduring trials',
      ),
      DecadeMystery(
        decadeNumber: 5,
        namePt: 'A Crucificação e Morte de Nosso Senhor Jesus Cristo',
        nameEn: 'The Crucifixion and Death of Our Lord Jesus Christ',
        scripturePt:
            'Jesus deu um grande brado e disse: "Pai, nas tuas mãos entrego o meu espírito." E, dizendo isto, expirou. (Lc 23, 46)',
        scriptureEn:
            'Then Jesus, calling out with a loud voice, said, "Father, into your hands I commit my spirit!" And having said this he breathed his last. (Lk 23:46)',
        fruitPt: 'O amor a Deus e o zelo pela salvação das almas',
        fruitEn: 'Self-sacrificing love and perseverance',
      ),
    ],
  ),
  MysteryType.gloriosos: RosaryMysteryGroup(
    type: MysteryType.gloriosos,
    titlePt: 'Mistérios Gloriosos (A Ressurreição e Glória)',
    titleEn: 'Glorious Mysteries (The Resurrection and Glory)',
    daysPt: 'domingo e quarta-feira',
    daysEn: 'Sunday & Wednesday',
    decades: [
      DecadeMystery(
        decadeNumber: 1,
        namePt: 'A Triunfante Ressurreição de Jesus Cristo',
        nameEn: 'The Resurrection of Jesus Christ',
        scripturePt:
            'O Anjo disse às mulheres: "Não temais! Sei que buscais Jesus, que foi crucificado. Ele não está aqui, ressuscitou, como disse!" (Mt 28, 5-6)',
        scriptureEn:
            'But the angel said to the women, "Do not be afraid... He is not here, for he has risen, as he said." (Mt 28:5-6)',
        fruitPt: 'A virtude teologal da fé viva',
        fruitEn: 'The Theological Virtue of Faith',
      ),
      DecadeMystery(
        decadeNumber: 2,
        namePt: 'A Ascensão de Nosso Senhor ao Céu',
        nameEn: 'The Ascension of Our Lord into Heaven',
        scripturePt:
            'E o Senhor Jesus, depois de lhes ter falado, elevou-se ao céu e sentou-se à direita de Deus. (Mc 16, 19)',
        scriptureEn:
            'So then the Lord Jesus, after he had spoken to them, was taken up into heaven and sat down at the right hand of God. (Mk 16:19)',
        fruitPt: 'A virtude teologal da esperança e o desejo do Céu',
        fruitEn: 'The Theological Virtue of Hope and longing for Heaven',
      ),
      DecadeMystery(
        decadeNumber: 3,
        namePt: 'A Vinda do Espírito Santo sobre os Apóstolos no Pentecostes',
        nameEn: 'The Descent of the Holy Spirit at Pentecost',
        scripturePt:
            'E todos ficaram cheios do Espírito Santo e começaram a falar em outras línguas... (At 2, 4)',
        scriptureEn:
            'And they were all filled with the Holy Spirit and began to speak in other tongues... (Acts 2:4)',
        fruitPt: 'O amor divino e o zelo missionário pela Santa Igreja',
        fruitEn: 'Holy Wisdom and Missionary Zeal',
      ),
      DecadeMystery(
        decadeNumber: 4,
        namePt: 'A Assunção de Nossa Senhora em Corpo e Alma ao Céu',
        nameEn: 'The Assumption of the Blessed Virgin Mary into Heaven',
        scripturePt:
            'E apareceu no céu um grande sinal: uma mulher vestida de sol, com a lua debaixo dos pés e uma coroa de doze estrelas na cabeça. (Ap 12, 1)',
        scriptureEn:
            'And a great sign appeared in heaven: a woman clothed with the sun, with the moon under her feet... (Rev 12:1)',
        fruitPt: 'A graça de uma morte santa e pacífica',
        fruitEn: 'Grace of a happy death and true devotion to Mary',
      ),
      DecadeMystery(
        decadeNumber: 5,
        namePt: 'A Coroação de Nossa Senhora como Rainha do Céu e da Terra',
        nameEn: 'The Coronation of the Blessed Virgin Mary as Queen of Heaven and Earth',
        scripturePt:
            '"Tu és a glória de Jerusalém, a alegria de Israel e a honra do nosso povo." (Jt 15, 9)',
        scriptureEn:
            '"You are the exaltation of Jerusalem, the great pride of Israel, and the great boast of our nation." (Jdt 15:9)',
        fruitPt: 'A perseverança final e a coroa da glória eterna',
        fruitEn: 'Final perseverance and confidence in Our Lady’s Reign',
      ),
    ],
  ),
};

/// Calculates the Mystery of the Day according to official Catholic
/// tradition (*Rosarium Virginis Mariae*). [date] is a calendar date
/// (a UTC DateTime whose year/month/day/weekday parts are meaningful).
MysteryType getDailyMysteryType(DateTime date) {
  // DateTime.weekday: 1 Monday … 7 Sunday (the web uses JS getDay:
  // 0 Sunday … 6 Saturday).
  switch (date.weekday) {
    case DateTime.sunday:
    case DateTime.wednesday:
      return MysteryType.gloriosos;
    case DateTime.monday:
    case DateTime.saturday:
      return MysteryType.gozosos;
    case DateTime.tuesday:
    case DateTime.friday:
      return MysteryType.dolorosos;
    case DateTime.thursday:
      return MysteryType.luminosos;
    default:
      return MysteryType.gloriosos;
  }
}

/// Builds the complete step sequence for a devotion. The Rosary delegates
/// to [buildRosarySequence]; the other devotions own their sourced text.
///
/// Divergence from the web: the web's `buildDevotionSequence('rosario')`
/// defaults to the machine-local "today" mystery. The Dart domain never
/// reads the clock implicitly — pass the day's mystery explicitly
/// (`getDailyMysteryType(getCalendarDateInTimeZone(now))`).
List<RosaryStep> buildDevotionSequence(DevotionType devotion, {MysteryType? mysteryType}) {
  switch (devotion) {
    case DevotionType.rosario:
      if (mysteryType == null) {
        throw ArgumentError.value(mysteryType, 'mysteryType', 'rosario requires the day\'s mystery type');
      }
      return buildRosarySequence(mysteryType);
    case DevotionType.saoJose:
      return buildSaoJoseSequence();
    case DevotionType.lagrimas:
      return buildLagrimasSequence();
  }
}

List<RosaryStep> buildSaoJoseSequence() {
  final steps = <RosaryStep>[];
  var i = 1;

  void push({
    required String id,
    required PrayerStepType type,
    required String titlePt,
    required String titleEn,
    required String prayerTextPt,
    required String prayerTextEn,
    String? latinText,
    int? decadeNumber,
    int? beadInDecade,
    DecadeMystery? mystery,
  }) {
    steps.add(RosaryStep(
      id: id,
      stepNumber: i++,
      totalSteps: 0,
      type: type,
      titlePt: titlePt,
      titleEn: titleEn,
      prayerTextPt: prayerTextPt,
      prayerTextEn: prayerTextEn,
      latinText: latinText,
      decadeNumber: decadeNumber,
      beadInDecade: beadInDecade,
      mystery: mystery,
    ));
  }

  // Opening
  push(
    id: 'intro-cross',
    type: PrayerStepType.signOfCross,
    titlePt: 'Sinal da Cruz',
    titleEn: 'Sign of the Cross',
    prayerTextPt: saoJoseCross,
    prayerTextEn: saoJoseCross,
  );
  push(
    id: 'intro-creed',
    type: PrayerStepType.creed,
    titlePt: 'Credo dos Apóstolos',
    titleEn: "Apostles' Creed",
    prayerTextPt: saoJoseCreed,
    prayerTextEn: saoJoseCreed,
  );
  push(
    id: 'intro-our-father',
    type: PrayerStepType.ourFatherPope,
    titlePt: 'Pai Nosso',
    titleEn: 'Our Father',
    prayerTextPt: RosaryPrayers.ourFatherPt,
    prayerTextEn: RosaryPrayers.ourFatherEn,
    latinText: RosaryPrayers.ourFatherLa,
  );
  for (var k = 1; k <= 3; k++) {
    push(
      id: 'intro-hail-mary-$k',
      type: PrayerStepType.threeHailMarys,
      titlePt: 'Ave Maria ($k)',
      titleEn: 'Hail Mary ($k)',
      prayerTextPt: RosaryPrayers.hailMaryPt,
      prayerTextEn: RosaryPrayers.hailMaryEn,
      latinText: RosaryPrayers.hailMaryLa,
    );
  }

  // 5 decades
  for (final c in saoJoseContemplations) {
    final largeText =
        '${RosaryPrayers.gloryFatimaPt.split('\n\n')[0]}\n\n${c.scripturePt}\n\n$saoJoseLargeBead'
            '${c.number == 1 ? '\n\n$saoJoseOffering' : ''}';
    final largeTextEn =
        '${RosaryPrayers.gloryFatimaEn.split('\n\n')[0]}\n\n${c.scriptureEn}\n\n$saoJoseLargeBead'
            '${c.number == 1 ? '\n\n$saoJoseOffering' : ''}';
    push(
      id: 'sao-jose-group-${c.number}-intro',
      type: PrayerStepType.mysteryIntro,
      titlePt: '${c.number}º Mistério: ${c.namePt}',
      titleEn: '${c.number}st Mystery: ${c.nameEn}',
      prayerTextPt: largeText,
      prayerTextEn: largeTextEn,
      decadeNumber: c.number,
      mystery: DecadeMystery(
        decadeNumber: c.number,
        namePt: c.namePt,
        nameEn: c.nameEn,
        scripturePt: c.scripturePt,
        scriptureEn: c.scriptureEn,
        fruitPt: '',
        fruitEn: '',
      ),
    );
    for (var b = 1; b <= 10; b++) {
      push(
        id: 'sao-jose-group-${c.number}-bead-$b',
        type: PrayerStepType.decadeHailMary,
        titlePt: 'São José, valei-me! ($bª Conta — ${c.number}º Mistério)',
        titleEn: 'St. Joseph, help me! (Bead $b — ${c.number}st Mystery)',
        prayerTextPt: saoJoseSmallBead,
        prayerTextEn: saoJoseSmallBead,
        decadeNumber: c.number,
        beadInDecade: b,
        mystery: DecadeMystery(
          decadeNumber: c.number,
          namePt: c.namePt,
          nameEn: c.nameEn,
          scripturePt: c.scripturePt,
          scriptureEn: c.scriptureEn,
          fruitPt: '',
          fruitEn: '',
        ),
      );
    }
    // mark last bead of group as close
    final last = steps.length - 1;
    final lastStep = steps[last];
    steps[last] = RosaryStep(
      id: 'sao-jose-group-${c.number}-close',
      stepNumber: lastStep.stepNumber,
      totalSteps: lastStep.totalSteps,
      type: lastStep.type,
      titlePt: lastStep.titlePt,
      titleEn: lastStep.titleEn,
      prayerTextPt: lastStep.prayerTextPt,
      prayerTextEn: lastStep.prayerTextEn,
      latinText: lastStep.latinText,
      decadeNumber: lastStep.decadeNumber,
      beadInDecade: lastStep.beadInDecade,
      mystery: lastStep.mystery,
    );
  }

  // Closing
  push(
    id: 'closing-glory',
    type: PrayerStepType.decadeGloryFatima,
    titlePt: 'Glória ao Pai',
    titleEn: 'Glory Be',
    prayerTextPt: RosaryPrayers.gloryFatimaPt,
    prayerTextEn: RosaryPrayers.gloryFatimaEn,
    latinText: RosaryPrayers.gloryLa,
  );
  // Litany as a single step (text condensed)
  push(
    id: 'closing-litany',
    type: PrayerStepType.salveRegina,
    titlePt: 'Ladainha de São José',
    titleEn: 'Litany of St. Joseph',
    prayerTextPt: saoJoseOremos,
    prayerTextEn: saoJoseOremos,
  );
  push(
    id: 'closing-oremos',
    type: PrayerStepType.salveRegina,
    titlePt: 'Oremos',
    titleEn: 'Let us pray',
    prayerTextPt: saoJoseClosingPraise,
    prayerTextEn: saoJoseClosingPraise,
  );

  final total = steps.length;
  return [
    for (final s in steps)
      RosaryStep(
        id: s.id,
        stepNumber: s.stepNumber,
        totalSteps: total,
        type: s.type,
        titlePt: s.titlePt,
        titleEn: s.titleEn,
        prayerTextPt: s.prayerTextPt,
        prayerTextEn: s.prayerTextEn,
        latinText: s.latinText,
        decadeNumber: s.decadeNumber,
        beadInDecade: s.beadInDecade,
        mystery: s.mystery,
      ),
  ];
}

List<RosaryStep> buildLagrimasSequence() {
  final steps = <RosaryStep>[];
  var i = 1;

  void push({
    required String id,
    required PrayerStepType type,
    required String titlePt,
    required String titleEn,
    required String prayerTextPt,
    required String prayerTextEn,
    String? latinText,
    int? decadeNumber,
    int? beadInDecade,
    DecadeMystery? mystery,
  }) {
    steps.add(RosaryStep(
      id: id,
      stepNumber: i++,
      totalSteps: 0,
      type: type,
      titlePt: titlePt,
      titleEn: titleEn,
      prayerTextPt: prayerTextPt,
      prayerTextEn: prayerTextEn,
      latinText: latinText,
      decadeNumber: decadeNumber,
      beadInDecade: beadInDecade,
      mystery: mystery,
    ));
  }

  push(
    id: 'intro-opening',
    type: PrayerStepType.signOfCross,
    titlePt: 'Oração inicial',
    titleEn: 'Opening prayer',
    prayerTextPt: lagrimasOpening,
    prayerTextEn: lagrimasOpening,
  );

  for (var g = 1; g <= 7; g++) {
    push(
      id: 'lagrimas-group-$g-intro',
      type: PrayerStepType.mysteryIntro,
      titlePt: 'Grupo $g',
      titleEn: 'Group $g',
      prayerTextPt: lagrimasLargeBead,
      prayerTextEn: lagrimasLargeBead,
      decadeNumber: g,
    );
    for (var b = 1; b <= 7; b++) {
      push(
        id: 'lagrimas-group-$g-bead-$b',
        type: PrayerStepType.decadeHailMary,
        titlePt: 'Meu Jesus, ouvi os nossos rogos ($bª Conta — Grupo $g)',
        titleEn: 'My Jesus, hear our prayers (Bead $b — Group $g)',
        prayerTextPt: lagrimasSmallBead,
        prayerTextEn: lagrimasSmallBead,
        decadeNumber: g,
        beadInDecade: b,
      );
    }
    final last = steps.length - 1;
    final lastStep = steps[last];
    steps[last] = RosaryStep(
      id: 'lagrimas-group-$g-close',
      stepNumber: lastStep.stepNumber,
      totalSteps: lastStep.totalSteps,
      type: lastStep.type,
      titlePt: lastStep.titlePt,
      titleEn: lastStep.titleEn,
      prayerTextPt: lastStep.prayerTextPt,
      prayerTextEn: lastStep.prayerTextEn,
      latinText: lastStep.latinText,
      decadeNumber: lastStep.decadeNumber,
      beadInDecade: lastStep.beadInDecade,
      mystery: lastStep.mystery,
    );
  }

  // 3 final large beads
  for (var k = 1; k <= 3; k++) {
    push(
      id: 'closing-large-$k',
      type: PrayerStepType.decadeGloryFatima,
      titlePt: 'Vêde, ó Jesus ($k)',
      titleEn: 'Behold, O Jesus ($k)',
      prayerTextPt: lagrimasLargeBead,
      prayerTextEn: lagrimasLargeBead,
    );
  }
  push(
    id: 'closing-prayer',
    type: PrayerStepType.salveRegina,
    titlePt: 'Oração final',
    titleEn: 'Closing prayer',
    prayerTextPt: lagrimasClosing,
    prayerTextEn: lagrimasClosing,
  );
  push(
    id: 'closing-jac-1',
    type: PrayerStepType.salveRegina,
    titlePt: 'Jaculatória 1',
    titleEn: 'Jaculatory 1',
    prayerTextPt: lagrimasJaculatory1,
    prayerTextEn: lagrimasJaculatory1,
  );
  push(
    id: 'closing-jac-2',
    type: PrayerStepType.salveRegina,
    titlePt: 'Jaculatória 2',
    titleEn: 'Jaculatory 2',
    prayerTextPt: lagrimasJaculatory2,
    prayerTextEn: lagrimasJaculatory2,
  );

  final total = steps.length;
  return [
    for (final s in steps)
      RosaryStep(
        id: s.id,
        stepNumber: s.stepNumber,
        totalSteps: total,
        type: s.type,
        titlePt: s.titlePt,
        titleEn: s.titleEn,
        prayerTextPt: s.prayerTextPt,
        prayerTextEn: s.prayerTextEn,
        latinText: s.latinText,
        decadeNumber: s.decadeNumber,
        beadInDecade: s.beadInDecade,
        mystery: s.mystery,
      ),
  ];
}

/// Builds the complete sequence of steps to pray the Rosary from start to
/// finish. Total beads in decades = 50 Hail Marys + 5 Our Fathers + opening
/// and closing prayers: 75 steps, never fewer.
List<RosaryStep> buildRosarySequence(MysteryType mysteryType) {
  final group = rosaryMysteries[mysteryType]!;
  final steps = <RosaryStep>[];
  var stepIndex = 1;

  void pushStep({
    required String id,
    required PrayerStepType type,
    required String titlePt,
    required String titleEn,
    required String prayerTextPt,
    required String prayerTextEn,
    String? latinText,
    int? decadeNumber,
    int? beadInDecade,
    DecadeMystery? mystery,
  }) {
    steps.add(RosaryStep(
      id: id,
      stepNumber: stepIndex++,
      totalSteps: 0, // adjusted at the end
      type: type,
      titlePt: titlePt,
      titleEn: titleEn,
      prayerTextPt: prayerTextPt,
      prayerTextEn: prayerTextEn,
      latinText: latinText,
      decadeNumber: decadeNumber,
      beadInDecade: beadInDecade,
      mystery: mystery,
    ));
  }

  // 1. Sign of the Cross
  pushStep(
    id: 'intro-cross',
    type: PrayerStepType.signOfCross,
    titlePt: 'Sinal da Cruz',
    titleEn: 'Sign of the Cross',
    prayerTextPt: 'Em nome do Pai, do Filho e do Espírito Santo. Amém.',
    prayerTextEn:
        'In the name of the Father, and of the Son, and of the Holy Spirit. Amen.',
    latinText: 'In nomine Patris, et Filii, et Spiritus Sancti. Amen.',
  );

  // 2. Offering of the Rosary (Oferecimento do Terço)
  pushStep(
    id: 'intro-offering',
    type: PrayerStepType.signOfCross,
    titlePt: 'Oferecimento do Terço',
    titleEn: 'Offering of the Rosary',
    prayerTextPt: RosaryPrayers.rosaryOfferingPt,
    prayerTextEn: RosaryPrayers.rosaryOfferingPt,
  );

  // 2. Apostles' Creed
  pushStep(
    id: 'intro-creed',
    type: PrayerStepType.creed,
    titlePt: 'Credo dos Apóstolos',
    titleEn: "Apostles' Creed",
    prayerTextPt:
        'Creio em Deus Pai Todo-Poderoso, Criador do céu e da terra; e em Jesus Cristo, seu único Filho, nosso Senhor; que foi concebido pelo poder do Espírito Santo; nasceu da Virgem Maria; padeceu sob Pôncio Pilatos, foi crucificado, morto e sepultado; desceu à mansão dos mortos; ressuscitou ao terceiro dia; subiu aos céus, está sentado à direita de Deus Pai Todo-Poderoso, donde há de vir a julgar os vivos e os mortos. Creio no Espírito Santo, na Santa Igreja Católica, na comunhão dos santos, na remissão dos pecados, na ressurreição da carne, na vida eterna. Amém.',
    prayerTextEn:
        'I believe in God, the Father Almighty, Creator of heaven and earth, and in Jesus Christ, His only Son, our Lord, who was conceived by the Holy Spirit, born of the Virgin Mary, suffered under Pontius Pilate, was crucified, died and was buried; He descended into hell; on the third day He rose again from the dead; He ascended into heaven, and is seated at the right hand of God the Father Almighty; from there He will come to judge the living and the dead. I believe in the Holy Spirit, the Holy Catholic Church, the communion of Saints, the forgiveness of sins, the resurrection of the body, and life everlasting. Amen.',
    latinText:
        'Credo in Deum Patrem omnipotentem, Creatorem caeli et terrae. Et in Iesum Christum, Filium eius unicum, Dominum nostrum, qui conceptus est de Spiritu Sancto, natus ex Maria Virgine, passus sub Pontio Pilato, crucifixus, mortuus et sepultus; descendit ad inferos; tertia die resurrexit a mortuis; ascendit ad caelos; sedet ad dexteram Dei Patris omnipotentis; inde venturus est iudicare vivos et mortuos. Credo in Spiritum Sanctum, sanctam Ecclesiam catholicam, sanctorum communionem, remissionem peccatorum, carnis resurrectionem, vitam aeternam. Amen.',
  );

  // 3. Our Father for the Intentions of the Holy Father
  pushStep(
    id: 'intro-our-father',
    type: PrayerStepType.ourFatherPope,
    titlePt: 'Pai Nosso (pelas intenções do Santo Padre e exaltação da fé)',
    titleEn: "Our Father (For the Holy Father's intentions and increase in Faith)",
    prayerTextPt: RosaryPrayers.ourFatherPt,
    prayerTextEn: RosaryPrayers.ourFatherEn,
    latinText: RosaryPrayers.ourFatherLa,
  );

  // 4. Three Hail Marys (Faith, Hope, Charity)
  const theologicalVirtuesPt = ['Pela virtude teologal da fé', 'Pela virtude teologal da esperança', 'Pela virtude teologal da caridade'];
  const theologicalVirtuesEn = ['For the theological virtue of Faith', 'For the theological virtue of Hope', 'For the theological virtue of Charity'];

  for (var i = 1; i <= 3; i++) {
    pushStep(
      id: 'intro-hail-mary-$i',
      type: PrayerStepType.threeHailMarys,
      titlePt: 'Ave Maria (${theologicalVirtuesPt[i - 1]})',
      titleEn: 'Hail Mary (${theologicalVirtuesEn[i - 1]})',
      prayerTextPt: RosaryPrayers.hailMaryPt,
      prayerTextEn: RosaryPrayers.hailMaryEn,
      latinText: RosaryPrayers.hailMaryLa,
    );
  }

  // 5. Glory Be & Fatima Prayer
  pushStep(
    id: 'intro-glory',
    type: PrayerStepType.gloryBeFatima,
    titlePt: 'Glória ao Pai e oração de Fátima',
    titleEn: 'Glory Be & Fatima Prayer',
    prayerTextPt: RosaryPrayers.gloryFatimaPt,
    prayerTextEn: RosaryPrayers.gloryFatimaEn,
    latinText: RosaryPrayers.gloryLa,
  );

  // 6. Decades Loop (1 to 5)
  for (final decade in group.decades) {
    // Mystery Contemplation Step
    pushStep(
      id: 'decade-${decade.decadeNumber}-intro',
      type: PrayerStepType.mysteryIntro,
      titlePt: '${decade.decadeNumber}º Mistério: ${decade.namePt}',
      titleEn: '${decade.decadeNumber}st Mystery: ${decade.nameEn}',
      prayerTextPt: 'Palavra de Deus: ${decade.scripturePt}',
      prayerTextEn: 'Word of God: ${decade.scriptureEn}',
      decadeNumber: decade.decadeNumber,
      mystery: decade,
    );

    // 1 Our Father
    pushStep(
      id: 'decade-${decade.decadeNumber}-our-father',
      type: PrayerStepType.decadeOurFather,
      titlePt: 'Pai Nosso (${decade.decadeNumber}º Mistério)',
      titleEn: 'Our Father (${decade.decadeNumber}st Mystery)',
      prayerTextPt: RosaryPrayers.ourFatherPt,
      prayerTextEn: RosaryPrayers.ourFatherEn,
      latinText: RosaryPrayers.ourFatherLa,
      decadeNumber: decade.decadeNumber,
      mystery: decade,
    );

    // 10 Hail Marys
    for (var bead = 1; bead <= 10; bead++) {
      pushStep(
        id: 'decade-${decade.decadeNumber}-hail-mary-$bead',
        type: PrayerStepType.decadeHailMary,
        titlePt: 'Ave Maria ($beadª Conta — ${decade.decadeNumber}º Mistério)',
        titleEn: 'Hail Mary (Bead $bead — ${decade.decadeNumber}st Mystery)',
        prayerTextPt: RosaryPrayers.hailMaryPt,
        prayerTextEn: RosaryPrayers.hailMaryEn,
        latinText: RosaryPrayers.hailMaryLa,
        decadeNumber: decade.decadeNumber,
        beadInDecade: bead,
        mystery: decade,
      );
    }

    // Glory Be & Fatima Prayer
    pushStep(
      id: 'decade-${decade.decadeNumber}-glory',
      type: PrayerStepType.decadeGloryFatima,
      titlePt: 'Glória e oração de Fátima (${decade.decadeNumber}º Mistério)',
      titleEn: 'Glory Be & Fatima Prayer (${decade.decadeNumber}st Mystery)',
      prayerTextPt:
          'Glória ao Pai, ao Filho e ao Espírito Santo. Como era no princípio, agora e sempre. Amém.\n\n"Ó meu Jesus, perdoai-nos, livrai-nos do fogo do inferno; levai as almas todas para o Céu e socorrei principalmente as que mais precisarem da vossa misericórdia."',
      prayerTextEn:
          'Glory be to the Father, and to the Son, and to the Holy Spirit. As it was in the beginning, is now, and ever shall be, world without end. Amen.\n\n"O my Jesus, forgive us our sins, save us from the fires of hell, lead all souls to Heaven, especially those most in need of Thy mercy."',
      latinText: RosaryPrayers.gloryLa,
      decadeNumber: decade.decadeNumber,
      mystery: decade,
    );
  }

  // 7. Closing: Thanksgiving (Infinitas Graças) & Hail, Holy Queen (Salve-Rainha)
  pushStep(
    id: 'closing-thanksgiving',
    type: PrayerStepType.salveRegina,
    titlePt: 'Agradecimento (Infinitas Graças)',
    titleEn: 'Thanksgiving Prayer',
    prayerTextPt: RosaryPrayers.rosaryThanksgivingPt,
    prayerTextEn: RosaryPrayers.rosaryThanksgivingPt,
  );

  pushStep(
    id: 'closing-salve-regina',
    type: PrayerStepType.salveRegina,
    titlePt: 'Salve-Rainha',
    titleEn: 'Hail, Holy Queen',
    prayerTextPt:
        'Salve, Rainha, Mãe de misericórdia, vida, doçura e esperança nossa, salve! A vós bradamos, os degredados filhos de Eva; a vós suspiramos, gemendo e chorando neste vale de lágrimas. Eia, pois, advogada nossa, esses vossos olhos misericordiosos a nós volvei; e depois deste desterro nos mostrai Jesus, bendito fruto do vosso ventre, ó clemente, ó piedosa, ó doce sempre Virgem Maria.\n\nV. Rogai por nós, Santa Mãe de Deus.\nR. Para que sejamos dignos das promessas de Cristo. Amém.',
    prayerTextEn:
        'Hail, Holy Queen, Mother of Mercy, our life, our sweetness and our hope. To thee do we cry, poor banished children of Eve: to thee do we send up our sighs, mourning and weeping in this valley of tears. Turn then, most gracious Advocate, thine eyes of mercy toward us, and after this our exile, show unto us the blessed fruit of thy womb, Jesus. O clement, O loving, O sweet Virgin Mary!\n\nV. Pray for us, O Holy Mother of God.\nR. That we may be made worthy of the promises of Christ. Amen.',
    latinText:
        'Salve, Regina, mater misericordiae; vita, dulcedo et spes nostra, salve. Ad te clamamus, exsules filii Hevae. Ad te suspiramus, gementes et flentes in hac lacrimarum valle. Eia ergo, advocata nostra, illos tuos misericordes oculos ad nos converte. Et Iesum, benedictum fructum ventris tui, nobis post hoc exsilium ostende. O clemens, o pia, o dulcis Virgo Maria. Amen.',
  );

  final total = steps.length;
  return steps
      .map((s) => RosaryStep(
            id: s.id,
            stepNumber: s.stepNumber,
            totalSteps: total,
            type: s.type,
            titlePt: s.titlePt,
            titleEn: s.titleEn,
            prayerTextPt: s.prayerTextPt,
            prayerTextEn: s.prayerTextEn,
            latinText: s.latinText,
            decadeNumber: s.decadeNumber,
            beadInDecade: s.beadInDecade,
            mystery: s.mystery,
          ))
      .toList();
}
