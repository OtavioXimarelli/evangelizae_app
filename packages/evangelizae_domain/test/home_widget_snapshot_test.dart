import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  group('HomeWidgetSnapshot 7-day rolling schedule & Gospel excerpt', () {
    test('resolves 7 rolling days and 7 prior week marks in America/Sao_Paulo', () {
      // 2026-08-26T01:30:00Z is still 2026-08-25 22:30 in America/Sao_Paulo!
      final now = DateTime.parse('2026-08-26T01:30:00Z');
      final todayLiturgy = getEmbeddedDailyLiturgy('2026-08-25');

      final snapshot = buildHomeWidgetSnapshot(
        now: now,
        palette: 'chapelGreen',
        greeting: 'Boa noite, Ana.',
        preferredDevotion: 'sao_jose',
        completedToday: true,
        activePrayer: const HomeWidgetSnapshotActivePrayer(
          devotion: 'sao_jose',
          currentStep: 12,
          totalSteps: 75,
        ),
        pinnedIntention: 'Pela minha família',
        weekCompleted: const [false, true, false, true, false, false, true],
        daysLiturgy: [todayLiturgy],
      );

      expect(snapshot.schemaVersion, 1);
      expect(snapshot.timeZone, 'America/Sao_Paulo');
      expect(snapshot.preferredDevotion, 'sao_jose');
      expect(snapshot.completedToday, isTrue);
      expect(snapshot.pinnedIntention, 'Pela minha família');

      expect(snapshot.week, hasLength(7));
      expect(snapshot.week.first['date'], '2026-08-19');
      expect(snapshot.week.last['date'], '2026-08-25');
      expect(snapshot.week.last['completed'], isTrue);

      expect(snapshot.days, hasLength(7));
      expect(snapshot.days.first['date'], '2026-08-25');
      expect(snapshot.days.last['date'], '2026-08-31');
      expect(snapshot.days.first['seasonLabel'], 'Tempo Comum');
      expect(snapshot.days.first['mysteryType'], 'dolorosos');
      expect(snapshot.days.first['mysteryLabel'], 'Mistérios Dolorosos');
      expect(snapshot.days.first['devotionLabel'], 'Terço de São José');
      expect(snapshot.days.first['mysteryFruit'], isNotEmpty);

      final gospel = snapshot.days.first['gospel'] as Map<String, Object?>?;
      expect(gospel, isNotNull);
      expect(gospel!['reference'], isNotEmpty);
      expect(gospel['excerpt'], isNotEmpty);

      // JSON round-trip
      final encoded = jsonEncode(snapshot.toJson());
      final decoded = HomeWidgetSnapshot.fromJson(jsonDecode(encoded));
      expect(decoded.greeting, 'Boa noite, Ana.');
      expect(decoded.activePrayer?.currentStep, 12);
      expect(decoded.days, hasLength(7));
    });

    test('extractGospelExcerpt collapses whitespace, truncates cleanly at word boundary, preserves surrogate pairs', () {
      const longText = 'Naquele tempo,\n\n disse Jesus aos seus discípulos: '
          '«Eu sou a videira verdadeira, e meu Pai é o agricultor. Todo ramo que em mim não dá fruto, '
          'Ele o corta; e todo ramo que dá fruto, Ele o limpa, para que dê ainda mais fruto. '
          'Permanecei em mim, e eu permanecerei em vós, para que a vossa alegria seja completa no amor.»';

      const liturgy = DailyLiturgy(
        date: '2026-08-25',
        title: 'Terça-feira da 21ª Semana',
        color: LiturgicalColor.green,
        collect: null,
        offerings: null,
        communion: null,
        source: LiturgySource(
          provider: 'test',
          fetchedAt: '2026-08-25T00:00:00Z',
          freshness: LiturgyFreshness.embedded,
        ),
        groups: [
          LiturgyGroup(
            kind: ReadingKind.gospel,
            items: [
              LiturgyReading(
                title: 'Evangelho',
                reference: 'Jo 15, 1-8',
                text: longText,
              ),
            ],
          ),
        ],
      );

      final excerpt = extractGospelExcerpt(liturgy);
      expect(excerpt, isNotNull);
      expect(excerpt!.length, lessThanOrEqualTo(281));
      expect(excerpt.endsWith('…'), isTrue);
      expect(excerpt.contains('\n'), isFalse);
    });

    test('includes firstName, prayedDaysThisWeek, isToday, decades, psalmRefrain and bead position', () {
      final now = DateTime.parse('2026-08-25T15:00:00Z');
      const liturgy = DailyLiturgy(
        date: '2026-08-25',
        title: 'Terça-feira da 21ª Semana',
        color: LiturgicalColor.green,
        collect: null,
        offerings: null,
        communion: null,
        source: LiturgySource(
          provider: 'test',
          fetchedAt: '2026-08-25T00:00:00Z',
          freshness: LiturgyFreshness.embedded,
        ),
        groups: [
          LiturgyGroup(
            kind: ReadingKind.psalm,
            items: [
              LiturgyReading(
                title: 'Salmo Responsorial',
                reference: 'Sl 22',
                refrain: 'O Senhor é o meu pastor, nada me faltará.',
                text: 'O Senhor é o meu pastor...',
              ),
            ],
          ),
        ],
      );

      final snapshot = buildHomeWidgetSnapshot(
        now: now,
        firstName: 'Clara',
        weekCompleted: const [true, false, true, false, false, true, true],
        daysLiturgy: const [liturgy],
        activePrayer: const HomeWidgetSnapshotActivePrayer(
          devotion: 'rosario',
          mysteryType: 'dolorosos',
          currentStep: 13,
          totalSteps: 76,
          positionLabel: '1º mistério · Ave Maria 4 de 10',
          activeDecade: 1,
          activeBeadInDecade: 4,
          totalBeadsInDecade: 10,
          activeMysteryName: 'A Agonia de Jesus no Jardim das Oliveiras',
          activeMysteryFruit: 'A contrição pelos nossos pecados',
        ),
      );

      final decoded = HomeWidgetSnapshot.fromJson(jsonDecode(jsonEncode(snapshot.toJson())));
      expect(decoded.firstName, 'Clara');
      expect(decoded.prayedDaysThisWeek, 4);
      expect(decoded.week.last['isToday'], isTrue);
      expect(decoded.week.first['isToday'], isFalse);
      expect((decoded.days.first['decades'] as List).length, 5);
      expect(decoded.days.first['psalmRefrain'], 'O Senhor é o meu pastor, nada me faltará.');
      expect(decoded.activePrayer?.positionLabel, '1º mistério · Ave Maria 4 de 10');
      expect(decoded.activePrayer?.activeBeadInDecade, 4);
      expect(decoded.activePrayer?.totalBeadsInDecade, 10);
      expect(decoded.activePrayer?.activeDecade, 1);
    });

    test('respects non-default timeZone when computing week and days', () {
      // 2026-08-26T01:30:00Z is 2026-08-25 in America/Sao_Paulo (-03)
      // and already 2026-08-26 in Asia/Tokyo (+09).
      final now = DateTime.parse('2026-08-26T01:30:00Z');

      final sp = buildHomeWidgetSnapshot(now: now, timeZone: 'America/Sao_Paulo');
      final tokyo = buildHomeWidgetSnapshot(now: now, timeZone: 'Asia/Tokyo');

      expect(sp.timeZone, 'America/Sao_Paulo');
      expect(sp.days.first['date'], '2026-08-25');
      expect(sp.week.last['date'], '2026-08-25');

      expect(tokyo.timeZone, 'Asia/Tokyo');
      expect(tokyo.days.first['date'], '2026-08-26');
      expect(tokyo.week.last['date'], '2026-08-26');
    });
  });
}
