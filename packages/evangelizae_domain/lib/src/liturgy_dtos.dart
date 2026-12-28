/// Daily-liturgy DTOs and validation — port of the DTO layer of the web
/// repository's `src/services/liturgyService.ts` (shapes mirror
/// `contracts/evangelizae-v1.openapi.yaml`). Validation is deliberately
/// strict and identical to the web: a response that does not match the
/// contract is a failure, never a partial render.
library;

enum LiturgicalColor { green, white, red, purple, rose }

const liturgicalColorNames = {
  LiturgicalColor.green: 'GREEN',
  LiturgicalColor.white: 'WHITE',
  LiturgicalColor.red: 'RED',
  LiturgicalColor.purple: 'PURPLE',
  LiturgicalColor.rose: 'ROSE',
};

enum ReadingKind { firstReading, psalm, secondReading, gospel, extra }

const readingKindNames = {
  ReadingKind.firstReading: 'FIRST_READING',
  ReadingKind.psalm: 'PSALM',
  ReadingKind.secondReading: 'SECOND_READING',
  ReadingKind.gospel: 'GOSPEL',
  ReadingKind.extra: 'EXTRA',
};

enum LiturgyFreshness { live, cached, embedded }

const liturgyFreshnessNames = {
  LiturgyFreshness.live: 'LIVE',
  LiturgyFreshness.cached: 'CACHED',
  LiturgyFreshness.embedded: 'EMBEDDED',
};

class LiturgySource {
  const LiturgySource({required this.provider, required this.fetchedAt, required this.freshness});

  final String provider;
  final String fetchedAt;
  final LiturgyFreshness freshness;
}

class LiturgyReflection {
  const LiturgyReflection({required this.text, required this.attribution, this.reference});

  final String text;
  final String attribution;
  final String? reference;
}

class LiturgyAntiphons {
  const LiturgyAntiphons({this.entrance, this.communion});

  final String? entrance;
  final String? communion;

  bool get isEmpty =>
      (entrance == null || entrance!.trim().isEmpty) &&
      (communion == null || communion!.trim().isEmpty);

  bool get isNotEmpty => !isEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
        if (entrance != null) 'entrance': entrance,
        if (communion != null) 'communion': communion,
      };
}

class LiturgyReading {
  const LiturgyReading({required this.title, required this.text, this.reference, this.refrain});

  final String title;
  final String? reference;
  final String text;
  final String? refrain;
}

class LiturgyGroup {
  const LiturgyGroup({required this.kind, required this.items});

  final ReadingKind kind;
  final List<LiturgyReading> items;
}

class DailyLiturgy {
  const DailyLiturgy({
    required this.date,
    required this.title,
    required this.color,
    required this.collect,
    required this.offerings,
    required this.communion,
    required this.groups,
    required this.source,
    this.reflection,
    this.antiphons,
  });

  final String date;
  final String title;
  final LiturgicalColor color;
  final String? collect;
  final String? offerings;
  final String? communion;
  final List<LiturgyGroup> groups;
  final LiturgyReflection? reflection;
  final LiturgyAntiphons? antiphons;
  final LiturgySource source;

  DailyLiturgy asCached() => _copyWith(source: LiturgySource(
        provider: source.provider,
        fetchedAt: source.fetchedAt,
        freshness: LiturgyFreshness.cached,
      ));

  DailyLiturgy _copyWith({LiturgySource? source}) => DailyLiturgy(
        date: date,
        title: title,
        color: color,
        collect: collect,
        offerings: offerings,
        communion: communion,
        groups: groups,
        reflection: reflection,
        antiphons: antiphons,
        source: source ?? this.source,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'date': date,
        'title': title,
        'color': liturgicalColorNames[color],
        'prayers': {
          if (collect != null) 'collect': collect,
          if (offerings != null) 'offerings': offerings,
          if (communion != null) 'communion': communion,
        },
        'groups': [
          for (final group in groups)
            {
              'kind': readingKindNames[group.kind],
              'items': [
                for (final item in group.items)
                  {
                    'title': item.title,
                    if (item.reference != null) 'reference': item.reference,
                    'text': item.text,
                    if (item.refrain != null) 'refrain': item.refrain,
                  },
              ],
            },
        ],
        if (reflection != null)
          'reflection': {
            'text': reflection!.text,
            'attribution': reflection!.attribution,
            if (reflection!.reference != null) 'reference': reflection!.reference,
          },
        if (antiphons != null) 'antiphons': antiphons!.toJson(),
        'source': {
          'provider': source.provider,
          'fetchedAt': source.fetchedAt,
          'freshness': liturgyFreshnessNames[source.freshness],
        },
      };
}

bool _isLiturgicalColor(Object? value) =>
    value == 'GREEN' || value == 'WHITE' || value == 'RED' || value == 'PURPLE' || value == 'ROSE';

bool _isReadingKind(Object? value) =>
    value == 'FIRST_READING' || value == 'PSALM' || value == 'SECOND_READING' || value == 'GOSPEL' || value == 'EXTRA';

bool _isLiturgyReading(Object? value) {
  if (value is! Map || value['title'] is! String || value['text'] is! String) return false;
  return (value['reference'] == null || value['reference'] is String) &&
      (value['refrain'] == null || value['refrain'] is String);
}

bool _isLiturgyGroup(Object? value) {
  return value is Map &&
      _isReadingKind(value['kind']) &&
      value['items'] is List &&
      (value['items'] as List).isNotEmpty &&
      (value['items'] as List).every(_isLiturgyReading);
}

bool _isLiturgyReflection(Object? value) {
  if (value is! Map || value['text'] is! String || (value['text'] as String).trim().isEmpty) {
    return false;
  }
  if (value['attribution'] is! String || (value['attribution'] as String).trim().isEmpty) {
    return false;
  }
  return value['reference'] == null || value['reference'] is String;
}

bool _isLiturgyAntiphons(Object? value) {
  if (value is! Map) return false;
  const antiphonKeys = {'entrance', 'communion'};
  if (value.keys.any((key) => !antiphonKeys.contains(key))) return false;
  return value.values.every((entry) => entry == null || entry is String);
}

/// Validates an untrusted JSON payload against the daily-liturgy contract
/// for [expectedDate]. Exactly as strict as the web's `isDailyLiturgy`.
bool isDailyLiturgy(Object? value, String expectedDate) {
  if (value is! Map ||
      value['date'] != expectedDate ||
      value['title'] is! String ||
      (value['title'] as String).trim().isEmpty ||
      !_isLiturgicalColor(value['color'])) {
    return false;
  }
  final prayers = value['prayers'];
  final groups = value['groups'];
  if (prayers is! Map ||
      groups is! List ||
      groups.isEmpty ||
      !groups.every(_isLiturgyGroup)) {
    return false;
  }
  const prayerKeys = {'collect', 'offerings', 'communion'};
  if (prayers.keys.any((key) => !prayerKeys.contains(key)) ||
      !prayers.values.every((prayer) => prayer == null || prayer is String)) {
    return false;
  }
  final source = value['source'];
  if (source is! Map ||
      source['provider'] is! String ||
      (source['provider'] as String).trim().isEmpty ||
      source['fetchedAt'] is! String) {
    return false;
  }
  try {
    DateTime.parse(source['fetchedAt'] as String);
  } catch (_) {
    return false;
  }
  if (value['reflection'] != null && !_isLiturgyReflection(value['reflection'])) return false;
  if (value['antiphons'] != null && !_isLiturgyAntiphons(value['antiphons'])) return false;
  return source['freshness'] == 'LIVE' || source['freshness'] == 'CACHED';
}

/// Validates a trusted bundled offline-pack entry. Same strictness as
/// [isDailyLiturgy], but accepts `EMBEDDED` freshness. API validation must
/// never accept `EMBEDDED`; use this only for the trusted bundled pack.
bool isTrustedOfflineLiturgy(Object? value, String expectedDate) {
  if (value is! Map ||
      value['date'] != expectedDate ||
      value['title'] is! String ||
      (value['title'] as String).trim().isEmpty ||
      !_isLiturgicalColor(value['color'])) {
    return false;
  }
  final prayers = value['prayers'];
  final groups = value['groups'];
  if (prayers is! Map ||
      groups is! List ||
      groups.isEmpty ||
      !groups.every(_isLiturgyGroup)) {
    return false;
  }
  const prayerKeys = {'collect', 'offerings', 'communion'};
  if (prayers.keys.any((key) => !prayerKeys.contains(key)) ||
      !prayers.values.every((prayer) => prayer == null || prayer is String)) {
    return false;
  }
  final source = value['source'];
  if (source is! Map ||
      source['provider'] is! String ||
      (source['provider'] as String).trim().isEmpty ||
      source['fetchedAt'] is! String) {
    return false;
  }
  try {
    DateTime.parse(source['fetchedAt'] as String);
  } catch (_) {
    return false;
  }
  if (value['reflection'] != null && !_isLiturgyReflection(value['reflection'])) return false;
  if (value['antiphons'] != null && !_isLiturgyAntiphons(value['antiphons'])) return false;
  return source['freshness'] == 'EMBEDDED';
}

// Aliases for the trusted offline validator.
bool isEmbeddedDailyLiturgy(Object? value, String expectedDate) =>
    isTrustedOfflineLiturgy(value, expectedDate);

bool isOfflinePackLiturgy(Object? value, String expectedDate) =>
    isTrustedOfflineLiturgy(value, expectedDate);

bool isEmbeddedLiturgy(Object? value, String expectedDate) =>
    isTrustedOfflineLiturgy(value, expectedDate);

/// Decodes a validated payload into a [DailyLiturgy]. Only call after
/// [isDailyLiturgy] (or for the embedded data, which is trusted at build).
DailyLiturgy dailyLiturgyFromJson(Object? value) {
  final map = value as Map;
  final reflection = map['reflection'];
  final antiphons = map['antiphons'];
  final prayers = map['prayers'] as Map;
  return DailyLiturgy(
    date: map['date'] as String,
    title: map['title'] as String,
    color: liturgicalColorNames.entries
        .firstWhere((entry) => entry.value == map['color'])
        .key,
    collect: prayers['collect'] as String?,
    offerings: prayers['offerings'] as String?,
    communion: prayers['communion'] as String?,
    groups: [
      for (final group in map['groups'] as List)
        LiturgyGroup(
          kind: readingKindNames.entries.firstWhere((entry) => entry.value == group['kind']).key,
          items: [
            for (final item in group['items'] as List)
              LiturgyReading(
                title: item['title'] as String,
                reference: item['reference'] as String?,
                text: item['text'] as String,
                refrain: item['refrain'] as String?,
              ),
          ],
        ),
    ],
    reflection: reflection == null
        ? null
        : LiturgyReflection(
            text: reflection['text'] as String,
            attribution: reflection['attribution'] as String,
            reference: reflection['reference'] as String?,
          ),
    antiphons: antiphons == null
        ? null
        : LiturgyAntiphons(
            entrance: (antiphons as Map)['entrance'] as String?,
            communion: antiphons['communion'] as String?,
          ),
    source: LiturgySource(
      provider: map['source']['provider'] as String,
      fetchedAt: map['source']['fetchedAt'] as String,
      freshness: map['source']['freshness'] == 'EMBEDDED'
          ? LiturgyFreshness.embedded
          : map['source']['freshness'] == 'CACHED'
              ? LiturgyFreshness.cached
              : LiturgyFreshness.live,
    ),
  );
}
