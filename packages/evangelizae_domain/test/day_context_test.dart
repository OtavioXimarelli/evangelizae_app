/// Port of the web repository's `src/lib/dayContext.test.ts` and
/// `src/lib/date.test.ts`.
library;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

DateTime d(int year, int month, int day) => DateTime.utc(year, month, day);

void main() {
  setUpAll(initTimeZoneDatabase);

  group('daypart', () {
    test('splits the liturgical hours of the day', () {
      expect(getDaypart(0), Daypart.dawn);
      expect(getDaypart(4), Daypart.dawn);
      expect(getDaypart(5), Daypart.morning);
      expect(getDaypart(11), Daypart.morning);
      expect(getDaypart(12), Daypart.afternoon);
      expect(getDaypart(17), Daypart.afternoon);
      expect(getDaypart(18), Daypart.night);
      expect(getDaypart(23), Daypart.night);
    });
  });

  group('Easter computation (Meeus/Jones/Butcher)', () {
    test('matches the official Gregorian dates for 2026-2030', () {
      expect(computeEasterSunday(2026), d(2026, 4, 5));
      expect(computeEasterSunday(2027), d(2027, 3, 28));
      expect(computeEasterSunday(2028), d(2028, 4, 16));
      expect(computeEasterSunday(2029), d(2029, 4, 1));
      expect(computeEasterSunday(2030), d(2030, 4, 21));
    });

    test('always lands on a Sunday across a century', () {
      for (var year = 2001; year <= 2100; year++) {
        expect(computeEasterSunday(year).weekday, DateTime.sunday, reason: 'Easter $year');
      }
    });
  });

  group('season boundaries', () {
    test('starts Advent on the Sunday nearest November 30', () {
      expect(computeFirstAdventSunday(2025), d(2025, 11, 30));
      expect(computeFirstAdventSunday(2026), d(2026, 11, 29));
      expect(computeFirstAdventSunday(2027), d(2027, 11, 28));
      expect(computeFirstAdventSunday(2030), d(2030, 12, 1));
    });

    test('closes Christmas with the Baptism of the Lord', () {
      expect(computeBaptismOfTheLord(2027), d(2027, 1, 10));
      expect(computeBaptismOfTheLord(2029), d(2029, 1, 7));
    });

    test('classifies representative dates of every season', () {
      // Lent: Ash Wednesday 2026 is February 18; Easter Sunday April 5.
      expect(getLiturgicalSeason(d(2026, 2, 17)), LiturgicalSeason.ordinary);
      expect(getLiturgicalSeason(d(2026, 2, 18)), LiturgicalSeason.lent);
      expect(getLiturgicalSeason(d(2026, 4, 4)), LiturgicalSeason.lent);
      // Easter season through Pentecost (May 24, 2026).
      expect(getLiturgicalSeason(d(2026, 4, 5)), LiturgicalSeason.easter);
      expect(getLiturgicalSeason(d(2026, 5, 24)), LiturgicalSeason.easter);
      expect(getLiturgicalSeason(d(2026, 5, 25)), LiturgicalSeason.ordinary);
      // Advent and Christmas spanning the year boundary.
      expect(getLiturgicalSeason(d(2026, 11, 28)), LiturgicalSeason.ordinary);
      expect(getLiturgicalSeason(d(2026, 11, 29)), LiturgicalSeason.advent);
      expect(getLiturgicalSeason(d(2026, 12, 24)), LiturgicalSeason.advent);
      expect(getLiturgicalSeason(d(2026, 12, 25)), LiturgicalSeason.christmas);
      expect(getLiturgicalSeason(d(2027, 1, 10)), LiturgicalSeason.christmas);
      expect(getLiturgicalSeason(d(2027, 1, 11)), LiturgicalSeason.ordinary);
    });
  });

  group('getDayContext', () {
    test('composes daypart, season and daily mystery from one date', () {
      final context = getDayContext(DateTime.parse('2026-12-27T22:30:00Z'));
      expect(context.daypart, Daypart.night);
      expect(context.season, LiturgicalSeason.christmas);
      expect(context.mystery, MysteryType.gloriosos);
    });

    test('uses the São Paulo calendar day at the UTC boundary', () {
      final context = getDayContext(DateTime.parse('2026-12-27T02:30:00Z'));
      expect(context.daypart, Daypart.night);
      expect(context.season, LiturgicalSeason.christmas);
      expect(context.mystery, MysteryType.gozosos);
    });
  });

  group('calendar date by timezone', () {
    test('keeps the São Paulo day before local midnight', () {
      expect(getDateKeyInTimeZone(DateTime.parse('2026-08-26T02:59:59Z')), '2026-08-25');
      expect(getDateKeyInTimeZone(DateTime.parse('2026-08-26T03:00:00Z')), '2026-08-26');
    });

    test('uses the São Paulo day for local prayer dates', () {
      expect(getLocalDateKey(DateTime.parse('2026-08-26T02:59:59Z')), '2026-08-25');
    });

    test('builds calendar keys from local date parts without reconverting them', () {
      expect(getDateKeyFromLocalDate(DateTime(2026, 9, 24, 12)), '2026-09-24');
    });
  });
}
