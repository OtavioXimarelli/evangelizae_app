/// Pure-Dart Home Screen widget snapshot (JSON v1). The Flutter adapter
/// supplies localized labels and resolved [DailyLiturgy] values; this module
/// owns dates, state selection, Gospel excerpt extraction and serialization.
library;

import 'day_context.dart';
import 'liturgical_date.dart';
import 'liturgy_dtos.dart';
import 'prayer_state.dart' show jsIsoString;
import 'rosary_engine.dart'
    show
        DevotionType,
        MysteryType,
        devotionTypeNames,
        getDailyMysteryType,
        mysteryTypeNames,
        rosaryMysteries;

class HomeWidgetSnapshotActivePrayer {
  const HomeWidgetSnapshotActivePrayer({
    required this.devotion,
    this.mysteryType,
    required this.currentStep,
    required this.totalSteps,
    this.positionLabel,
    this.activeDecade,
    this.activeBeadInDecade,
    this.totalBeadsInDecade,
    this.activeMysteryName,
    this.activeMysteryFruit,
  });

  final String devotion;
  final String? mysteryType;
  final int currentStep;
  final int totalSteps;
  final String? positionLabel;
  final int? activeDecade;
  final int? activeBeadInDecade;
  final int? totalBeadsInDecade;
  final String? activeMysteryName;
  final String? activeMysteryFruit;

  Map<String, Object?> toJson() => <String, Object?>{
        'devotion': devotion,
        if (mysteryType != null) 'mysteryType': mysteryType,
        'currentStep': currentStep,
        'totalSteps': totalSteps,
        if (positionLabel != null) 'positionLabel': positionLabel,
        if (activeDecade != null) 'activeDecade': activeDecade,
        if (activeBeadInDecade != null) 'activeBeadInDecade': activeBeadInDecade,
        if (totalBeadsInDecade != null) 'totalBeadsInDecade': totalBeadsInDecade,
        if (activeMysteryName != null) 'activeMysteryName': activeMysteryName,
        if (activeMysteryFruit != null) 'activeMysteryFruit': activeMysteryFruit,
      };

  factory HomeWidgetSnapshotActivePrayer.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('activePrayer must be an object');
    final map = Map<String, Object?>.from(value);
    return HomeWidgetSnapshotActivePrayer(
      devotion: map['devotion'] is String ? map['devotion'] as String : 'rosario',
      mysteryType: map['mysteryType'] is String ? map['mysteryType'] as String : null,
      currentStep: map['currentStep'] is int ? map['currentStep'] as int : 1,
      totalSteps: map['totalSteps'] is int ? map['totalSteps'] as int : 1,
      positionLabel: map['positionLabel'] is String ? map['positionLabel'] as String : null,
      activeDecade: map['activeDecade'] is int ? map['activeDecade'] as int : null,
      activeBeadInDecade:
          map['activeBeadInDecade'] is int ? map['activeBeadInDecade'] as int : null,
      totalBeadsInDecade:
          map['totalBeadsInDecade'] is int ? map['totalBeadsInDecade'] as int : null,
      activeMysteryName:
          map['activeMysteryName'] is String ? map['activeMysteryName'] as String : null,
      activeMysteryFruit:
          map['activeMysteryFruit'] is String ? map['activeMysteryFruit'] as String : null,
    );
  }
}

class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    this.schemaVersion = 1,
    required this.generatedAt,
    required this.timeZone,
    required this.palette,
    this.firstName,
    this.greeting,
    required this.preferredDevotion,
    required this.completedToday,
    this.prayedDaysThisWeek = 0,
    this.activePrayer,
    this.pinnedIntention,
    required this.week,
    required this.days,
  });

  final int schemaVersion;
  final String generatedAt;
  final String timeZone;
  final String palette;
  final String? firstName;
  final String? greeting;
  final String preferredDevotion;
  final bool completedToday;
  final int prayedDaysThisWeek;
  final HomeWidgetSnapshotActivePrayer? activePrayer;
  final String? pinnedIntention;
  final List<Map<String, Object?>> week;
  final List<Map<String, Object?>> days;

  Map<String, Object?> toJson() => <String, Object?>{
        'schemaVersion': schemaVersion,
        'generatedAt': generatedAt,
        'timeZone': timeZone,
        'palette': palette,
        if (firstName != null) 'firstName': firstName,
        if (greeting != null) 'greeting': greeting,
        'preferredDevotion': preferredDevotion,
        'completedToday': completedToday,
        'prayedDaysThisWeek': prayedDaysThisWeek,
        if (activePrayer != null) 'activePrayer': activePrayer!.toJson(),
        if (pinnedIntention != null) 'pinnedIntention': pinnedIntention,
        'week': week,
        'days': days,
      };

  factory HomeWidgetSnapshot.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('snapshot must be an object');
    final map = Map<String, Object?>.from(value);
    final week = map['week'] is List
        ? [for (final e in (map['week'] as List).whereType<Map>()) Map<String, Object?>.from(e)]
        : <Map<String, Object?>>[];
    final days = map['days'] is List
        ? [for (final e in (map['days'] as List).whereType<Map>()) Map<String, Object?>.from(e)]
        : <Map<String, Object?>>[];
    final fallbackPrayedCount = week.where((w) => w['completed'] == true).length;
    return HomeWidgetSnapshot(
      schemaVersion: map['schemaVersion'] is int ? map['schemaVersion'] as int : 1,
      generatedAt: map['generatedAt'] is String ? map['generatedAt'] as String : '',
      timeZone: map['timeZone'] is String ? map['timeZone'] as String : 'America/Sao_Paulo',
      palette: map['palette'] is String ? map['palette'] as String : 'chapelGreen',
      firstName: map['firstName'] is String ? map['firstName'] as String : null,
      greeting: map['greeting'] is String ? map['greeting'] as String : null,
      preferredDevotion: map['preferredDevotion'] is String ? map['preferredDevotion'] as String : 'rosario',
      completedToday: map['completedToday'] == true,
      prayedDaysThisWeek: map['prayedDaysThisWeek'] is int
          ? map['prayedDaysThisWeek'] as int
          : fallbackPrayedCount,
      activePrayer: map['activePrayer'] == null
          ? null
          : HomeWidgetSnapshotActivePrayer.fromJson(map['activePrayer']),
      pinnedIntention: map['pinnedIntention'] is String ? map['pinnedIntention'] as String : null,
      week: week,
      days: days,
    );
  }
}

/// Extracts the Gospel excerpt per spec §4.3.
String? extractGospelExcerpt(DailyLiturgy? liturgy) {
  if (liturgy == null) return null;
  LiturgyReading? gospel;
  for (final group in liturgy.groups) {
    if (group.kind == ReadingKind.gospel && group.items.isNotEmpty) {
      gospel = group.items.first;
      break;
    }
  }
  if (gospel == null) return null;
  var text = gospel.text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text.isEmpty) return null;
  const limit = 280;
  if (text.length <= limit) return text;
  // cut at last whitespace before limit without splitting surrogate pair
  var cut = limit;
  while (cut > 0 && text.codeUnitAt(cut - 1) != 0x20) {
    cut -= 1;
  }
  if (cut == 0) cut = limit;
  // avoid splitting surrogate pair
  if (cut > 0 && _isHighSurrogate(text.codeUnitAt(cut - 1))) {
    cut -= 1;
  }
  return '${text.substring(0, cut).trimRight()}…';
}

bool _isHighSurrogate(int cu) => cu >= 0xD800 && cu <= 0xDBFF;

/// Extracts the Responsorial Psalm refrain for expanded Gospel widgets.
String? extractPsalmRefrain(DailyLiturgy? liturgy) {
  if (liturgy == null) return null;
  for (final group in liturgy.groups) {
    if (group.kind == ReadingKind.psalm && group.items.isNotEmpty) {
      final raw = group.items.first.refrain;
      if (raw == null) continue;
      final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (text.isEmpty) continue;
      const limit = 180;
      if (text.length <= limit) return text;
      var cut = limit;
      while (cut > 0 && text.codeUnitAt(cut - 1) != 0x20) {
        cut -= 1;
      }
      if (cut == 0) cut = limit;
      if (cut > 0 && _isHighSurrogate(text.codeUnitAt(cut - 1))) {
        cut -= 1;
      }
      return '${text.substring(0, cut).trimRight()}…';
    }
  }
  return null;
}

// Aliases
String? gospelExcerpt(DailyLiturgy? liturgy) => extractGospelExcerpt(liturgy);
String? extractGospelPreview(DailyLiturgy? liturgy) => extractGospelExcerpt(liturgy);
String? extractGospelVerse(DailyLiturgy? liturgy) => extractGospelExcerpt(liturgy);

const Map<LiturgicalSeason, String> _defaultSeasonLabels = {
  LiturgicalSeason.advent: 'Advento',
  LiturgicalSeason.christmas: 'Natal',
  LiturgicalSeason.lent: 'Quaresma',
  LiturgicalSeason.easter: 'Tempo Pascal',
  LiturgicalSeason.ordinary: 'Tempo Comum',
};

const Map<MysteryType, String> _defaultMysteryLabels = {
  MysteryType.gozosos: 'Mistérios Gozosos',
  MysteryType.luminosos: 'Mistérios Luminosos',
  MysteryType.dolorosos: 'Mistérios Dolorosos',
  MysteryType.gloriosos: 'Mistérios Gloriosos',
};

const Map<DevotionType, String> _defaultDevotionLabels = {
  DevotionType.rosario: 'Santo Rosário',
  DevotionType.saoJose: 'Terço de São José',
  DevotionType.lagrimas: 'Coroa das Lágrimas',
};

DevotionType _resolveDevotion(String raw) {
  for (final entry in devotionTypeNames.entries) {
    if (entry.value == raw || entry.key.name == raw) return entry.key;
  }
  return DevotionType.rosario;
}

HomeWidgetSnapshot buildHomeWidgetSnapshot({
  required DateTime now,
  String timeZone = 'America/Sao_Paulo',
  String palette = 'chapelGreen',
  String? firstName,
  String? greeting,
  String preferredDevotion = 'rosario',
  bool completedToday = false,
  HomeWidgetSnapshotActivePrayer? activePrayer,
  String? pinnedIntention,
  List<bool> weekCompleted = const <bool>[],
  List<DailyLiturgy?> daysLiturgy = const <DailyLiturgy?>[],
  List<String>? weekLabels,
  Map<LiturgicalSeason, String>? seasonLabels,
  Map<MysteryType, String>? mysteryLabels,
  Map<DevotionType, String>? devotionLabels,
}) {
  final resolvedDevotion = _resolveDevotion(preferredDevotion);
  final resolvedDevotionName = devotionTypeNames[resolvedDevotion] ?? 'rosario';
  final resolvedDevotionLabel =
      devotionLabels?[resolvedDevotion] ?? _defaultDevotionLabels[resolvedDevotion]!;

  final todayCal = getCalendarDateInTimeZone(now);
  final week = <Map<String, Object?>>[];
  var prayedDaysThisWeek = 0;
  for (var i = 0; i < 7; i++) {
    final d = todayCal.subtract(Duration(days: 6 - i));
    final key = getDateKeyFromLocalDate(d);
    final completed = i < weekCompleted.length ? weekCompleted[i] : false;
    if (completed) prayedDaysThisWeek += 1;
    week.add(<String, Object?>{
      'date': key,
      'weekday': weekLabels != null && i < weekLabels.length ? weekLabels[i] : _weekdayLabel(d),
      'completed': completed,
      'isToday': i == 6,
    });
  }
  final days = <Map<String, Object?>>[];
  for (var i = 0; i < 7; i++) {
    final d = todayCal.add(Duration(days: i));
    final key = getDateKeyFromLocalDate(d);
    final liturgy = i < daysLiturgy.length ? daysLiturgy[i] : null;
    final season = getLiturgicalSeason(d);
    final mystery = getDailyMysteryType(d);
    final mysteryGroup = rosaryMysteries[mystery];
    final firstFruit =
        mysteryGroup != null && mysteryGroup.decades.isNotEmpty
            ? mysteryGroup.decades.first.fruitPt
            : null;
    final decadeNames = mysteryGroup == null
        ? null
        : [for (final dec in mysteryGroup.decades) dec.namePt];
    final psalmRefrain = extractPsalmRefrain(liturgy);
    days.add(<String, Object?>{
      'date': key,
      'season': season.name,
      'seasonLabel': seasonLabels?[season] ?? _defaultSeasonLabels[season]!,
      'title': liturgy?.title,
      'vestmentColor': liturgy == null ? null : liturgicalColorNames[liturgy.color],
      'mysteryType': mysteryTypeNames[mystery],
      'mysteryLabel': mysteryLabels?[mystery] ?? _defaultMysteryLabels[mystery]!,
      if (firstFruit != null) 'mysteryFruit': firstFruit,
      if (decadeNames != null) 'decades': decadeNames,
      if (psalmRefrain != null) 'psalmRefrain': psalmRefrain,
      'devotion': resolvedDevotionName,
      'devotionLabel': resolvedDevotionLabel,
      'gospel': liturgy == null
          ? null
          : <String, Object?>{
              'reference': _firstGospelReference(liturgy),
              'excerpt': extractGospelExcerpt(liturgy),
            },
      'source': liturgy == null
          ? null
          : <String, Object?>{
              'provider': liturgy.source.provider,
              'fetchedAt': liturgy.source.fetchedAt,
              'freshness': liturgyFreshnessNames[liturgy.source.freshness],
            },
    });
  }
  return HomeWidgetSnapshot(
    generatedAt: jsIsoString(now),
    timeZone: timeZone,
    palette: palette,
    firstName: firstName,
    greeting: greeting,
    preferredDevotion: resolvedDevotionName,
    completedToday: completedToday,
    prayedDaysThisWeek: prayedDaysThisWeek,
    activePrayer: activePrayer,
    pinnedIntention: pinnedIntention,
    week: week,
    days: days,
  );
}

String _weekdayLabel(DateTime d) {
  const labels = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  return labels[d.weekday % 7];
}

String? _firstGospelReference(DailyLiturgy liturgy) {
  for (final group in liturgy.groups) {
    if (group.kind == ReadingKind.gospel && group.items.isNotEmpty) {
      return group.items.first.reference;
    }
  }
  return null;
}

// Alias for builder
HomeWidgetSnapshot buildSnapshot({
  required DateTime now,
  String timeZone = 'America/Sao_Paulo',
  String palette = 'chapelGreen',
  String? firstName,
  String? greeting,
  String preferredDevotion = 'rosario',
  bool completedToday = false,
  HomeWidgetSnapshotActivePrayer? activePrayer,
  String? pinnedIntention,
  List<bool> weekCompleted = const <bool>[],
  List<DailyLiturgy?> daysLiturgy = const <DailyLiturgy?>[],
  List<String>? weekLabels,
  Map<LiturgicalSeason, String>? seasonLabels,
  Map<MysteryType, String>? mysteryLabels,
  Map<DevotionType, String>? devotionLabels,
}) =>
    buildHomeWidgetSnapshot(
      now: now,
      timeZone: timeZone,
      palette: palette,
      firstName: firstName,
      greeting: greeting,
      preferredDevotion: preferredDevotion,
      completedToday: completedToday,
      activePrayer: activePrayer,
      pinnedIntention: pinnedIntention,
      weekCompleted: weekCompleted,
      daysLiturgy: daysLiturgy,
      weekLabels: weekLabels,
      seasonLabels: seasonLabels,
      mysteryLabels: mysteryLabels,
      devotionLabels: devotionLabels,
    );