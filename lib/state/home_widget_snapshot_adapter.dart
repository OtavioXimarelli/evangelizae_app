import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations_pt.dart';
import 'providers.dart';

/// Pure-ish adapter that derives a [HomeWidgetSnapshot] from current app state.
/// Keeps `main.dart` free of domain calculations (RF-04).
Future<HomeWidgetSnapshot> buildHomeWidgetSnapshotFromRef(WidgetRef ref) async {
  final l10n = AppLocalizationsPt();
  final now = ref.read(clockProvider)();
  final dayContext = getDayContext(now);
  final preferences = ref.read(preferencesProvider);
  final mobileUx = ref.read(mobileUxProvider);
  final session = ref.read(prayerSessionProvider);
  final book = ref.read(intentionsBookProvider);

  final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
  final totalSteps = hasInProgress
      ? buildDevotionSequence(session.activeDevotion, mysteryType: session.activeMysteryType).length
      : 0;
  final stats = getPrayerStats(session.completions, now);

  String? pinned;
  for (final i in book.intentions) {
    if (i.isPinned) {
      pinned = i.text;
      break;
    }
  }

  // weekCompleted: oldest (today-6) through today
  final todayCal = getCalendarDateInTimeZone(now);
  final prayedDates = {for (final c in session.completions) c.localDate};
  final weekCompleted = <bool>[];
  for (var offset = 6; offset >= 0; offset--) {
    final d = DateTime.utc(todayCal.year, todayCal.month, todayCal.day - offset);
    weekCompleted.add(prayedDates.contains(getDateKeyFromLocalDate(d)));
  }

  final pack = ref.read(offlineLiturgyPackProvider);
  await pack.ensureLoaded();
  final client = ref.read(liturgyClientProvider);
  final daysLiturgy = <DailyLiturgy?>[];
  for (var i = 0; i < 7; i++) {
    final d = todayCal.add(Duration(days: i));
    final key = getDateKeyFromLocalDate(d);
    daysLiturgy.add(await client.getOfflineDailyLiturgy(key));
  }

  final baseGreeting = switch (dayContext.daypart) {
    Daypart.dawn => l10n.dayContextGreetingsDawn,
    Daypart.morning => l10n.dayContextGreetingsMorning,
    Daypart.afternoon => l10n.dayContextGreetingsAfternoon,
    Daypart.night => l10n.dayContextGreetingsNight,
  };
  final trimmedName = preferences.firstName.trim();
  final greeting = trimmedName.isNotEmpty ? '$baseGreeting, $trimmedName.' : '$baseGreeting.';

  return buildHomeWidgetSnapshot(
    now: now,
    palette: mobileUx.widgetPalette.name,
    greeting: greeting,
    preferredDevotion: devotionTypeNames[mobileUx.preferredDevotion] ?? 'rosario',
    completedToday: stats.completedToday,
    activePrayer: hasInProgress
        ? HomeWidgetSnapshotActivePrayer(
            devotion: devotionTypeNames[session.activeDevotion] ?? 'rosario',
            mysteryType: session.activeDevotion == DevotionType.rosario
                ? mysteryTypeNames[session.activeMysteryType]
                : null,
            currentStep: session.currentStepIndex + 1,
            totalSteps: totalSteps == 0 ? 1 : totalSteps,
          )
        : null,
    pinnedIntention: pinned,
    weekCompleted: weekCompleted,
    daysLiturgy: daysLiturgy,
    seasonLabels: {
      LiturgicalSeason.advent: l10n.dayContextSeasonsAdvent,
      LiturgicalSeason.christmas: l10n.dayContextSeasonsChristmas,
      LiturgicalSeason.lent: l10n.dayContextSeasonsLent,
      LiturgicalSeason.easter: l10n.dayContextSeasonsEaster,
      LiturgicalSeason.ordinary: l10n.dayContextSeasonsOrdinary,
    },
    mysteryLabels: {
      MysteryType.gozosos: l10n.rosaryJoyful,
      MysteryType.luminosos: l10n.rosaryLuminous,
      MysteryType.dolorosos: l10n.rosarySorrowful,
      MysteryType.gloriosos: l10n.rosaryGlorious,
    },
    devotionLabels: {
      DevotionType.rosario: l10n.rosaryDevotionRosario,
      DevotionType.saoJose: l10n.rosaryDevotionSaoJose,
      DevotionType.lagrimas: l10n.rosaryDevotionLagrimas,
    },
  );
}