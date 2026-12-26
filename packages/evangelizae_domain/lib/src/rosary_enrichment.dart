/// Enriched prayer content and pure-Dart helpers layered cleanly on top of
/// the canonical 73-step Rosary engine (`rosary_engine.dart`).
///
/// IMPORTANT: Never alters `RosaryPrayers`, `buildRosarySequence`,
/// `buildSaoJoseSequence`, or `buildLagrimasSequence`, so web parity fixtures
/// remain byte-for-byte identical.
library;

import 'rosary_engine.dart';

/// Complete Latin texts for every prayer of the Holy Rosary plus the
/// traditional closing prayers (Oremus, Sub Tuum Praesidium, Litany of
/// Loreto).
class CompleteLatinPrayers {
  const CompleteLatinPrayers._();

  static const String signOfCrossShortLa =
      'In nomine Patris, et Filii, et Spiritus Sancti. Amen.';

  static const String signOfCrossAndOfferingLa =
      'In nomine Patris, et Filii, et Spiritus Sancti. Amen.\n\n'
      'Oblatio: "Coniungo me cum omnibus sanctis qui sunt in caelo, cum omnibus '
      'iustis qui sunt in terra, et cum omnibus animabus fidelibus quae nunc '
      'Deum laudant. Hoc Rosarium offerimus in reparationem peccatorum contra '
      'Immaculatum Cor Mariae et Sacratissimum Cor Iesu commissorum, pro '
      'intentionibus Summi Pontificis, et pro sanctificatione Ecclesiae."';

  static const String creedLa =
      'Credo in Deum Patrem omnipotentem, Creatorem caeli et terrae. Et in '
      'Iesum Christum, Filium eius unicum, Dominum nostrum, qui conceptus est '
      'de Spiritu Sancto, natus ex Maria Virgine, passus sub Pontio Pilato, '
      'crucifixus, mortuus et sepultus; descendit ad inferos; tertia die '
      'resurrexit a mortuis; ascendit ad caelos; sedet ad dexteram Dei Patris '
      'omnipotentis; inde venturus est iudicare vivos et mortuos. Credo in '
      'Spiritum Sanctum, sanctam Ecclesiam catholicam, sanctorum communionem, '
      'remissionem peccatorum, carnis resurrectionem, vitam aeternam. Amen.';

  static const String ourFatherLa = RosaryPrayers.ourFatherLa;
  static const String hailMaryLa = RosaryPrayers.hailMaryLa;

  static const String gloryFatimaLa =
      'Gloria Patri, et Filio, et Spiritui Sancto. Sicut erat in principio, '
      'et nunc, et semper, et in saecula saeculorum. Amen.\n\n'
      'Oratio Fatimensis: "O mi Iesu, dimitte nobis debita nostra, libera nos '
      'ab igne inferni, conduc in caelum omnes animas, praesertim illas quae '
      'maxime indigent misericordia tua."';

  static const String salveReginaFullLa =
      'Salve, Regina, mater misericordiae; vita, dulcedo et spes nostra, '
      'salve. Ad te clamamus, exsules filii Hevae. Ad te suspiramus, gementes '
      'et flentes in hac lacrimarum valle. Eia ergo, advocata nostra, illos '
      'tuos misericordes oculos ad nos converte. Et Iesum, benedictum fructum '
      'ventris tui, nobis post hoc exsilium ostende. O clemens, o pia, o '
      'dulcis Virgo Maria.\n\n'
      'V. Ora pro nobis, sancta Dei Genetrix.\n'
      'R. Ut digni efficiamur promissionibus Christi. Amen.';

  // Traditional closing prayer (Oremos / Oremus)
  static const String closingOremusPt =
      'Oremos: Ó Deus, cujo Filho Unigênito, por sua vida, morte e '
      'ressurreição, nos mereceu os prêmios da salvação eterna, concedei-nos, '
      'nós Vos pedimos, que, meditando estes mistérios no sacratíssimo Rosário '
      'da Bem-aventurada Virgem Maria, imitemos o que contêm e alcancemos o '
      'que prometem. Pelo mesmo Cristo, Senhor nosso. Amém.';
  static const String closingOremusEn =
      'Let us pray: O God, whose only-begotten Son, by His life, death, and '
      'resurrection, has purchased for us the rewards of eternal life, grant, '
      'we beseech Thee, that meditating upon these mysteries of the most holy '
      'Rosary of the Blessed Virgin Mary, we may imitate what they contain and '
      'obtain what they promise, through the same Christ our Lord. Amen.';
  static const String closingOremusLa =
      'Oremus: Deus, cuius Unigenitus per vitam, mortem et resurrectionem '
      'suam nobis salutis aeternae praemia comparavit: concede, quaesumus; ut '
      'haec mysteria sacratissimo beatae Mariae Virginis Rosario recolentes, '
      'et imitemur quod continent, et quod promittunt assequamur. Per eundem '
      'Christum Dominum nostrum. Amen.';

  // Sub Tuum Praesidium (À Vossa Proteção)
  static const String subTuumPt =
      'À vossa proteção recorremos, Santa Mãe de Deus. Não desprezeis as '
      'nossas súplicas em nossas necessidades, mas livrai-nos sempre de todos '
      'os perigos, ó Virgem gloriosa e bendita. Amém.';
  static const String subTuumEn =
      'We fly to thy patronage, O holy Mother of God; despise not our '
      'petitions in our necessities, but deliver us always from all dangers, '
      'O glorious and blessed Virgin. Amen.';
  static const String subTuumLa =
      'Sub tuum praesidium confugimus, sancta Dei Genetrix; nostras '
      'deprecationes ne despicias in necessitatibus, sed a periculis cunctis '
      'libera nos semper, Virgo gloriosa et benedicta. Amen.';

  // Complete Litany of Loreto (Ladainha de Nossa Senhora / Litaniae Lauretanae)
  static const String litanyOfLoretoPt =
      'Senhor, tende piedade de nós.\n'
      'Jesus Cristo, tende piedade de nós.\n'
      'Senhor, tende piedade de nós.\n'
      'Jesus Cristo, ouvi-nos.\n'
      'Jesus Cristo, atendei-nos.\n\n'
      'Deus Pai do céu, tende piedade de nós.\n'
      'Deus Filho, Redentor do mundo, tende piedade de nós.\n'
      'Deus Espírito Santo, tende piedade de nós.\n'
      'Santíssima Trindade, que sois um só Deus, tende piedade de nós.\n\n'
      'Santa Maria, rogai por nós.\n'
      'Santa Mãe de Deus, rogai por nós.\n'
      'Santa Virgem das Virgens, rogai por nós.\n'
      'Mãe de Cristo, rogai por nós.\n'
      'Mãe da Igreja, rogai por nós.\n'
      'Mãe da misericórdia, rogai por nós.\n'
      'Mãe da divina graça, rogai por nós.\n'
      'Mãe da esperança, rogai por nós.\n'
      'Mãe puríssima, rogai por nós.\n'
      'Mãe castíssima, rogai por nós.\n'
      'Mãe sempre virgem, rogai por nós.\n'
      'Mãe imaculada, rogai por nós.\n'
      'Mãe digna de amor, rogai por nós.\n'
      'Mãe admirável, rogai por nós.\n'
      'Mãe do bom conselho, rogai por nós.\n'
      'Mãe do Criador, rogai por nós.\n'
      'Mãe do Salvador, rogai por nós.\n'
      'Virgem prudentíssima, rogai por nós.\n'
      'Virgem venerável, rogai por nós.\n'
      'Virgem louvável, rogai por nós.\n'
      'Virgem poderosa, rogai por nós.\n'
      'Virgem benigna, rogai por nós.\n'
      'Virgem fiel, rogai por nós.\n'
      'Espelho de justiça, rogai por nós.\n'
      'Sede de sabedoria, rogai por nós.\n'
      'Causa da nossa alegria, rogai por nós.\n'
      'Vaso espiritual, rogai por nós.\n'
      'Vaso digno de honra, rogai por nós.\n'
      'Vaso insigne de devoção, rogai por nós.\n'
      'Rosa mística, rogai por nós.\n'
      'Torre de Davi, rogai por nós.\n'
      'Torre de marfim, rogai por nós.\n'
      'Casa de ouro, rogai por nós.\n'
      'Arca da Aliança, rogai por nós.\n'
      'Porta do céu, rogai por nós.\n'
      'Estrela da manhã, rogai por nós.\n'
      'Saúde dos enfermos, rogai por nós.\n'
      'Refúgio dos pecadores, rogai por nós.\n'
      'Conforto dos migrantes, rogai por nós.\n'
      'Consoladora dos aflitos, rogai por nós.\n'
      'Auxílio dos cristãos, rogai por nós.\n'
      'Rainha dos Anjos, rogai por nós.\n'
      'Rainha dos Patriarcas, rogai por nós.\n'
      'Rainha dos Profetas, rogai por nós.\n'
      'Rainha dos Apóstolos, rogai por nós.\n'
      'Rainha dos Mártires, rogai por nós.\n'
      'Rainha dos Confessores, rogai por nós.\n'
      'Rainha das Virgens, rogai por nós.\n'
      'Rainha de todos os Santos, rogai por nós.\n'
      'Rainha concebida sem pecado original, rogai por nós.\n'
      'Rainha assunta ao céu, rogai por nós.\n'
      'Rainha do sacratíssimo Rosário, rogai por nós.\n'
      'Rainha da família, rogai por nós.\n'
      'Rainha da paz, rogai por nós.\n\n'
      'Cordeiro de Deus, que tirais os pecados do mundo, perdoai-nos, Senhor.\n'
      'Cordeiro de Deus, que tirais os pecados do mundo, ouvi-nos, Senhor.\n'
      'Cordeiro de Deus, que tirais os pecados do mundo, tende piedade de nós.\n\n'
      'V. Rogai por nós, Santa Mãe de Deus.\n'
      'R. Para que sejamos dignos das promessas de Cristo. Amém.';

  static const String litanyOfLoretoEn =
      'Lord, have mercy.\n'
      'Christ, have mercy.\n'
      'Lord, have mercy.\n'
      'Christ, hear us.\n'
      'Christ, graciously hear us.\n\n'
      'God the Father of heaven, have mercy on us.\n'
      'God the Son, Redeemer of the world, have mercy on us.\n'
      'God the Holy Spirit, have mercy on us.\n'
      'Holy Trinity, one God, have mercy on us.\n\n'
      'Holy Mary, pray for us.\n'
      'Holy Mother of God, pray for us.\n'
      'Holy Virgin of virgins, pray for us.\n'
      'Mother of Christ, pray for us.\n'
      'Mother of the Church, pray for us.\n'
      'Mother of mercy, pray for us.\n'
      'Mother of divine grace, pray for us.\n'
      'Mother of hope, pray for us.\n'
      'Mother most pure, pray for us.\n'
      'Mother most chaste, pray for us.\n'
      'Mother inviolate, pray for us.\n'
      'Mother undefiled, pray for us.\n'
      'Mother most amiable, pray for us.\n'
      'Mother most admirable, pray for us.\n'
      'Mother of good counsel, pray for us.\n'
      'Mother of our Creator, pray for us.\n'
      'Mother of our Savior, pray for us.\n'
      'Virgin most prudent, pray for us.\n'
      'Virgin most venerable, pray for us.\n'
      'Virgin most renowned, pray for us.\n'
      'Virgin most powerful, pray for us.\n'
      'Virgin most merciful, pray for us.\n'
      'Virgin most faithful, pray for us.\n'
      'Mirror of justice, pray for us.\n'
      'Seat of wisdom, pray for us.\n'
      'Cause of our joy, pray for us.\n'
      'Spiritual vessel, pray for us.\n'
      'Vessel of honor, pray for us.\n'
      'Singular vessel of devotion, pray for us.\n'
      'Mystical rose, pray for us.\n'
      'Tower of David, pray for us.\n'
      'Tower of ivory, pray for us.\n'
      'House of gold, pray for us.\n'
      'Ark of the covenant, pray for us.\n'
      'Gate of heaven, pray for us.\n'
      'Morning star, pray for us.\n'
      'Health of the sick, pray for us.\n'
      'Refuge of sinners, pray for us.\n'
      'Solace of migrants, pray for us.\n'
      'Comfort of the afflicted, pray for us.\n'
      'Help of Christians, pray for us.\n'
      'Queen of Angels, pray for us.\n'
      'Queen of Patriarchs, pray for us.\n'
      'Queen of Prophets, pray for us.\n'
      'Queen of Apostles, pray for us.\n'
      'Queen of Martyrs, pray for us.\n'
      'Queen of Confessors, pray for us.\n'
      'Queen of Virgins, pray for us.\n'
      'Queen of all Saints, pray for us.\n'
      'Queen conceived without original sin, pray for us.\n'
      'Queen assumed into heaven, pray for us.\n'
      'Queen of the most holy Rosary, pray for us.\n'
      'Queen of families, pray for us.\n'
      'Queen of peace, pray for us.\n\n'
      'Lamb of God, who takes away the sins of the world, spare us, O Lord.\n'
      'Lamb of God, who takes away the sins of the world, graciously hear us, O Lord.\n'
      'Lamb of God, who takes away the sins of the world, have mercy on us.\n\n'
      'V. Pray for us, O holy Mother of God.\n'
      'R. That we may be made worthy of the promises of Christ. Amen.';

  static const String litanyOfLoretoLa =
      'Kyrie, eleison.\n'
      'Christe, eleison.\n'
      'Kyrie, eleison.\n'
      'Christe, audi nos.\n'
      'Christe, exaudi nos.\n\n'
      'Pater de caelis, Deus, miserere nobis.\n'
      'Fili, Redemptor mundi, Deus, miserere nobis.\n'
      'Spiritus Sancte, Deus, miserere nobis.\n'
      'Sancta Trinitas, unus Deus, miserere nobis.\n\n'
      'Sancta Maria, ora pro nobis.\n'
      'Sancta Dei Genetrix, ora pro nobis.\n'
      'Sancta Virgo virginum, ora pro nobis.\n'
      'Mater Christi, ora pro nobis.\n'
      'Mater Ecclesiae, ora pro nobis.\n'
      'Mater misericordiae, ora pro nobis.\n'
      'Mater divinae gratiae, ora pro nobis.\n'
      'Mater spei, ora pro nobis.\n'
      'Mater purissima, ora pro nobis.\n'
      'Mater castissima, ora pro nobis.\n'
      'Mater inviolata, ora pro nobis.\n'
      'Mater intemerata, ora pro nobis.\n'
      'Mater amabilis, ora pro nobis.\n'
      'Mater admirabilis, ora pro nobis.\n'
      'Mater boni consilii, ora pro nobis.\n'
      'Mater Creatoris, ora pro nobis.\n'
      'Mater Salvatoris, ora pro nobis.\n'
      'Virgo prudentissima, ora pro nobis.\n'
      'Virgo veneranda, ora pro nobis.\n'
      'Virgo praedicanda, ora pro nobis.\n'
      'Virgo potens, ora pro nobis.\n'
      'Virgo clemens, ora pro nobis.\n'
      'Virgo fidelis, ora pro nobis.\n'
      'Speculum iustitiae, ora pro nobis.\n'
      'Sedes sapientiae, ora pro nobis.\n'
      'Causa nostrae laetitiae, ora pro nobis.\n'
      'Vas spirituale, ora pro nobis.\n'
      'Vas honorabile, ora pro nobis.\n'
      'Vas insigne devotionis, ora pro nobis.\n'
      'Rosa mystica, ora pro nobis.\n'
      'Turris Davidica, ora pro nobis.\n'
      'Turris eburnea, ora pro nobis.\n'
      'Domus aurea, ora pro nobis.\n'
      'Foederis arca, ora pro nobis.\n'
      'Ianua caeli, ora pro nobis.\n'
      'Stella matutina, ora pro nobis.\n'
      'Salus infirmorum, ora pro nobis.\n'
      'Refugium peccatorum, ora pro nobis.\n'
      'Solacium migrantium, ora pro nobis.\n'
      'Consolatrix afflictorum, ora pro nobis.\n'
      'Auxilium Christianorum, ora pro nobis.\n'
      'Regina Angelorum, ora pro nobis.\n'
      'Regina Patriarcharum, ora pro nobis.\n'
      'Regina Prophetarum, ora pro nobis.\n'
      'Regina Apostolorum, ora pro nobis.\n'
      'Regina Martyrum, ora pro nobis.\n'
      'Regina Confessorum, ora pro nobis.\n'
      'Regina Virginum, ora pro nobis.\n'
      'Regina Sanctorum omnium, ora pro nobis.\n'
      'Regina sine labe originali concepta, ora pro nobis.\n'
      'Regina in caelum assumpta, ora pro nobis.\n'
      'Regina sacratissimi Rosarii, ora pro nobis.\n'
      'Regina familiae, ora pro nobis.\n'
      'Regina pacis, ora pro nobis.\n\n'
      'Agnus Dei, qui tollis peccata mundi, parce nobis, Domine.\n'
      'Agnus Dei, qui tollis peccata mundi, exaudi nos, Domine.\n'
      'Agnus Dei, qui tollis peccata mundi, miserere nobis.\n\n'
      'V. Ora pro nobis, sancta Dei Genetrix.\n'
      'R. Ut digni efficiamur promissionibus Christi. Amen.';
}

/// Latin metadata and traditional contemplative Hail Mary clauses for a single
/// Mystery decade.
class MysteryEnrichment {
  const MysteryEnrichment({
    required this.titleLa,
    required this.scriptureLa,
    required this.fruitLa,
    required this.clausePt,
    required this.clauseLa,
  });

  final String titleLa;
  final String scriptureLa;
  final String fruitLa;
  final String clausePt;
  final String clauseLa;
}

/// Authentic Nova Vulgata verses and traditional contemplative clauses for all
/// 20 Mysteries of the Holy Rosary.
const Map<MysteryType, List<MysteryEnrichment>> mysteryEnrichments = {
  MysteryType.gozosos: [
    MysteryEnrichment(
      titleLa: 'Annuntiatio Beatae Mariae Virginis',
      scriptureLa:
          'Et ait angelus ei: "Ne timeas, Maria, invenisti enim gratiam apud Deum. Ecce concipies in utero et paries filium..." (Lc 1, 30-31)',
      fruitLa: 'Humilitas christiana',
      clausePt: ', que por obra do Espírito Santo concebestes',
      clauseLa: ', quem, Virgo, de Spiritu Sancto concepisti',
    ),
    MysteryEnrichment(
      titleLa: 'Visitatio Beatae Mariae Virginis',
      scriptureLa:
          'Et factum est, ut audivit salutationem Mariae Elisabeth, exsultavit infans in utero eius... (Lc 1, 41)',
      fruitLa: 'Caritas erga proximum',
      clausePt: ', que levastes a Santa Isabel',
      clauseLa: ', quem, Virgo, Elisabeth visitando portasti',
    ),
    MysteryEnrichment(
      titleLa: 'Nativitas Domini Nostri Iesu Christi',
      scriptureLa:
          'Et peperit filium suum primogenitum et pannis eum involvit et reclinavit eum in praesepio... (Lc 2, 7)',
      fruitLa: 'Paupertas spiritus et abnegatio mundi',
      clausePt: ', que destes à luz em Belém',
      clauseLa: ', quem, Virgo, in Bethlehem peperisti',
    ),
    MysteryEnrichment(
      titleLa: 'Praesentatio Pueri Iesu in Templo',
      scriptureLa:
          'Et benedixit illis Simeon et dixit ad Mariam matrem eius: "Et tuam ipsius animam pertransiet gladius..." (Lc 2, 34-35)',
      fruitLa: 'Oboedientia et puritas cordis',
      clausePt: ', que apresentastes no Templo',
      clauseLa: ', quem, Virgo, in templo praesentasti',
    ),
    MysteryEnrichment(
      titleLa: 'Inventio Pueri Iesu in Templo',
      scriptureLa:
          'Et factum est, post triduum invenerunt illum in templo sedentem in medio doctorum... (Lc 2, 46)',
      fruitLa: 'Fervor in quaerendo Deum',
      clausePt: ', que reencontrastes no Templo',
      clauseLa: ', quem, Virgo, in templo invenisti',
    ),
  ],
  MysteryType.luminosos: [
    MysteryEnrichment(
      titleLa: 'Baptisma Domini in Iordane',
      scriptureLa:
          'Et ecce vox de caelis dicens: "Hic est Filius meus dilectus, in quo mihi complacui." (Mt 3, 17)',
      fruitLa: 'Fidelitas promissis baptismalibus',
      clausePt: ', que foi batizado no rio Jordão',
      clauseLa: ', qui in Iordane baptizatus est',
    ),
    MysteryEnrichment(
      titleLa: 'Nuptiae in Cana Galilaeae',
      scriptureLa:
          'Dicit mater eius ministris: "Quodcumque dixerit vobis, facite." (Io 2, 5)',
      fruitLa: 'Fiducia filialis in intercessione Mariae',
      clausePt: ', que se manifestou nas bodas de Caná',
      clauseLa: ', qui se in nuptiis in Cana revelavit',
    ),
    MysteryEnrichment(
      titleLa: 'Proclamatio Regni Dei',
      scriptureLa:
          '"Impletum est tempus, et appropinquavit regnum Dei; paenitemini et credite evangelio." (Mc 1, 15)',
      fruitLa: 'Paenitentia et conversio cordis',
      clausePt: ', que anunciou o Reino de Deus',
      clauseLa: ', qui Regnum Dei proclamavit',
    ),
    MysteryEnrichment(
      titleLa: 'Transfiguratio Domini in Monte',
      scriptureLa:
          'Et transfiguratus est ante eos; et resplenduit facies eius sicut sol, vestimenta autem eius facta sunt alba... (Mt 17, 2)',
      fruitLa: 'Desiderium sanctitatis et contemplationis',
      clausePt: ', que se transfigurou no Monte Tabor',
      clauseLa: ', qui in monte transfiguratus est',
    ),
    MysteryEnrichment(
      titleLa: 'Institutio Sanctissimae Eucharistiae',
      scriptureLa:
          '"Accipite et comedite: hoc est corpus meum... Hic est enim sanguis meus novi testamenti." (Mt 26, 26-28)',
      fruitLa: 'Adoratio et fervor eucharisticus',
      clausePt: ', que nos deu a Santíssima Eucaristia',
      clauseLa: ', qui nobis sanctissimam Eucharistiam dedit',
    ),
  ],
  MysteryType.dolorosos: [
    MysteryEnrichment(
      titleLa: 'Agonia Iesu in Horto Gethsemani',
      scriptureLa:
          'Et factus in agonia prolixius orabat. Et factus est sudor eius sicut guttae sanguinis... (Lc 22, 44)',
      fruitLa: 'Contritio de peccatis nostris',
      clausePt: ', que por nós suou sangue no Horto',
      clauseLa: ', qui pro nobis sanguinem sudavit',
    ),
    MysteryEnrichment(
      titleLa: 'Flagellatio Domini Nostri Iesu Christi',
      scriptureLa: 'Tunc ergo apprehendit Pilatus Iesum et flagellavit. (Io 19, 1)',
      fruitLa: 'Mortificatio sensuum et puritas',
      clausePt: ', que por nós foi flagelado',
      clauseLa: ', qui pro nobis flagellatus est',
    ),
    MysteryEnrichment(
      titleLa: 'Coronatio Spinis',
      scriptureLa:
          'Et milites, plectentes coronam de spinis, imposuerunt capiti eius et veste purpurea circumdederunt eum... (Io 19, 2)',
      fruitLa: 'Despectus honorum mundi et humilitas',
      clausePt: ', que por nós foi coroado de espinhos',
      clauseLa: ', qui pro nobis spinis coronatus est',
    ),
    MysteryEnrichment(
      titleLa: 'Baiulatio Crucis',
      scriptureLa:
          'Et baiulans sibi crucem exivit in eum, qui dicitur Calvariae, locum... (Io 19, 17)',
      fruitLa: 'Patientia in tribulationibus',
      clausePt: ', que por nós carregou a cruz',
      clauseLa: ', qui pro nobis crucem baiulavit',
    ),
    MysteryEnrichment(
      titleLa: 'Crucifixio et Mors Domini Nostri',
      scriptureLa:
          'Et clamans voce magna Iesus ait: "Pater, in manus tuas commendo spiritum meum." Et haec dicens exspiravit. (Lc 23, 46)',
      fruitLa: 'Amor Dei et zelus animarum',
      clausePt: ', que por nós foi crucificado e morto',
      clauseLa: ', qui pro nobis crucifixus et mortuus est',
    ),
  ],
  MysteryType.gloriosos: [
    MysteryEnrichment(
      titleLa: 'Resurrectio Domini Nostri Iesu Christi',
      scriptureLa:
          'Respondens autem angelus dixit mulieribus: "Nolite timere vos! Scio enim quod Iesum, qui crucifixus est, quaeritis. Non est hic, surrexit enim, sicut dixit." (Mt 28, 5-6)',
      fruitLa: 'Virtus theologica fidei',
      clausePt: ', que ressuscitou dos mortos',
      clauseLa: ', qui a mortuis resurrexit',
    ),
    MysteryEnrichment(
      titleLa: 'Ascensio Domini in Caelum',
      scriptureLa:
          'Et Dominus quidem Iesus, postquam locutus est eis, assumptus est in caelum et sedit a dextris Dei. (Mc 16, 19)',
      fruitLa: 'Virtus theologica spei',
      clausePt: ', que subiu aos céus',
      clauseLa: ', qui in caelum ascendit',
    ),
    MysteryEnrichment(
      titleLa: 'Descensus Spiritus Sancti',
      scriptureLa:
          'Et repleti sunt omnes Spiritu Sancto et coeperunt loqui aliis linguis... (Act 2, 4)',
      fruitLa: 'Amor divinus et zelus missionarius',
      clausePt: ', que enviou o Espírito Santo',
      clauseLa: ', qui Spiritum Sanctum misit',
    ),
    MysteryEnrichment(
      titleLa: 'Assumptio Beatae Mariae Virginis',
      scriptureLa:
          'Et signum magnum apparuit in caelo: mulier amicta sole, et luna sub pedibus eius, et super caput eius corona stellarum duodecim. (Ap 12, 1)',
      fruitLa: 'Gratia sanctae mortis',
      clausePt: ', que vos assumiu aos céus',
      clauseLa: ', qui te, Virgo, in caelum assumpsit',
    ),
    MysteryEnrichment(
      titleLa: 'Coronatio Beatae Mariae Virginis',
      scriptureLa:
          '"Tu gloria Ierusalem, tu laetitia Israel, tu honorificentia populi nostri." (Idt 15, 9)',
      fruitLa: 'Perseverantia finalis',
      clausePt: ', que vos coroou Rainha do Céu e da Terra',
      clauseLa: ', qui te, Virgo, in caelo coronavit',
    ),
  ],
};

/// Complete Latin title and prayer body for a single step.
class StepLatinContent {
  const StepLatinContent({
    required this.titleLa,
    required this.bodyLa,
  });

  final String titleLa;
  final String bodyLa;
}

const _theologicalVirtuesLa = [
  'Pro fide',
  'Pro spe',
  'Pro caritate',
];

String _romanNumeral(int n) => switch (n) {
      1 => 'I',
      2 => 'II',
      3 => 'III',
      4 => 'IV',
      5 => 'V',
      _ => '$n',
    };

/// Returns the complete Latin title and body for [step], including the full
/// St. Louis de Montfort offering, Fatima prayer, Nova Vulgata scripture on
/// mystery announcements, Versicle/Response on Salve Regina, and optional
/// contemplative clause on decade Hail Marys.
StepLatinContent? completeLatinForStep(
  RosaryStep step, {
  MysteryType? mysteryType,
  bool includeHailMaryClause = false,
}) {
  final id = step.id;
  if (id == 'closing-oremus') {
    return const StepLatinContent(
      titleLa: 'Oratio Finalis',
      bodyLa: CompleteLatinPrayers.closingOremusLa,
    );
  }
  if (id == 'closing-sub-tuum') {
    return const StepLatinContent(
      titleLa: 'Sub Tuum Praesidium',
      bodyLa: CompleteLatinPrayers.subTuumLa,
    );
  }
  if (id == 'closing-litany-loreto') {
    return const StepLatinContent(
      titleLa: 'Litaniae Lauretanae',
      bodyLa: CompleteLatinPrayers.litanyOfLoretoLa,
    );
  }

  switch (step.type) {
    case PrayerStepType.signOfCross:
      if (id == 'intro-cross' && mysteryType != null) {
        return const StepLatinContent(
          titleLa: 'Signum Crucis et Oblatio',
          bodyLa: CompleteLatinPrayers.signOfCrossAndOfferingLa,
        );
      }
      if (id == 'intro-cross') {
        return const StepLatinContent(
          titleLa: 'Signum Crucis',
          bodyLa: CompleteLatinPrayers.signOfCrossShortLa,
        );
      }
      return null;
    case PrayerStepType.creed:
      return const StepLatinContent(
        titleLa: 'Symbolum Apostolorum',
        bodyLa: CompleteLatinPrayers.creedLa,
      );
    case PrayerStepType.ourFatherPope:
      return const StepLatinContent(
        titleLa: 'Pater Noster',
        bodyLa: CompleteLatinPrayers.ourFatherLa,
      );
    case PrayerStepType.threeHailMarys:
      final idx = int.tryParse(id.split('-').last);
      final suffix = (idx != null && idx >= 1 && idx <= 3)
          ? ' (${_theologicalVirtuesLa[idx - 1]})'
          : '';
      return StepLatinContent(
        titleLa: 'Ave Maria$suffix',
        bodyLa: CompleteLatinPrayers.hailMaryLa,
      );
    case PrayerStepType.gloryBeFatima:
      return const StepLatinContent(
        titleLa: 'Gloria Patri et Oratio Fatimensis',
        bodyLa: CompleteLatinPrayers.gloryFatimaLa,
      );
    case PrayerStepType.mysteryIntro:
      if (mysteryType == null || step.decadeNumber == null) return null;
      final list = mysteryEnrichments[mysteryType];
      if (list == null) return null;
      final d = step.decadeNumber!;
      if (d < 1 || d > list.length) return null;
      final enriched = list[d - 1];
      return StepLatinContent(
        titleLa: 'Mysterium ${_romanNumeral(d)}: ${enriched.titleLa}',
        bodyLa: 'Verbum Dei: ${enriched.scriptureLa}',
      );
    case PrayerStepType.decadeOurFather:
      final d = step.decadeNumber;
      return StepLatinContent(
        titleLa: d != null
            ? 'Pater Noster (Mysterium ${_romanNumeral(d)})'
            : 'Pater Noster',
        bodyLa: CompleteLatinPrayers.ourFatherLa,
      );
    case PrayerStepType.decadeHailMary:
      if (mysteryType == null) return null; // São José / Lágrimas have own prayers
      final d = step.decadeNumber;
      final bead = step.beadInDecade;
      var body = CompleteLatinPrayers.hailMaryLa;
      if (includeHailMaryClause && d != null) {
        final list = mysteryEnrichments[mysteryType];
        if (list != null && d >= 1 && d <= list.length) {
          body = body.replaceFirst(
            'benedictus fructus ventris tui, Iesus.',
            'benedictus fructus ventris tui, Iesus${list[d - 1].clauseLa}.',
          );
        }
      }
      return StepLatinContent(
        titleLa: bead != null && d != null
            ? 'Ave Maria ($bead/10 — Mysterium ${_romanNumeral(d)})'
            : 'Ave Maria',
        bodyLa: body,
      );
    case PrayerStepType.decadeGloryFatima:
      final d = step.decadeNumber;
      if (d == null && id.startsWith('closing-large-')) return null;
      return StepLatinContent(
        titleLa: d != null
            ? 'Gloria Patri et Oratio Fatimensis (Mysterium ${_romanNumeral(d)})'
            : 'Gloria Patri et Oratio Fatimensis',
        bodyLa: CompleteLatinPrayers.gloryFatimaLa,
      );
    case PrayerStepType.salveRegina:
      if (id == 'closing-salve-regina') {
        return const StepLatinContent(
          titleLa: 'Salve Regina',
          bodyLa: CompleteLatinPrayers.salveReginaFullLa,
        );
      }
      return null;
  }
}

/// Returns the enriched step sequence for a devotion without touching the
/// canonical builders. When all optional enrichments are off (or for non-Rosary
/// devotions), returns the exact canonical sequence unchanged.
List<RosaryStep> buildEnrichedDevotionSequence(
  DevotionType devotion, {
  MysteryType? mysteryType,
  bool includeHailMaryClauses = false,
  bool includeClosingLitany = false,
}) {
  final base = buildDevotionSequence(devotion, mysteryType: mysteryType);
  if (devotion != DevotionType.rosario ||
      mysteryType == null ||
      (!includeHailMaryClauses && !includeClosingLitany)) {
    return base;
  }

  final enrichList = mysteryEnrichments[mysteryType];
  final steps = <RosaryStep>[
    for (final s in base)
      if (includeHailMaryClauses &&
          s.type == PrayerStepType.decadeHailMary &&
          s.decadeNumber != null &&
          enrichList != null &&
          s.decadeNumber! >= 1 &&
          s.decadeNumber! <= enrichList.length)
        RosaryStep(
          id: s.id,
          stepNumber: s.stepNumber,
          totalSteps: s.totalSteps,
          type: s.type,
          titlePt: s.titlePt,
          titleEn: s.titleEn,
          prayerTextPt: s.prayerTextPt.replaceFirst(
            'bendito é o fruto do vosso ventre, Jesus.',
            'bendito é o fruto do vosso ventre, Jesus${enrichList[s.decadeNumber! - 1].clausePt}.',
          ),
          prayerTextEn: s.prayerTextEn,
          latinText: (s.latinText ?? CompleteLatinPrayers.hailMaryLa).replaceFirst(
            'benedictus fructus ventris tui, Iesus.',
            'benedictus fructus ventris tui, Iesus${enrichList[s.decadeNumber! - 1].clauseLa}.',
          ),
          decadeNumber: s.decadeNumber,
          beadInDecade: s.beadInDecade,
          mystery: s.mystery,
        )
      else
        s,
  ];

  if (includeClosingLitany) {
    steps.addAll(const [
      RosaryStep(
        id: 'closing-oremus',
        stepNumber: 0,
        totalSteps: 0,
        type: PrayerStepType.salveRegina,
        titlePt: 'Oração Final (Oremos)',
        titleEn: 'Closing Prayer (Let us pray)',
        prayerTextPt: CompleteLatinPrayers.closingOremusPt,
        prayerTextEn: CompleteLatinPrayers.closingOremusEn,
        latinText: CompleteLatinPrayers.closingOremusLa,
      ),
      RosaryStep(
        id: 'closing-sub-tuum',
        stepNumber: 0,
        totalSteps: 0,
        type: PrayerStepType.salveRegina,
        titlePt: 'À Vossa Proteção (Sub Tuum Praesidium)',
        titleEn: 'We Fly to Thy Patronage',
        prayerTextPt: CompleteLatinPrayers.subTuumPt,
        prayerTextEn: CompleteLatinPrayers.subTuumEn,
        latinText: CompleteLatinPrayers.subTuumLa,
      ),
      RosaryStep(
        id: 'closing-litany-loreto',
        stepNumber: 0,
        totalSteps: 0,
        type: PrayerStepType.salveRegina,
        titlePt: 'Ladainha de Nossa Senhora',
        titleEn: 'Litany of Loreto',
        prayerTextPt: CompleteLatinPrayers.litanyOfLoretoPt,
        prayerTextEn: CompleteLatinPrayers.litanyOfLoretoEn,
        latinText: CompleteLatinPrayers.litanyOfLoretoLa,
      ),
    ]);
  }

  final total = steps.length;
  return [
    for (var i = 0; i < total; i++)
      RosaryStep(
        id: steps[i].id,
        stepNumber: i + 1,
        totalSteps: total,
        type: steps[i].type,
        titlePt: steps[i].titlePt,
        titleEn: steps[i].titleEn,
        prayerTextPt: steps[i].prayerTextPt,
        prayerTextEn: steps[i].prayerTextEn,
        latinText: steps[i].latinText,
        decadeNumber: steps[i].decadeNumber,
        beadInDecade: steps[i].beadInDecade,
        mystery: steps[i].mystery,
      ),
  ];
}

/// Pairs offered personal intentions with each decade/group (cycling cleanly
/// when fewer than 5 intentions were added).
String? intentionForDecade(List<String> intentions, int? decadeNumber) {
  if (intentions.isEmpty || decadeNumber == null || decadeNumber < 1) {
    return null;
  }
  return intentions[(decadeNumber - 1) % intentions.length];
}
