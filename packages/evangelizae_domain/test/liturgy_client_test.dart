/// Port of the web repository's `src/services/liturgyService.test.ts`,
/// adapted to the injected client (mock HTTP, in-memory store, fixed
/// clock). Error codes and cache-honesty states are identical.
library;

import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart' hide MemoryStore;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

class MemoryStore implements EnumerableStore {
  final Map<String, String> data = {};

  @override
  String? getItem(String name) => data[name];

  @override
  void setItem(String name, String value) => data[name] = value;

  @override
  void removeItem(String name) => data.remove(name);

  @override
  Iterable<String> keys() => List.unmodifiable(data.keys);

  @override
  void removeByPrefix(String prefix) => data.removeWhere((key, _) => key.startsWith(prefix));
}

Map<String, Object?> apiLiturgy(String date, [String freshness = 'LIVE']) => <String, Object?>{
      'date': date,
      'title': 'Liturgia de teste',
      'color': 'GREEN',
      'prayers': <String, Object?>{},
      'groups': [
        {
          'kind': 'GOSPEL',
          'items': [
            {'title': 'Evangelho', 'reference': 'Jo 1,1', 'text': 'No princípio era o Verbo.'},
          ],
        },
      ],
      'source': {
        'provider': 'API de teste',
        'fetchedAt': '${date}T12:00:00.000Z',
        'freshness': freshness,
      },
    };

/// A real API always answers JSON as UTF-8; `http.Response` defaults to
/// latin1 without a content-type, which would corrupt accented text.
http.Response jsonResponse(Object payload, [int status = 200]) =>
    http.Response(jsonEncode(payload), status, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  setUpAll(initTimeZoneDatabase);

  MemoryStore store() => MemoryStore();

  LiturgyClient client({
    required String baseUrl,
    required MemoryStore store,
    required DateTime now,
    http.Client? httpClient,
    Duration timeout = LiturgyClient.defaultTimeout,
  }) =>
      LiturgyClient(
        apiBaseUrl: () => baseUrl,
        store: store,
        httpClient: httpClient,
        timeout: timeout,
        now: () => now,
      );

  test('returns the embedded readings when the API URL is unavailable', () async {
    final liturgy = await client(
      baseUrl: '',
      store: store(),
      now: DateTime.parse('2026-08-26T15:00:00Z'),
    ).getDailyLiturgy(force: true);
    expect(liturgy.date, '2026-08-26');
    expect(liturgy.groups.map((group) => readingKindNames[group.kind]),
        ['FIRST_READING', 'PSALM', 'GOSPEL']);
    expect(liturgy.source.freshness, LiturgyFreshness.embedded);
    expect(liturgy.source.provider, contains('Pe. António Pereira de Figueiredo'));
    expect(liturgy.source.provider, contains('Vulgata'));
    expect(liturgy.source.provider, isNot(contains('Bíblia Livre')));
  });

  test('prefers API data over embedded content during the bridge', () async {
    final mock = MockClient((request) async => jsonResponse(apiLiturgy('2026-08-26')));
    final liturgy = await client(
      baseUrl: 'https://api.example.org/api/v1',
      store: store(),
      now: DateTime.parse('2026-08-26T15:00:00Z'),
      httpClient: mock,
    ).getDailyLiturgy();
    expect(liturgy.title, 'Liturgia de teste');
    expect(liturgy.source.freshness, LiturgyFreshness.live);
  });

  for (final case_ in [
    ['2026-08-25', '2Ts 2,1-3a.14-17', 'Mt 23,23-26'],
    ['2026-08-26', '2Ts 3,6-10.16-18', 'Mt 23,27-32'],
    ['2026-08-27', '1Cor 1,1-9', 'Mt 24,42-51'],
    ['2026-08-28', '1Cor 1,17-25', 'Mt 25,1-13'],
    ['2026-08-29', 'Jr 1,17-19', 'Mc 6,17-29'],
    ['2026-08-30', 'Jr 20,7-9', 'Mt 16,21-27'],
    ['2026-08-31', '1Cor 2,1-5', 'Lc 4,16-30'],
    ['2026-09-01', '1Cor 2,10b-16', 'Lc 4,31-37'],
  ]) {
    test('keeps the reviewed references for ${case_[0]}', () async {
      final liturgy = await client(
        baseUrl: '',
        store: store(),
        now: DateTime.parse('${case_[0]}T15:00:00Z'),
      ).getDailyLiturgy(force: true);
      expect(liturgy.date, case_[0]);
      expect(liturgy.groups.first.items.first.reference, case_[1]);
      expect(liturgy.groups.last.items.first.reference, case_[2]);
    });
  }

  test('uses the America/Sao_Paulo calendar day at the UTC boundary', () async {
    final liturgy = await client(
      baseUrl: '',
      store: store(),
      now: DateTime.parse('2026-08-26T02:30:00Z'),
    ).getDailyLiturgy(force: true);
    expect(liturgy.date, '2026-08-25');
  });

  test('fails closed after the declared embedded range when the API is unavailable', () async {
    await expectLater(
      client(baseUrl: '', store: store(), now: DateTime.parse('2026-09-02T15:00:00Z'))
          .getDailyLiturgy(force: true),
      throwsA(isA<LiturgyException>().having((error) => error.code, 'code', 'LITURGY_API_URL_MISSING')),
    );
  });

  test('fetches the current day from the external API and caches it', () async {
    var calls = 0;
    String? requestedUrl;
    final mock = MockClient((request) async {
      calls += 1;
      requestedUrl = request.url.toString();
      return jsonResponse(apiLiturgy('2026-09-02'));
    });
    final liturgyClient = client(
      baseUrl: 'https://api.example.org/api/v1',
      store: store(),
      now: DateTime.parse('2026-09-02T15:00:00Z'),
      httpClient: mock,
    );

    final first = await liturgyClient.getDailyLiturgy();
    final second = await liturgyClient.getDailyLiturgy();

    expect(first.source.freshness, LiturgyFreshness.live);
    expect(second.source.freshness, LiturgyFreshness.cached);
    expect(calls, 1);
    expect(requestedUrl, contains('/liturgy/today?timezone=America%2FSao_Paulo&locale=pt-BR'));
  });

  test('returns the same-day cache when the API is unavailable', () async {
    var calls = 0;
    final mock = MockClient((request) async {
      calls += 1;
      if (calls == 1) return jsonResponse(apiLiturgy('2026-09-02'));
      throw Exception('network down');
    });
    final liturgyClient = client(
      baseUrl: 'https://api.example.org/api/v1',
      store: store(),
      now: DateTime.parse('2026-09-02T15:00:00Z'),
      httpClient: mock,
    );

    await liturgyClient.getDailyLiturgy();
    final result = await liturgyClient.getDailyLiturgy(force: true);

    expect(result.source.freshness, LiturgyFreshness.cached);
    expect(result.date, '2026-09-02');
  });

  test('accepts a well-formed reflection and preserves it in the same-day cache', () async {
    var calls = 0;
    final payload = {
      ...apiLiturgy('2026-09-02'),
      'reflection': {
        'text': 'Vigiai, pois não sabeis o dia nem a hora.',
        'attribution': 'Papa Bento XVI, Angelus de 6 de novembro de 2011',
        'reference': 'Mt 25,1-13',
      },
    };
    final mock = MockClient((request) async {
      calls += 1;
      return jsonResponse(payload);
    });
    final liturgyClient = client(
      baseUrl: 'https://api.example.org/api/v1',
      store: store(),
      now: DateTime.parse('2026-09-02T15:00:00Z'),
      httpClient: mock,
    );

    final first = await liturgyClient.getDailyLiturgy();
    final second = await liturgyClient.getDailyLiturgy();

    expect(first.reflection?.attribution, contains('Bento XVI'));
    expect(second.reflection?.text, 'Vigiai, pois não sabeis o dia nem a hora.');
    expect(second.source.freshness, LiturgyFreshness.cached);
    expect(calls, 1);
  });

  test('rejects a response with an invalid refrain', () async {
    final payload = apiLiturgy('2026-09-02');
    (payload['groups'] as List).first['items'] = [
      {...((payload['groups'] as List).first['items'] as List).first, 'refrain': 42},
    ];
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response with invalid prayers', () async {
    final payload = apiLiturgy('2026-09-02')..['prayers'] = {'collect': 42};
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response with an unparsable fetchedAt', () async {
    final payload = apiLiturgy('2026-09-02');
    (payload['source'] as Map)['fetchedAt'] = 'not-a-date';
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response with a blank reflection text', () async {
    final payload = apiLiturgy('2026-09-02')
      ..['reflection'] = {'text': '   ', 'attribution': 'Autor'};
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response with an empty reflection attribution', () async {
    final payload = apiLiturgy('2026-09-02')
      ..['reflection'] = {'text': 'Texto', 'attribution': ''};
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response with a non-string reflection reference', () async {
    final payload = apiLiturgy('2026-09-02')
      ..['reflection'] = {'text': 'Texto', 'attribution': 'Autor', 'reference': 42};
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(payload)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects a response for another date', () async {
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(apiLiturgy('2026-09-01'))),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
    );
  });

  test('rejects an API request that exceeds the timeout', () async {
    final mock = MockClient((request) async {
      await Future<void>.delayed(const Duration(seconds: 30));
      return http.Response('{}', 200);
    });
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: mock,
        timeout: const Duration(milliseconds: 50),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_API_TIMEOUT')),
    );
  });

  test('rejects an API response when no same-day cache exists', () async {
    await expectLater(
      client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => http.Response('', 503)),
      ).getDailyLiturgy(),
      throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_API_503')),
    );
  });

  group('7-day rolling offline liturgy sync', () {
    List<Map<String, Object?>> buildWindowPayload(String startDate, int days) {
      final parts = startDate.split('-').map(int.parse).toList();
      final start = DateTime.utc(parts[0], parts[1], parts[2], 12);
      return [
        for (var i = 0; i < days; i++)
          apiLiturgy(getDateKeyFromLocalDate(start.add(Duration(days: i)))),
      ];
    }

    test('shouldSyncWeeklyWindow is true when never synced and false within 7 days when full', () async {
      final mem = store();
      final startNow = DateTime.parse('2026-09-02T15:00:00Z');
      String? requestedUrl;
      final mock = MockClient((request) async {
        requestedUrl = request.url.toString();
        return jsonResponse({'items': buildWindowPayload('2026-09-02', 7)});
      });

      final initialClient = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: mem,
        now: startNow,
        httpClient: mock,
      );

      expect(initialClient.shouldSyncWeeklyWindow(), isTrue);
      expect(initialClient.countCachedInWindow(), 0);

      final written = await initialClient.syncWeeklyWindow();
      expect(written, 7);
      expect(
        requestedUrl,
        contains('/liturgy/window?from=2026-09-02&days=7&timezone=America%2FSao_Paulo&locale=pt-BR'),
      );
      expect(initialClient.countCachedInWindow(), 7);
      expect(initialClient.readSyncMeta().syncedDays, 7);
      expect(initialClient.readSyncMeta().lastSyncAt, isNotNull);
      expect(initialClient.shouldSyncWeeklyWindow(), isFalse);

      // Day +1 still has today's reading (`2026-09-03`) cached and <7 days elapsed, so sync is not due.
      final day1Client = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: mem,
        now: DateTime.parse('2026-09-03T15:00:00Z'),
      );
      expect(day1Client.countCachedInWindow(), 6);
      expect(day1Client.shouldSyncWeeklyWindow(), isFalse);

      // Removing today's reading (`2026-09-03`) makes sync due immediately.
      mem.removeItem('${LiturgyClient.cachePrefix}2026-09-03');
      expect(day1Client.shouldSyncWeeklyWindow(), isTrue);

      // At Day +7 (>= 7 calendar days since lastSyncAt), sync is due again even with full cache.
      final day7Store = store();
      for (var i = 0; i < 14; i++) {
        final d = getDateKeyFromLocalDate(DateTime.utc(2026, 9, 2, 12).add(Duration(days: i)));
        day7Store.setItem('${LiturgyClient.cachePrefix}$d', jsonEncode(apiLiturgy(d)));
      }
      day7Store.setItem(
        StorageKeys.liturgySyncMeta,
        jsonEncode({'lastSyncAt': jsIsoString(startNow), 'syncedDays': 7}),
      );
      final day7Client = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: day7Store,
        now: DateTime.parse('2026-09-09T15:00:00Z'),
      );
      expect(day7Client.countCachedInWindow(), 7);
      expect(day7Client.shouldSyncWeeklyWindow(), isTrue);
    });

    test('syncWeeklyWindow falls back to /liturgy/today when /liturgy/window returns 404', () async {
      final mem = store();
      final now = DateTime.parse('2026-09-02T15:00:00Z');
      final requestedPaths = <String>[];
      final mock = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path.endsWith('/liturgy/window')) {
          return http.Response('{"status":404}', 404);
        }
        if (request.url.path.endsWith('/liturgy/today')) {
          return jsonResponse(apiLiturgy('2026-09-02'));
        }
        return http.Response('', 404);
      });

      final fallbackClient = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: mem,
        now: now,
        httpClient: mock,
      );

      final written = await fallbackClient.syncWeeklyWindow();
      expect(written, 1);
      expect(requestedPaths, ['/api/v1/liturgy/window', '/api/v1/liturgy/today']);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-02'), isNotNull);
      expect(fallbackClient.readSyncMeta().syncedDays, 1);
      expect(fallbackClient.readSyncMeta().lastSyncAt, isNotNull);
      expect(fallbackClient.shouldSyncWeeklyWindow(), isFalse);
    });

    test('offline error leaves existing sync metadata and cached days untouched', () async {
      final mem = store();
      final originalInstant = DateTime.parse('2026-09-02T15:00:00Z');
      mem.setItem(
        '${LiturgyClient.cachePrefix}2026-09-02',
        jsonEncode(apiLiturgy('2026-09-02')),
      );
      mem.setItem(
        StorageKeys.liturgySyncMeta,
        jsonEncode({'lastSyncAt': jsIsoString(originalInstant), 'syncedDays': 1}),
      );

      final failingClient = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: mem,
        now: DateTime.parse('2026-09-03T15:00:00Z'),
        httpClient: MockClient((request) async => http.Response('', 503)),
      );

      final written = await failingClient.syncWeeklyWindow();
      expect(written, 0);
      expect(failingClient.readSyncMeta().lastSyncAt, jsIsoString(originalInstant));
      expect(failingClient.readSyncMeta().syncedDays, 1);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-02'), isNotNull);
    });

    test('pruneStaleCache removes entries older than 7 days and keeps recent/upcoming days', () {
      final mem = store();
      final now = DateTime.parse('2026-09-10T15:00:00Z');
      mem.setItem('${LiturgyClient.cachePrefix}2026-09-01', jsonEncode(apiLiturgy('2026-09-01'))); // 9 days old
      mem.setItem('${LiturgyClient.cachePrefix}2026-09-02', jsonEncode(apiLiturgy('2026-09-02'))); // 8 days old
      mem.setItem('${LiturgyClient.cachePrefix}2026-09-03', jsonEncode(apiLiturgy('2026-09-03'))); // 7 days old (kept)
      mem.setItem('${LiturgyClient.cachePrefix}2026-09-10', jsonEncode(apiLiturgy('2026-09-10'))); // today (kept)
      mem.setItem('${LiturgyClient.cachePrefix}2026-09-16', jsonEncode(apiLiturgy('2026-09-16'))); // upcoming (kept)

      final liturgyClient = client(baseUrl: '', store: mem, now: now);
      final removed = liturgyClient.pruneStaleCache(mem);

      expect(removed, 2);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-01'), isNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-02'), isNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-03'), isNotNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-10'), isNotNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-16'), isNotNull);
    });

    test('PersistenceService exportJson and deleteAll include evangelizae-liturgy-sync-v1', () {
      final mem = store();
      final now = DateTime.parse('2026-09-02T15:00:00Z');
      mem.setItem(
        StorageKeys.liturgySyncMeta,
        jsonEncode({'lastSyncAt': jsIsoString(now), 'syncedDays': 7}),
      );

      final persistence = PersistenceService(store: mem, now: () => now);
      final exported = jsonDecode(persistence.exportJson()) as Map<String, Object?>;
      final data = exported['data'] as Map<String, Object?>;
      expect(data.containsKey(StorageKeys.liturgySyncMeta), isTrue);

      persistence.deleteAll();
      expect(mem.getItem(StorageKeys.liturgySyncMeta), isNull);
    });
  });
}
