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
    TimeZoneProvider? timeZoneProvider,
    LocaleProvider? localeProvider,
  }) =>
      LiturgyClient(
        apiBaseUrl: () => baseUrl,
        store: store,
        httpClient: httpClient,
        timeout: timeout,
        now: () => now,
        timeZoneProvider: timeZoneProvider,
        localeProvider: localeProvider,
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

  test('fetches the current day from the external API with headers and caches it', () async {
    var calls = 0;
    http.Request? capturedRequest;
    final mock = MockClient((request) async {
      calls += 1;
      capturedRequest = request;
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
    expect(capturedRequest, isNotNull);
    expect(capturedRequest!.url.path.endsWith('/liturgy/today'), isTrue);
    expect(capturedRequest!.url.queryParameters, isEmpty);
    expect(capturedRequest!.headers['X-Timezone'], 'America/Sao_Paulo');
    expect(capturedRequest!.headers['Accept-Language'], 'pt-BR');
    expect(capturedRequest!.headers['Accept'], 'application/json');
    expect(capturedRequest!.headers.containsKey('Authorization'), isFalse);
  });

  group('header-based API contract', () {
    test('uses the device IANA timezone header and resolves today in that zone', () async {
      http.Request? capturedRequest;
      final mock = MockClient((request) async {
        capturedRequest = request;
        return jsonResponse(apiLiturgy('2026-09-02'));
      });
      final liturgy = await client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T01:30:00Z'),
        httpClient: mock,
        timeZoneProvider: () async => 'Europe/Lisbon',
      ).getDailyLiturgy();

      expect(liturgy.date, '2026-09-02');
      expect(capturedRequest!.headers['X-Timezone'], 'Europe/Lisbon');
      expect(capturedRequest!.url.queryParameters, isEmpty);
    });

    test('falls back to America/Sao_Paulo when device timezone is fixed offset or invalid',
        () async {
      for (final badZone in ['-03:00', 'GMT-03:00', 'Invalid/Zone', '']) {
        String? sentTimezone;
        final mock = MockClient((request) async {
          sentTimezone = request.headers['X-Timezone'];
          return jsonResponse(apiLiturgy('2026-09-02'));
        });
        await client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-09-02T15:00:00Z'),
          httpClient: mock,
          timeZoneProvider: () => badZone,
        ).getDailyLiturgy();

        expect(sentTimezone, 'America/Sao_Paulo', reason: 'badZone="$badZone"');
      }
    });

    test('normalizes Accept-Language to pt-BR for unsupported or short OS locales', () async {
      for (final rawLocale in ['en-US', 'pt', 'pt_BR', null]) {
        String? sentLocale;
        final mock = MockClient((request) async {
          sentLocale = request.headers['Accept-Language'];
          return jsonResponse(apiLiturgy('2026-09-02'));
        });
        await client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-09-02T15:00:00Z'),
          httpClient: mock,
          localeProvider: () => rawLocale,
        ).getDailyLiturgy();

        expect(sentLocale, 'pt-BR', reason: 'rawLocale="$rawLocale"');
      }
    });

    test('parses, caches, and validates optional antiphons and nullable fields', () async {
      final mem = store();
      final payload = {
        ...apiLiturgy('2026-09-02'),
        'prayers': {'collect': null, 'offerings': null, 'communion': null},
        'reflection': null,
        'antiphons': {
          'entrance': 'Sede para mim um Deus protetor.',
          'communion': 'Eu sou o pão da vida.',
        },
      };
      var calls = 0;
      final liturgyClient = client(
        baseUrl: 'https://api.example.org/api/v1',
        store: mem,
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async {
          calls += 1;
          return jsonResponse(payload);
        }),
      );

      final first = await liturgyClient.getDailyLiturgy();
      final second = await liturgyClient.getDailyLiturgy();

      expect(calls, 1);
      expect(first.antiphons?.entrance, 'Sede para mim um Deus protetor.');
      expect(first.antiphons?.communion, 'Eu sou o pão da vida.');
      expect(second.antiphons?.entrance, 'Sede para mim um Deus protetor.');
      expect(second.antiphons?.communion, 'Eu sou o pão da vida.');
      expect(second.collect, isNull);
      expect(second.reflection, isNull);

      final partialPayload = {
        ...apiLiturgy('2026-09-02'),
        'antiphons': {'entrance': 'Apenas entrada'},
      };
      final partial = await client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async => jsonResponse(partialPayload)),
      ).getDailyLiturgy();
      expect(partial.antiphons?.entrance, 'Apenas entrada');
      expect(partial.antiphons?.communion, isNull);

      final invalidPayload = {
        ...apiLiturgy('2026-09-02'),
        'antiphons': {'entrance': 42},
      };
      await expectLater(
        client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-09-02T15:00:00Z'),
          httpClient: MockClient((request) async => jsonResponse(invalidPayload)),
        ).getDailyLiturgy(),
        throwsA(isA<LiturgyException>().having((e) => e.code, 'code', 'LITURGY_RESPONSE_INVALID')),
      );
    });

    test('parses 400 INVALID_REQUEST and rethrows even on embedded date', () async {
      final errorBody = {
        'timestamp': '2026-08-25T15:00:00Z',
        'status': 400,
        'error': 'Bad Request',
        'code': 'INVALID_REQUEST',
        'message': 'Missing X-Timezone header',
        'path': '/api/v1/liturgy/today',
      };
      await expectLater(
        client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-08-25T15:00:00Z'),
          httpClient: MockClient((request) async => jsonResponse(errorBody, 400)),
        ).getDailyLiturgy(),
        throwsA(
          isA<LiturgyException>()
              .having((e) => e.code, 'code', 'INVALID_REQUEST')
              .having((e) => e.apiCode, 'apiCode', 'INVALID_REQUEST')
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', 'Missing X-Timezone header')
              .having((e) => e.isInvalidRequest, 'isInvalidRequest', isTrue),
        ),
      );
    });

    test('syncWeeklyWindow does not fall back to /liturgy/today on 400 INVALID_REQUEST', () async {
      final requestedPaths = <String>[];
      final errorBody = {
        'status': 400,
        'code': 'INVALID_REQUEST',
        'message': 'Invalid X-Timezone header',
      };
      final written = await client(
        baseUrl: 'https://api.example.org/api/v1',
        store: store(),
        now: DateTime.parse('2026-09-02T15:00:00Z'),
        httpClient: MockClient((request) async {
          requestedPaths.add(request.url.path);
          return jsonResponse(errorBody, 400);
        }),
      ).syncWeeklyWindow();

      expect(written, 0);
      expect(requestedPaths, ['/api/v1/liturgy/window']);
    });

    test('parses 503 LITURGY_UNAVAILABLE and never substitutes embedded fallback', () async {
      final errorBody = {
        'status': 503,
        'code': 'LITURGY_UNAVAILABLE',
        'message': 'Today not synced yet',
      };
      await expectLater(
        client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-08-25T15:00:00Z'),
          httpClient: MockClient((request) async => jsonResponse(errorBody, 503)),
        ).getDailyLiturgy(),
        throwsA(
          isA<LiturgyException>()
              .having((e) => e.code, 'code', 'LITURGY_UNAVAILABLE')
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.isLiturgyUnavailable, 'isLiturgyUnavailable', isTrue),
        ),
      );
    });

    test('parses 503 STORAGE_UNAVAILABLE structured error code', () async {
      final errorBody = {
        'status': 503,
        'code': 'STORAGE_UNAVAILABLE',
        'message': 'Database unreachable',
      };
      await expectLater(
        client(
          baseUrl: 'https://api.example.org/api/v1',
          store: store(),
          now: DateTime.parse('2026-09-02T15:00:00Z'),
          httpClient: MockClient((request) async => jsonResponse(errorBody, 503)),
        ).getDailyLiturgy(),
        throwsA(
          isA<LiturgyException>()
              .having((e) => e.code, 'code', 'STORAGE_UNAVAILABLE')
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.isStorageUnavailable, 'isStorageUnavailable', isTrue),
        ),
      );
    });

    test('refetches instead of serving yesterday cache after local date rollover', () async {
      final mem = store();
      var currentNow = DateTime.parse('2026-09-02T23:55:00-03:00');
      var calls = 0;
      final mock = MockClient((request) async {
        calls += 1;
        final date = getDateKeyInTimeZone(currentNow);
        return jsonResponse(apiLiturgy(date));
      });
      final liturgyClient = LiturgyClient(
        apiBaseUrl: () => 'https://api.example.org/api/v1',
        store: mem,
        httpClient: mock,
        now: () => currentNow,
      );

      final day1 = await liturgyClient.getDailyLiturgy();
      expect(day1.date, '2026-09-02');
      expect(calls, 1);

      currentNow = DateTime.parse('2026-09-03T00:05:00-03:00');
      final day2 = await liturgyClient.getDailyLiturgy();
      expect(day2.date, '2026-09-03');
      expect(day2.source.freshness, LiturgyFreshness.live);
      expect(calls, 2);
    });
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
      http.Request? capturedRequest;
      final mock = MockClient((request) async {
        capturedRequest = request;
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
      expect(capturedRequest, isNotNull);
      expect(capturedRequest!.url.path.endsWith('/liturgy/window'), isTrue);
      expect(capturedRequest!.url.queryParameters, {'from': '2026-09-02', 'days': '7'});
      expect(capturedRequest!.headers['X-Timezone'], 'America/Sao_Paulo');
      expect(capturedRequest!.headers['Accept-Language'], 'pt-BR');
      expect(capturedRequest!.headers['Accept'], 'application/json');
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

    test('ingestCachedPayloads validates entries, caches valid ones, skips invalid, and updates metadata', () {
      final mem = store();
      final now = DateTime.parse('2026-09-02T15:00:00Z');
      final liturgyClient = client(baseUrl: '', store: mem, now: now);

      final ingested = liturgyClient.ingestCachedPayloads({
        '2026-09-02': jsonEncode(apiLiturgy('2026-09-02')),
        '2026-09-03': jsonEncode(apiLiturgy('2026-09-03')),
        '2026-09-04': jsonEncode(apiLiturgy('2026-09-99')), // wrong date
        '2026-09-05': '{not-json',
        'bad-key': jsonEncode(apiLiturgy('2026-09-05')),
      });

      expect(ingested, 2);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-02'), isNotNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-03'), isNotNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-04'), isNull);
      expect(mem.getItem('${LiturgyClient.cachePrefix}2026-09-05'), isNull);
      expect(liturgyClient.readSyncMeta().lastSyncAt, jsIsoString(now));
      expect(liturgyClient.readSyncMeta().syncedDays, 2);
    });
  });
}
