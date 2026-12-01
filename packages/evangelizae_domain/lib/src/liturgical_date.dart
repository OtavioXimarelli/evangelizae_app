/// `America/Sao_Paulo` calendar semantics — direct port of the web
/// repository's `src/lib/date.ts`. The liturgical day always follows the
/// São Paulo time zone unless the product explicitly introduces user time
/// zones (see `AGENTS.md` / `MOBILE_PORT_GUIDE.md`).
library;

import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const String kLiturgicalTimeZone = 'America/Sao_Paulo';

/// Loads the bundled IANA time-zone database. Pure Dart; call once before
/// using the time-zone helpers (tests call it in `setUpAll`, the app calls
/// it during startup).
void initTimeZoneDatabase() {
  tzdata.initializeTimeZones();
}

class DateParts {
  const DateParts({required this.year, required this.month, required this.day, required this.hour, required this.minute});

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
}

DateParts getDatePartsInTimeZone(DateTime instant, {String timeZone = kLiturgicalTimeZone}) {
  final local = tz.TZDateTime.from(instant, tz.getLocation(timeZone));
  return DateParts(year: local.year, month: local.month, day: local.day, hour: local.hour, minute: local.minute);
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// The `YYYY-MM-DD` calendar key for [instant] in the São Paulo time zone.
String getLocalDateKey(DateTime instant, {String timeZone = kLiturgicalTimeZone}) {
  final parts = getDatePartsInTimeZone(instant, timeZone: timeZone);
  return '${parts.year}-${_twoDigits(parts.month)}-${_twoDigits(parts.day)}';
}

/// Builds a calendar key from an already-local [date] without reconverting
/// it through any time zone. Calendar dates in this package are represented
/// as UTC DateTimes so the machine's local time zone never leaks in.
String getDateKeyFromLocalDate(DateTime date) {
  return '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';
}

String getDateKeyInTimeZone(DateTime instant, {String timeZone = kLiturgicalTimeZone}) {
  return getLocalDateKey(instant, timeZone: timeZone);
}

/// The São Paulo calendar day for [instant] as a standalone calendar date
/// (noon UTC, mirroring the web's local-noon representation). Only the
/// year/month/day/weekday parts are meaningful.
DateTime getCalendarDateInTimeZone(DateTime instant, {String timeZone = kLiturgicalTimeZone}) {
  final parts = getDatePartsInTimeZone(instant, timeZone: timeZone);
  return DateTime.utc(parts.year, parts.month, parts.day, 12);
}

/// Whole calendar days between two `YYYY-MM-DD` keys (`later - earlier`).
int calendarDayDifference(String earlier, String later) {
  final earlierParts = earlier.split('-').map(int.parse).toList();
  final laterParts = later.split('-').map(int.parse).toList();
  final earlierUtc = DateTime.utc(earlierParts[0], earlierParts[1], earlierParts[2]);
  final laterUtc = DateTime.utc(laterParts[0], laterParts[1], laterParts[2]);
  return laterUtc.difference(earlierUtc).inDays;
}

String getResolvedTimeZone() => kLiturgicalTimeZone;
