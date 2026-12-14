import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  group('IntentionsBookState CRUD, limits & pinning', () {
    test('add trims text, rejects empty/over-140, caps at 12, auto-pins first', () {
      var book = IntentionsBookState.empty;

      // Empty/whitespace ignored
      book = addPersonalIntention(book, '   ');
      expect(book.intentions, isEmpty);

      // Over 140 ignored
      book = addPersonalIntention(book, 'a' * 141);
      expect(book.intentions, isEmpty);

      // First entry is auto-pinned when isPinned is null
      book = addPersonalIntention(book, '  Pela minha família  ', id: 'i1', createdAt: 't1');
      expect(book.intentions, hasLength(1));
      expect(book.intentions.first.text, 'Pela minha família');
      expect(book.intentions.first.isPinned, isTrue);

      // Second entry does not steal pin unless requested
      book = addPersonalIntention(book, 'Pela Igreja', id: 'i2', createdAt: 't2');
      expect(book.intentions, hasLength(2));
      expect(book.intentions[0].isPinned, isTrue);
      expect(book.intentions[1].isPinned, isFalse);

      // Adding up to 12 works; 13th is ignored
      for (var n = 3; n <= 13; n++) {
        book = addPersonalIntention(book, 'Intenção $n', id: 'i$n', createdAt: 't$n');
      }
      expect(book.intentions, hasLength(12));
    });

    test('pin enforces single-pin invariant and unpin clears pin', () {
      var book = IntentionsBookState.empty;
      book = addPersonalIntention(book, 'Primeira', id: 'a');
      book = addPersonalIntention(book, 'Segunda', id: 'b');
      book = addPersonalIntention(book, 'Terceira', id: 'c');

      book = pinPersonalIntention(book, 'c');
      expect(book.intentions.where((e) => e.isPinned).map((e) => e.id), ['c']);

      book = editPersonalIntention(book, 'c', 'Terceira editada');
      expect(book.intentions.last.text, 'Terceira editada');

      book = unpinPersonalIntention(book, 'c');
      expect(book.intentions.where((e) => e.isPinned), isEmpty);

      book = removePersonalIntention(book, 'b');
      expect(book.intentions.map((e) => e.id), ['a', 'c']);
    });

    test('seedSessionIntentions places pinned first, deduplicates, caps at 5', () {
      var book = IntentionsBookState.empty;
      book = addPersonalIntention(book, 'Primeira', id: '1');
      book = addPersonalIntention(book, 'Segunda', id: '2');
      book = addPersonalIntention(book, 'Terceira', id: '3');
      book = addPersonalIntention(book, 'Quarta', id: '4');
      book = addPersonalIntention(book, 'Quinta', id: '5');
      book = addPersonalIntention(book, 'Sexta', id: '6');
      book = pinPersonalIntention(book, '4');

      final seeded = seedSessionIntentions(book);
      expect(seeded, hasLength(5));
      expect(seeded.first, 'Quarta');
      expect(seeded, containsAllInOrder(['Quarta', 'Primeira', 'Segunda', 'Terceira', 'Quinta']));
    });
  });

  group('PersistenceService export/import/deleteAll with intentions book', () {
    test('round-trips evangelizae-intentions and rejects malformed import', () {
      final store = MemoryStore();
      final service = PersistenceService(
        store: store,
        now: () => DateTime.parse('2026-08-25T10:00:00Z'),
      );

      var book = addPersonalIntention(IntentionsBookState.empty, 'Pela paz', id: 'p1');
      book = addPersonalIntention(book, 'Pelos enfermos', id: 'p2');
      service.saveIntentionsBook(book);

      final exported = service.exportJson();
      final decoded = jsonDecode(exported) as Map<String, Object?>;
      final data = decoded['data'] as Map<String, Object?>;
      expect(data.containsKey(StorageKeys.intentionsBook), isTrue);

      service.deleteAll();
      expect(service.loadIntentionsBook().intentions, isEmpty);

      final restoredCount = service.importJson(exported);
      expect(restoredCount, 1);
      final reloaded = service.loadIntentionsBook();
      expect(reloaded.intentions, hasLength(2));
      expect(reloaded.intentions.first.text, 'Pela paz');
      expect(reloaded.intentions.first.isPinned, isTrue);

      // Malformed evangelizae-intentions (>12 entries) rejected before partial write
      final badPayload = jsonEncode({
        'format': PersistenceService.exportFormat,
        'version': PersistenceService.exportVersion,
        'data': {
          StorageKeys.intentionsBook: {
            'state': {
              'intentions': [
                for (var i = 0; i < 13; i++)
                  {'id': 'x$i', 'text': 'Item $i', 'isPinned': false, 'createdAt': ''},
              ],
            },
            'version': 1,
          },
        },
      });
      expect(() => service.importJson(badPayload), throwsFormatException);
    });
  });

  group('recoverIntentionsBook', () {
    test('recover keeps valid entries from 13-entry book', () {
      final raw = <String, Object?>{
        'state': {
          'intentions': [
            for (var i = 0; i < 13; i++)
              {'id': 'i$i', 'text': 't$i', 'isPinned': false, 'createdAt': ''},
          ],
        },
        'version': 1,
      };
      final recovered = recoverIntentionsBook(raw);
      expect(recovered.intentions.length, 12);
    });

    test('recover skips damaged entry', () {
      final raw = <String, Object?>{
        'state': {
          'intentions': [
            {'id': 'a', 'text': 'ok', 'isPinned': false, 'createdAt': ''},
            'not-an-object',
            {'id': 'b', 'text': 'ok2', 'isPinned': false, 'createdAt': ''},
          ],
        },
        'version': 1,
      };
      final recovered = recoverIntentionsBook(raw);
      expect(recovered.intentions.length, 2);
    });

    test('recover dedupes ids', () {
      final raw = <String, Object?>{
        'state': {
          'intentions': [
            {'id': 'a', 'text': 'one', 'isPinned': false, 'createdAt': ''},
            {'id': 'a', 'text': 'two', 'isPinned': false, 'createdAt': ''},
          ],
        },
        'version': 1,
      };
      final recovered = recoverIntentionsBook(raw);
      expect(recovered.intentions.map((e) => e.id).toSet().length, 2);
    });

    test('recover keeps only first pin', () {
      final raw = <String, Object?>{
        'state': {
          'intentions': [
            {'id': 'a', 'text': 'one', 'isPinned': true, 'createdAt': ''},
            {'id': 'b', 'text': 'two', 'isPinned': true, 'createdAt': ''},
          ],
        },
        'version': 1,
      };
      final recovered = recoverIntentionsBook(raw);
      expect(recovered.intentions.where((e) => e.isPinned).length, 1);
    });
  });
}
