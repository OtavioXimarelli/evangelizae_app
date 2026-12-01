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
  });
}
