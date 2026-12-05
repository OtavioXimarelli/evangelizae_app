import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../rosary/rosary_prayer_screen.dart';
import '../shared/chapel_page_scaffold.dart';

/// The personal daily sanctuary — home for the prepared user.
/// Personalized greeting by time of day, today's mystery, resume card for
/// an interrupted session, the quiet 7-day rhythm strip, and a daily
/// liturgy entry point.
class SanctuaryPage extends ConsumerWidget {
  const SanctuaryPage({
    super.key,
    required this.onBeginRosary,
    required this.onOpenLiturgy,
  });

  final VoidCallback onBeginRosary;
  final VoidCallback onOpenLiturgy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final preferences = ref.watch(preferencesProvider);
    final session = ref.watch(prayerSessionProvider);
    final stats = getPrayerStats(session.completions, now);

    final greeting = switch (dayContext.daypart) {
      Daypart.dawn => l10n.dayContextGreetingsDawn,
      Daypart.morning => l10n.dayContextGreetingsMorning,
      Daypart.afternoon => l10n.dayContextGreetingsAfternoon,
      Daypart.night => l10n.dayContextGreetingsNight,
    };
    final title = preferences.firstName.isNotEmpty
        ? '$greeting, ${preferences.firstName}.'
        : '$greeting.';
    final season = seasonLabel(l10n, dayContext.season);
    final mysteryName = mysteryLabel(l10n, dayContext.mystery);

    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    final activeSequence = hasInProgress
        ? buildDevotionSequence(session.activeDevotion, mysteryType: session.activeMysteryType)
        : null;

    final showReminder = preferences.reminderEnabled &&
        isReminderDue(preferences.reminderTime, preferences.reminderDismissedDate, now);

    return ChapelPageScaffold(
      eyebrow: l10n.sanctuaryEyebrow,
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$season · ${l10n.dayContextMysteryOfTheDay}: $mysteryName',
            style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 24),

          // Quiet internal reminder (opt-in only)
          if (showReminder) ...[
            ChapelPanel(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.sanctuaryReminderTitle, style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(l10n.sanctuaryReminderBody, style: textTheme.bodySmall),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => ref.read(preferencesProvider.notifier).dismissReminderForToday(),
                    child: Text(l10n.sanctuaryDismissReminder),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Primary prayer invitation or resume card
          if (hasInProgress && activeSequence != null)
            ChapelPanel(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChapelEyebrow(l10n.sanctuaryResumeEyebrow, accent: true),
                  const SizedBox(height: 10),
                  Text(l10n.sanctuaryResumeTitle, style: textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    '${session.activeDevotion == DevotionType.rosario ? mysteryLabel(l10n, session.activeMysteryType) : devotionLabel(l10n, session.activeDevotion)} · ${l10n.sanctuaryStepProgress(session.currentStepIndex + 1, activeSequence.length)}',
                    style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const RosaryPrayerScreen(),
                      ),
                    ),
                    child: Text(l10n.sanctuaryResumeAction),
                  ),
                ],
              ),
            )
          else
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChapelEyebrow(l10n.sanctuaryBeginEyebrow, accent: true),
                  const SizedBox(height: 10),
                  Text(l10n.sanctuaryBeginTitle(mysteryName), style: textTheme.headlineMedium),
                  const SizedBox(height: 10),
                  Text(
                    stats.completedToday ? l10n.sanctuaryCompletedToday : l10n.sanctuaryRosaryDescription,
                    style: textTheme.bodyMedium?.copyWith(
                      color: stats.completedToday ? tokens.success : tokens.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: onBeginRosary,
                    child: Text(
                      stats.totalRosariesPrayed == 0
                          ? l10n.sanctuaryBeginAction
                          : l10n.sanctuaryBeginAction,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // Quiet 7-day rhythm strip (§2 & §3.6)
          _SevenDayRhythmCard(
            now: now,
            completions: session.completions,
            stats: stats,
          ),

          const SizedBox(height: 20),

          // Daily Liturgy entry point
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChapelEyebrow(l10n.sanctuaryLiturgyEyebrow),
                const SizedBox(height: 10),
                Text(l10n.sanctuaryLiturgyTitle, style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  l10n.sanctuaryLiturgyBody,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: onOpenLiturgy,
                    child: Text(l10n.sanctuaryLiturgyAction),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SevenDayRhythmCard extends StatelessWidget {
  const _SevenDayRhythmCard({
    required this.now,
    required this.completions,
    required this.stats,
  });

  final DateTime now;
  final List<PrayerCompletion> completions;
  final PrayerStats stats;

  static const _weekdayLetters = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final prayedDates = {for (final c in completions) c.localDate};
    final todayCal = getCalendarDateInTimeZone(now);
    final days = [
      for (var offset = 6; offset >= 0; offset--)
        DateTime.utc(todayCal.year, todayCal.month, todayCal.day - offset),
    ];

    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChapelEyebrow(l10n.sanctuaryStatsTitle),
          const SizedBox(height: 14),
          Semantics(
            label: l10n.sanctuaryWeekDotsLabel,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final day in days)
                  _DayDot(
                    letter: _weekdayLetters[day.weekday - 1],
                    prayed: prayedDates.contains(getDateKeyFromLocalDate(day)),
                    isToday: day == todayCal,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.sanctuaryTotalSummary(stats.totalRosariesPrayed),
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                stats.lastCompletionDate != null
                    ? _formatShortDate(stats.lastCompletionDate!)
                    : l10n.sanctuaryNever,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatShortDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    return '${parts[2]}/${parts[1]}';
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.letter,
    required this.prayed,
    required this.isToday,
  });

  final String letter;
  final bool prayed;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final statusLabel = prayed ? l10n.sanctuaryDotPrayed : l10n.sanctuaryDotMissed;

    return Semantics(
      label: '$letter: $statusLabel',
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: prayed ? tokens.seasonAccent : tokens.paperDeep,
              border: Border.all(
                color: isToday ? tokens.oxblood : (prayed ? tokens.seasonAccent : tokens.rule),
                width: isToday ? 1.8 : 1,
              ),
            ),
            child: prayed
                ? const Icon(Icons.check, size: 14, color: Color(0xFFFFFAF0))
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            letter,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? tokens.ink : tokens.mutedInk,
                ),
          ),
        ],
      ),
    );
  }
}
