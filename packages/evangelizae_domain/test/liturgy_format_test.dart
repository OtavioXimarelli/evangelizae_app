/// Port of the web repository's `src/lib/liturgyFormat.test.ts`.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  group('formatLiturgyParagraphs', () {
    test('preserves explicit double-newline paragraph breaks', () {
      const text = 'Primeiro parágrafo da leitura.\n\nSegundo parágrafo da leitura.';
      expect(formatLiturgyParagraphs(text, 'FIRST_READING'), equals([
        'Primeiro parágrafo da leitura.',
        'Segundo parágrafo da leitura.',
      ]));
    });

    test('splits responsorial psalms into 2-sentence poetic stanzas when single-block', () {
      const psalm =
          'Dizei entre as gentes que o Senhor reinou. Porque firmou a redondeza da terra, que não será comovida. Alegrem-se os céus e regozije-se a terra. Então se regozijarão todas as árvores das selvas.';
      final stanzas = formatLiturgyParagraphs(psalm, 'PSALM');
      expect(stanzas, hasLength(2));
      expect(stanzas.first, contains('Dizei entre as gentes'));
      expect(stanzas.last, contains('Alegrem-se os céus'));
      expect(stanzas.join(' '), psalm);
    });

    test('segments long single-block Gospel readings into balanced paragraphs without altering text', () {
      const gospel =
          'Então será semelhante o reino dos céus a dez virgens que, tomando as suas lâmpadas, saíram a receber o esposo e a esposa. Mas cinco delas eram loucas, e cinco prudentes. As cinco, porém, que eram loucas, tomando as suas lâmpadas, não levaram azeite consigo; mas as prudentes levaram azeite nas suas vasilhas juntamente com as lâmpadas. E, tardando o esposo, começaram todas a cochilar e adormeceram. À meia-noite, porém, ouviu-se um clamor: “Eis aí vem o esposo, saí a recebê-lo”. Então se levantaram todas aquelas virgens e prepararam as suas lâmpadas.';
      final paragraphs = formatLiturgyParagraphs(gospel, 'GOSPEL');
      expect(paragraphs.length, greaterThan(1));
      expect(paragraphs.join(' '), gospel);
      final lengths = paragraphs.map((paragraph) => paragraph.length).toList();
      expect(lengths.reduce((a, b) => a > b ? a : b) - lengths.reduce((a, b) => a < b ? a : b),
          lessThan(120));
    });
  });

  group('tokenizeLiturgyQuotes', () {
    test('identifies direct speech quotes for typographic styling', () {
      const text = 'À meia-noite, porém, ouviu-se um clamor: “Eis aí vem o esposo, saí a recebê-lo”.';
      final tokens = tokenizeLiturgyQuotes(text);
      final mapped = [for (final token in tokens) {'type': token.type, 'value': token.value}];
      expect(mapped, equals([
        {'type': 'plain', 'value': 'À meia-noite, porém, ouviu-se um clamor: '},
        {'type': 'quote', 'value': '“Eis aí vem o esposo, saí a recebê-lo”'},
        {'type': 'plain', 'value': '.'},
      ]));
    });
  });

  group('liturgy verse and psalm response formatting', () {
    test('recognizes only verse numbers included in the reading reference', () {
      final segments = tokenizeLiturgyVerseMarkers(
        'Assim diz o Senhor: 20 Não oprimas o estrangeiro. 21 Não façais mal à viúva.',
        'Ex 22,20-21',
      );
      final mapped = [for (final segment in segments) {'type': segment.type, 'value': segment.value}];
      expect(mapped, equals([
        {'type': 'plain', 'value': 'Assim diz o Senhor: '},
        {'type': 'verse', 'value': '20'},
        {'type': 'plain', 'value': ' Não oprimas o estrangeiro. '},
        {'type': 'verse', 'value': '21'},
        {'type': 'plain', 'value': ' Não façais mal à viúva.'},
      ]));
    });

    test('formats a responsorial psalm as numbered stanzas with one refrain and response cues', () {
      const text =
          'R. Eu vos amo, ó Senhor, sois minha força e salvação. 2 Eu vos amo, ó Senhor! Sois minha força, * 3a minha rocha, meu refúgio e salvador! R. 3bc Ó meu Deus, sois o rochedo que me abriga * sois meu escudo e proteção: em vós espero! R.';
      final psalm = formatResponsorialPsalm(text, 'Sl 17(18),2-3a.3bc-4 (R. 2)');

      expect(psalm.refrain, 'Eu vos amo, ó Senhor, sois minha força e salvação.');
      expect(psalm.stanzas, equals([
        'Eu vos amo, ó Senhor! Sois minha força, / minha rocha, meu refúgio e salvador! – R.',
        'Ó meu Deus, sois o rochedo que me abriga / sois meu escudo e proteção: em vós espero! – R.',
      ]));
    });

    test('detects verses across long ranges (>30), en-dash, and cross-chapter references', () {
      final longRange = tokenizeLiturgyVerseMarkers(
        '6 Estava ali a fonte. 25 Disse a mulher. 41 Muitos creram.',
        'Jo 4,5-42',
      );
      expect(
        [for (final s in longRange) if (s.type == 'verse') s.value],
        equals(['6', '25', '41']),
      );

      final enDash = tokenizeLiturgyVerseMarkers(
        '2 O decreto saiu. 13 Uma multidão apareceu.',
        'Lc 2,1–14',
      );
      expect(
        [for (final s in enDash) if (s.type == 'verse') s.value],
        equals(['2', '13']),
      );

      final crossChapter = tokenizeLiturgyVerseMarkers(
        '14 Judas foi ter com os sumos sacerdotes. 66 Ele é réu de morte.',
        'Mt 26,14-27,66',
      );
      expect(
        [for (final s in crossChapter) if (s.type == 'verse') s.value],
        equals(['14', '66']),
      );
    });

    test('detects glued and quote-adjacent verse markers without matching prose numbers', () {
      final glued = tokenizeLiturgyVerseMarkers(
        '1Naquele tempo havia 3 anos e 12 discípulos. 20Não temas! “15 Em verdade vos digo.”',
        'Mt 1,1.15.20',
      );
      expect(
        [for (final s in glued) if (s.type == 'verse') s.value],
        equals(['1', '20', '15']),
      );

      final unicodeSuper = tokenizeLiturgyVerseMarkers(
        '¹Naquele tempo disse Jesus. ²⁰Não temas!',
      );
      expect(
        [for (final s in unicodeSuper) if (s.type == 'verse') s.value],
        equals(['1', '20']),
      );
    });

    test('handles HTML-scraped glued verses, suffix/base tolerance, colons, single-chapter books, and ignores large prose numbers',
        () {
      final scraped = tokenizeLiturgyVerseMarkers(
        'E o Verbo se fez carne14 e habitou entre nós. Senhor,15e disse: 6onde estava? 14agora sim.',
        'Jo 1,6-15',
      );
      expect(
        [for (final s in scraped) if (s.type == 'verse') s.value],
        equals(['14', '15', '6', '14']),
      );

      final suffixTolerance1 = tokenizeLiturgyVerseMarkers(
        '3 Ninguém vos engane.',
        '2Ts 2,1-3a',
      );
      expect(
        [for (final s in suffixTolerance1) if (s.type == 'verse') s.value],
        equals(['3']),
      );

      final suffixTolerance2 = tokenizeLiturgyVerseMarkers(
        '3a Tudo foi feito por meio dele.',
        'Jo 1,1-14',
      );
      expect(
        [for (final s in suffixTolerance2) if (s.type == 'verse') s.value],
        equals(['3a']),
      );

      final colonRef = tokenizeLiturgyVerseMarkers(
        '1 No princípio era o Verbo. 14 E habitou entre nós.',
        'Jo 1:1-18',
      );
      expect(
        [for (final s in colonRef) if (s.type == 'verse') s.value],
        equals(['1', '14']),
      );

      final singleChapter = tokenizeLiturgyVerseMarkers(
        '7 Grande alegria tive. 20 Sim, irmão.',
        'Flm 7-20',
      );
      expect(
        [for (final s in singleChapter) if (s.type == 'verse') s.value],
        equals(['7', '20']),
      );

      final secondJohn = tokenizeLiturgyVerseMarkers(
        '4 Alegrei-me muito. 9 Todo aquele que vai além.',
        '2Jo 4-9',
      );
      expect(
        [for (final s in secondJohn) if (s.type == 'verse') s.value],
        equals(['4', '9']),
      );

      final nonVerseNumbers = tokenizeLiturgyVerseMarkers(
        'Havia ali 5.000 homens e 200 denários não bastariam.',
        'Jo 6,1-15',
      );
      expect(
        [for (final s in nonVerseNumbers) if (s.type == 'verse') s.value],
        isEmpty,
      );
    });

    test('triggers paragraph breaks when a discourse marker follows a leading verse number', () {
      const text =
          '1 Uma grande multidão o seguia porque via os sinais que realizava em favor dos doentes. 2 Jesus subiu ao monte e ali se sentou com os discípulos. 3 Aproximava-se a Páscoa, a festa dos judeus, e muita gente acorria de toda a região. 14 Então disse Jesus aos seus discípulos que se assentassem na relva verde daquela colina, pois ali havia muita relva.';
      final paragraphs = formatLiturgyParagraphs(text, 'GOSPEL');
      expect(paragraphs.length, greaterThan(1));
      expect(paragraphs.last, startsWith('14 Então disse Jesus'));
    });
  });

  group('selectPreferredGospel', () {
    test('always prefers explicit Forma longa over Forma breve regardless of order', () {
      const shortGospel = LiturgyReading(
        title: 'Evangelho (forma breve)',
        reference: 'Mt 25,1-13',
        text: 'Texto curto.',
      );
      const longGospel = LiturgyReading(
        title: 'Evangelho (forma longa)',
        reference: 'Mt 25,1-30',
        text: 'Texto longo.',
      );

      expect(selectPreferredGospel([shortGospel, longGospel]), same(longGospel));
      expect(selectPreferredGospel([longGospel, shortGospel]), same(longGospel));
    });

    test('prefers longest text when unmarked and consolidates multiple Gospel groups', () {
      const shorter = LiturgyReading(
        title: 'Evangelho',
        reference: 'Jo 11,1-45',
        text: 'Curto.',
      );
      const longer = LiturgyReading(
        title: 'Evangelho',
        reference: 'Jo 11,1-45',
        text: 'Texto completo e mais longo do Evangelho proclamado.',
      );
      expect(selectPreferredGospel([shorter, longer]), same(longer));

      const liturgy = DailyLiturgy(
        date: '2026-09-02',
        title: 'Liturgia de teste',
        color: LiturgicalColor.green,
        collect: null,
        offerings: null,
        communion: null,
        groups: [
          LiturgyGroup(kind: ReadingKind.gospel, items: [shorter]),
          LiturgyGroup(kind: ReadingKind.gospel, items: [longer]),
        ],
        source: LiturgySource(
          provider: 'TEST',
          fetchedAt: '2026-09-02T08:00:00Z',
          freshness: LiturgyFreshness.live,
        ),
      );
      expect(selectPreferredGospelFromLiturgy(liturgy), same(longer));
    });
  });
}
