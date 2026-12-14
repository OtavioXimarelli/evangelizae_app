import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../rosary/prayer_launcher.dart';
import '../rosary/rosary_guide_sheet.dart';
import '../shared/chapel_page_scaffold.dart';
import 'intentions_book_sheet.dart';
import 'prayer_history_sheet.dart';

/// The personal daily sanctuary — home for the prepared user.
/// Features the Deep Chapel Green threshold hero, adaptive 1-tap prayer
/// tailored to preferred devotion and familiarity, persistent *Caderno de
/// Intenções*, quiet 7-day rhythm strip, and editorial Gospel preview.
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
    final mobileUx = ref.watch(mobileUxProvider);
    final session = ref.watch(prayerSessionProvider);
    final book = ref.watch(intentionsBookProvider);
    final stats = getPrayerStats(session.completions, now);

    final greeting = switch (dayContext.daypart) {
      Daypart.dawn => l10n.dayContextGreetingsDawn,
      Daypart.morning => l10n.dayContextGreetingsMorning,
      Daypart.afternoon => l10n.dayContextGreetingsAfternoon,
      Daypart.night => l10n.dayContextGreetingsNight,
    };
    final trimmedName = preferences.firstName.trim();
    final title = trimmedName.isNotEmpty ? '$greeting, $trimmedName.' : '$greeting.';
    final season = seasonLabel(l10n, dayContext.season);
    final mysteryName = mysteryLabel(l10n, dayContext.mystery);

    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    final activeSequence = hasInProgress
        ? buildDevotionSequence(session.activeDevotion, mysteryType: session.activeMysteryType)
        : null;

    final showReminder = preferences.reminderEnabled &&
        isReminderDue(preferences.reminderTime, preferences.reminderDismissedDate, now);

    // Today's liturgy preview: only shown when actually resolved. Loading and
    // failures stay silent on home (the Liturgy tab states them honestly).
    final liturgy = ref.watch(dailyLiturgyProvider).asData?.value;
    String? gospelReference;
    if (liturgy != null) {
      for (final group in liturgy.groups) {
        if (group.kind == ReadingKind.gospel && group.items.isNotEmpty) {
          gospelReference = group.items.first.reference;
          break;
        }
      }
    }
    final gospelExcerpt = extractGospelExcerpt(liturgy);
    final isFirstTime = session.completions.isEmpty && !hasInProgress;

    final rhythmWhisper = stats.completedToday
        ? l10n.mobileSanctuaryRhythmCompleted
        : switch (preferences.prayerWindow) {
            PrayerWindow.morning => l10n.mobileSanctuaryRhythmMorning,
            PrayerWindow.afternoon => l10n.mobileSanctuaryRhythmAfternoon,
            PrayerWindow.evening => l10n.mobileSanctuaryRhythmEvening,
          };

    final heroBadgeColor = liturgy != null
        ? _vestmentColor(liturgy.color, tokens)
        : tokens.seasonAccent;

    final firstDecade = rosaryMysteries[dayContext.mystery]?.decades.firstOrNull;
    PersonalIntention? pinnedIntention;
    for (final entry in book.intentions) {
      if (entry.isPinned) {
        pinnedIntention = entry;
        break;
      }
    }

    final maxMeasure = MediaQuery.sizeOf(context).width < 700 ? 540.0 : 720.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxMeasure),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Signature Deep Chapel Green sanctuary hero threshold
                _SanctuaryHeroCard(
                  eyebrow: l10n.sanctuaryEyebrow,
                  title: title,
                  seasonAndMystery: '$season · $mysteryName',
                  rhythmWhisper: rhythmWhisper,
                  vestmentColor: heroBadgeColor,
                ),
                const SizedBox(height: 14),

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
                        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                        onPressed: () =>
                            ref.read(preferencesProvider.notifier).dismissReminderForToday(),
                        child: Text(l10n.sanctuaryDismissReminder),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Primary adaptive prayer invitation or resume card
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
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ((session.currentStepIndex + 1) / activeSequence.length)
                              .clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: tokens.paperDeep,
                          color: tokens.oxblood,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ChapelPrimaryButton(
                        label: l10n.sanctuaryResumeAction,
                        onPressed: () => PrayerLauncher.launch(context, ref),
                      ),
                    ],
                  ),
                )
              else
                ChapelPanel(
                  elevated: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ChapelEyebrow(
                        mobileUx.preferredDevotion == DevotionType.rosario
                            ? l10n.sanctuaryBeginEyebrow
                            : devotionLabel(l10n, mobileUx.preferredDevotion),
                        accent: true,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        mobileUx.preferredDevotion == DevotionType.rosario
                            ? l10n.sanctuaryBeginTitle(mysteryName)
                            : l10n.mobileSanctuaryBeginDevotionTitle(
                                devotionLabel(l10n, mobileUx.preferredDevotion),
                              ),
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stats.completedToday
                            ? l10n.sanctuaryCompletedToday
                            : isFirstTime
                                ? l10n.sanctuaryEmptyBody
                                : switch (mobileUx.preferredDevotion) {
                                    DevotionType.rosario => l10n.sanctuaryRosaryDescription,
                                    DevotionType.saoJose => l10n.rosaryDevotionSaoJoseDescription,
                                    DevotionType.lagrimas => l10n.rosaryDevotionLagrimasDescription,
                                  },
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: stats.completedToday ? tokens.success : tokens.mutedInk,
                        ),
                      ),
                      if (mobileUx.preferredDevotion == DevotionType.rosario &&
                          firstDecade != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: tokens.paper,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.rule),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.mobileSanctuaryFirstMysteryPreview(firstDecade.namePt),
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n.mobileSanctuaryMysteryFruit(firstDecade.fruitPt),
                                style: textTheme.bodySmall?.copyWith(color: tokens.seasonAccent),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!session.isCompleted && session.intentions.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: tokens.paper,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.rule),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.bookmark_border, size: 16, color: tokens.seasonAccent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.mobileSanctuaryPreparedIntentions(session.intentions.length),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: tokens.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (mobileUx.familiarity == PrayerFamiliarity.beginner) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              shape: const StadiumBorder(),
                              side: BorderSide(color: tokens.rule),
                            ),
                            onPressed: () => showRosaryGuideSheet(context),
                            icon: Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                              color: tokens.seasonAccent,
                            ),
                            label: Text(l10n.mobileSanctuaryBeginnerGuidePill),
                          ),
                        ),
                      ] else if (mobileUx.familiarity == PrayerFamiliarity.returning) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.mobileSanctuaryReturningWhisper,
                          style: textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: tokens.mutedInk,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ChapelPrimaryButton(
                        label: mobileUx.preferredDevotion == DevotionType.rosario
                            ? l10n.sanctuaryBeginAction
                            : l10n.mobileSanctuaryBeginDevotionAction,
                        onPressed: () => PrayerLauncher.launch(context, ref),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          onPressed: onBeginRosary,
                          child: Text(l10n.mobileSanctuaryBrowseDevotions),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              // Quiet 7-day rhythm strip (§2 & §3.6) — opens the private history.
              _SevenDayRhythmCard(
                now: now,
                completions: session.completions,
                stats: stats,
                onOpenHistory: () => showPrayerHistorySheet(
                  context: context,
                  completions: session.completions,
                ),
              ),

              const SizedBox(height: 20),

              // Caderno de Intenções (persistent personal intention book)
              ChapelPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChapelEyebrow(l10n.mobileIntentionsBookEyebrow),
                    const SizedBox(height: 8),
                    Text(l10n.mobileIntentionsBookTitle, style: textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (pinnedIntention != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.paper,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: tokens.rule),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.push_pin, size: 15, color: tokens.seasonAccent),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l10n.mobileIntentionsBookPinnedLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: tokens.seasonAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pinnedIntention.text,
                              style: textTheme.bodyMedium?.copyWith(
                                fontFamily: 'Source Serif 4',
                                color: tokens.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (book.intentions.length > 1) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.mobileIntentionsBookCountSummary(book.intentions.length),
                          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                        ),
                      ],
                    ] else if (book.intentions.isNotEmpty) ...[
                      Text(
                        l10n.mobileIntentionsBookCountSummary(book.intentions.length),
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        book.intentions.last.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(fontFamily: 'Source Serif 4'),
                      ),
                    ] else
                      Text(
                        l10n.mobileIntentionsBookEmptyBody,
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ChapelSecondaryButton(
                        label: l10n.mobileIntentionsBookOpenAction,
                        onPressed: () => showIntentionsBookSheet(context),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Daily Liturgy entry point with editorial Gospel preview
              ChapelPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChapelEyebrow(l10n.sanctuaryLiturgyEyebrow),
                    const SizedBox(height: 10),
                    Text(l10n.sanctuaryLiturgyTitle, style: textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (liturgy != null) ...[
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              width: 4,
                              decoration: BoxDecoration(
                                color: _vestmentColor(liturgy.color, tokens),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    liturgy.title,
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (gospelReference != null) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      '${l10n.liturgyGOSPEL}: $gospelReference',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: tokens.seasonAccent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (gospelExcerpt != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          '«$gospelExcerpt»',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            fontFamily: 'Source Serif 4',
                            fontStyle: FontStyle.italic,
                            height: 1.5,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    ] else
                      Text(
                        l10n.sanctuaryLiturgyBody,
                        style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                      ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ChapelSecondaryButton(
                        label: l10n.sanctuaryLiturgyAction,
                        onPressed: onOpenLiturgy,
                      ),
                    ),
                  ],
                ),
              ),

              // Quiet, dismissible public-beta notice
              if (!preferences.betaNoticeDismissed) ...[
                const SizedBox(height: 20),
                ChapelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChapelEyebrow(l10n.betaEyebrow),
                      const SizedBox(height: 8),
                      Text(l10n.betaTitle, style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        l10n.betaBody,
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                        onPressed: () => ref.read(preferencesProvider.notifier).dismissBeta(),
                        child: Text(l10n.betaDismiss),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            ),
          ),
        ),
      ),
    );
  }

  Color _vestmentColor(LiturgicalColor color, ChapelTokens tokens) => switch (color) {
        LiturgicalColor.green => tokens.success,
        LiturgicalColor.white => tokens.brass,
        LiturgicalColor.red => tokens.oxblood,
        LiturgicalColor.purple => const Color(0xFF5C4A72),
        LiturgicalColor.rose => const Color(0xFFB56B7A),
      };
}

class _SanctuaryHeroCard extends StatelessWidget {
  const _SanctuaryHeroCard({
    required this.eyebrow,
    required this.title,
    required this.seasonAndMystery,
    required this.rhythmWhisper,
    required this.vestmentColor,
  });

  final String eyebrow;
  final String title;
  final String seasonAndMystery;
  final String rhythmWhisper;
  final Color vestmentColor;

  static const _ivory = Color(0xFFF6EFE2);
  static const _ivoryMuted = Color(0xFFD6CEC0);
  static const _brassPale = Color(0xFFE7D4A7);

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTheme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.14),
            offset: const Offset(0, 12),
            blurRadius: 28,
          ),
        ],
      ),
      child: Material(
        color: tokens.chapel,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: _brassPale.withValues(alpha: isDark ? 0.22 : 0.30),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -14,
              top: -12,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.12,
                  child: Theme(
                    data: baseTheme.copyWith(
                      extensions: [
                        tokens.copyWith(
                          ink: _ivory,
                          seasonAccent: _brassPale,
                        ),
                      ],
                    ),
                    child: const EvangelizaeMark(
                      size: 120,
                      withBadgeBackground: false,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 20,
                        height: 1,
                        color: _brassPale.withValues(alpha: 0.72),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          eyebrow.toUpperCase(),
                          style: baseTheme.textTheme.labelSmall?.copyWith(
                            color: _brassPale,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Source Serif 4',
                      fontSize: 26,
                      fontWeight: FontWeight(600),
                      letterSpacing: -0.4,
                      height: 1.1,
                      color: _ivory,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: tokens.chapelSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _brassPale.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: vestmentColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              seasonAndMystery,
                              style: baseTheme.textTheme.bodySmall?.copyWith(
                                color: _ivory,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            color: _brassPale.withValues(alpha: 0.24),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '✣',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1,
                              color: _brassPale.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: _brassPale.withValues(alpha: 0.24),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rhythmWhisper,
                    style: baseTheme.textTheme.bodySmall?.copyWith(
                      color: _ivoryMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SevenDayRhythmCard extends StatelessWidget {
  const _SevenDayRhythmCard({
    required this.now,
    required this.completions,
    required this.stats,
    required this.onOpenHistory,
  });

  final DateTime now;
  final List<PrayerCompletion> completions;
  final PrayerStats stats;
  final VoidCallback onOpenHistory;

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

    return Semantics(
      button: true,
      label: l10n.mobileHistoryOpen,
      child: ChapelPanel(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onOpenHistory,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: ChapelEyebrow(l10n.sanctuaryStatsTitle)),
                    Icon(Icons.chevron_right, size: 20, color: tokens.mutedInk),
                  ],
                ),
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
                    Flexible(
                      child: Text(
                        l10n.sanctuaryTotalSummary(stats.totalRosariesPrayed),
                        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        stats.lastCompletionDate != null
                            ? '${l10n.sanctuaryLastLabel}: ${_formatShortDate(stats.lastCompletionDate!)}'
                            : l10n.sanctuaryNever,
                        textAlign: TextAlign.end,
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                    ),
                  ],
                ),
                // Understated, never-pressuring continuity note.
                if (stats.consecutiveDays >= 2) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.sanctuaryStreakSummary(stats.consecutiveDays),
                    style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                ],
              ],
            ),
          ),
        ),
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
