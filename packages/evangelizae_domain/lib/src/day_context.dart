/// Daypart, liturgical season, and the composed day context — port of the
/// web repository's `src/lib/dayContext.ts`. Calendar dates are UTC
/// DateTimes (year/month/day/weekday are the meaningful parts).
library;

import 'liturgical_date.dart';
import 'rosary_engine.dart';

enum Daypart { dawn, morning, afternoon, night }

enum LiturgicalSeason { advent, christmas, lent, easter, ordinary }

class DayContext {
  const DayContext({required this.daypart, required this.season, required this.mystery});

  final Daypart daypart;
  final LiturgicalSeason season;
  final MysteryType mystery;
}

DateTime _addDays(DateTime base, int days) => base.add(Duration(days: days));

Daypart getDaypart(int hour) {
  if (hour < 5) return Daypart.dawn;
  if (hour < 12) return Daypart.morning;
  if (hour < 18) return Daypart.afternoon;
  return Daypart.night;
}

/// Meeus/Jones/Butcher algorithm for Gregorian Easter Sunday.
DateTime computeEasterSunday(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = (h + l - 7 * m + 114) % 31 + 1;
  return DateTime.utc(year, month, day);
}

/// First Sunday of Advent: the Sunday on or nearest to November 30.
DateTime computeFirstAdventSunday(int year) {
  final nov30 = DateTime.utc(year, 11, 30);
  final back = nov30.weekday % 7; // JS getDay(): 0 Sunday … 6 Saturday
  final forward = (7 - back) % 7;
  return _addDays(nov30, forward < back ? forward : -back);
}

/// Feast of the Baptism of the Lord closes Christmas time:
/// the Sunday after January 6, or January 7 when Epiphany falls on a Sunday.
DateTime computeBaptismOfTheLord(int year) {
  final epiphany = DateTime.utc(year, 1, 6);
  final dow = epiphany.weekday % 7;
  if (dow == 0) return DateTime.utc(year, 1, 7);
  return _addDays(epiphany, 7 - dow);
}

class _SeasonSegment {
  const _SeasonSegment({required this.season, required this.start, required this.end});

  final LiturgicalSeason season;
  final DateTime start;
  final DateTime end;
}

List<_SeasonSegment> _buildSegments(int year) {
  final easter = computeEasterSunday(year);
  final ashWednesday = _addDays(easter, -46);
  final pentecost = _addDays(easter, 49);
  final adventStart = computeFirstAdventSunday(year);
  final baptismNextYear = computeBaptismOfTheLord(year + 1);

  return [
    _SeasonSegment(season: LiturgicalSeason.lent, start: ashWednesday, end: easter),
    _SeasonSegment(season: LiturgicalSeason.easter, start: easter, end: _addDays(pentecost, 1)),
    _SeasonSegment(season: LiturgicalSeason.advent, start: adventStart, end: DateTime.utc(year, 12, 25)),
    _SeasonSegment(
      season: LiturgicalSeason.christmas,
      start: DateTime.utc(year, 12, 25),
      end: _addDays(baptismNextYear, 1),
    ),
    _SeasonSegment(
      season: LiturgicalSeason.ordinary,
      start: DateTime.utc(year, 1, 1),
      end: ashWednesday,
    ),
    _SeasonSegment(season: LiturgicalSeason.ordinary, start: _addDays(pentecost, 1), end: adventStart),
  ];
}

LiturgicalSeason getLiturgicalSeason(DateTime date) {
  for (var offset = -1; offset <= 1; offset++) {
    final year = date.year + offset;
    for (final segment in _buildSegments(year)) {
      if (!date.isBefore(segment.start) && date.isBefore(segment.end)) return segment.season;
    }
  }
  return LiturgicalSeason.ordinary;
}

/// Composes daypart, season, and the day's mystery from one instant.
DayContext getDayContext(DateTime now) {
  final calendarDate = getCalendarDateInTimeZone(now);
  final hour = getDatePartsInTimeZone(now).hour;
  return DayContext(
    daypart: getDaypart(hour),
    season: getLiturgicalSeason(calendarDate),
    mystery: getDailyMysteryType(calendarDate),
  );
}
