import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';
import 'rosary_guide_sheet.dart';
import 'rosary_prayer_screen.dart';

/// Rosary & devotions gate tab: resume an interrupted session, start today's
/// mystery or any of the 4 mysteries, or pray the São José / Lágrimas
/// devotions. All three devotions use the canonical pure-Dart engine.
class RosaryPage extends ConsumerWidget {
  const RosaryPage({super.key, this.onReturnToSanctuary, this.scrollController});

  final VoidCallback? onReturnToSanctuary;
  final ScrollController? scrollController;

  Future<void> _openPrayer(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => RosaryPrayerScreen(onReturnToSanctuary: onReturnToSanctuary),
      ),
    );
  }

  Future<void> _startSession(
    BuildContext context,
    WidgetRef ref, {
    required DevotionType devotion,
    MysteryType? mysteryType,
  }) async {
    final session = ref.read(prayerSessionProvider);
    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    if (hasInProgress) {
      final l10n = AppLocalizations.of(context);
      final replace = await showChapelConfirm(
        context: context,
        title: l10n.sanctuaryOfferTodayMystery,
        body: l10n.sanctuaryReplaceSessionConfirm,
        confirmLabel: l10n.commonContinue,
        cancelLabel: l10n.commonCancel,
        isDestructive: true,
      );
      if (replace != true || !context.mounted) return;
    }

    ref.read(prayerSessionProvider.notifier).start(
          devotion: devotion,
          mysteryType: mysteryType,
        );
    if (context.mounted) {
      await _openPrayer(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final todayMystery = getDayContext(now).mystery;
    final session = ref.watch(prayerSessionProvider);
    final rosaryGuideSeen = ref.watch(preferencesProvider.select((p) => p.rosaryGuideSeen));
    final preferredDevotion = ref.watch(mobileUxProvider.select((ux) => ux.preferredDevotion));

    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    final activeSequence = hasInProgress
        ? buildDevotionSequence(session.activeDevotion, mysteryType: session.activeMysteryType)
        : null;

    final otherMysteries = MysteryType.values.where((m) => m != todayMystery).toList();

    return ChapelPageScaffold(
      scrollController: scrollController,
      eyebrow: l10n.rosaryGateEyebrow,
      title: l10n.rosaryDevotionRosario,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.rosaryGateSubtitle,
            style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 24),

          // Active in-progress session resume card
          if (hasInProgress && activeSequence != null) ...[
            ChapelPanel(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChapelEyebrow(l10n.sanctuaryResumeEyebrow, accent: true),
                  const SizedBox(height: 8),
                  Text(l10n.sanctuaryResumeTitle, style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    session.activeDevotion == DevotionType.rosario
                        ? '${mysteryLabel(l10n, session.activeMysteryType)} · ${l10n.sanctuaryStepProgress(session.currentStepIndex + 1, activeSequence.length)}'
                        : '${devotionLabel(l10n, session.activeDevotion)} · ${l10n.sanctuaryStepProgress(session.currentStepIndex + 1, activeSequence.length)}',
                    style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                  ),
                  const SizedBox(height: 16),
                  ChapelPrimaryButton(
                    label: l10n.mobileResumeButtonLabel(
                      formatResumePosition(l10n, session, activeSequence),
                    ),
                    onPressed: () => _openPrayer(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          if (!rosaryGuideSeen) ...[
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ChapelEyebrow(l10n.rosaryGuidePromptEyebrow, accent: true),
                  const SizedBox(height: 8),
                  Text(l10n.rosaryGuidePromptTitle, style: textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(l10n.rosaryGuidePromptBody, style: textTheme.bodyMedium),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          ref.read(preferencesProvider.notifier).markRosaryGuideSeen();
                          showRosaryGuideSheet(context);
                        },
                        child: Text(l10n.rosaryGuidePromptAccept),
                      ),
                      TextButton(
                        onPressed: () => ref.read(preferencesProvider.notifier).markRosaryGuideSeen(),
                        child: Text(l10n.rosaryGuidePromptDismiss),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Today's highlighted mystery
          ChapelPanel(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChapelEyebrow(l10n.rosaryTodayBadge, accent: true),
                const SizedBox(height: 8),
                Text(mysteryLabel(l10n, todayMystery), style: textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  rosaryMysteries[todayMystery]!.daysPt,
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                if (hasInProgress && activeSequence != null)
                  ChapelSecondaryButton(
                    label: l10n.rosaryPrayTodayAction,
                    onPressed: () => _startSession(
                      context,
                      ref,
                      devotion: DevotionType.rosario,
                      mysteryType: todayMystery,
                    ),
                  )
                else
                  ChapelPrimaryButton(
                    label: l10n.rosaryPrayTodayAction,
                    onPressed: () => _startSession(
                      context,
                      ref,
                      devotion: DevotionType.rosario,
                      mysteryType: todayMystery,
                    ),
                  ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.rule),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final decade in rosaryMysteries[todayMystery]!.decades)
                        Padding(
                          padding: EdgeInsets.only(bottom: decade.decadeNumber < 5 ? 6 : 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${decade.decadeNumber}.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: tokens.seasonAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  decade.namePt,
                                  style: textTheme.bodySmall?.copyWith(color: tokens.ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          ChapelEyebrow(l10n.rosaryGateOtherTitle),
          const SizedBox(height: 12),
          for (final mystery in otherMysteries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ChapelPressable(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                onTap: () => _startSession(
                  context,
                  ref,
                  devotion: DevotionType.rosario,
                  mysteryType: mystery,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mysteryLabel(l10n, mystery), style: textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(rosaryMysteries[mystery]!.daysPt, style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: tokens.mutedInk),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 24),
          ChapelEyebrow(l10n.rosaryChooseDevotion),
          const SizedBox(height: 6),
          Text(
            l10n.rosaryDevotionSubtitle,
            style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 12),
          _DevotionCard(
            title: l10n.rosaryDevotionSaoJose,
            description: l10n.rosaryDevotionSaoJoseDescription,
            actionLabel: l10n.rosaryPrayDevotionAction,
            highlighted: preferredDevotion == DevotionType.saoJose,
            onStart: () => _startSession(context, ref, devotion: DevotionType.saoJose),
          ),
          const SizedBox(height: 12),
          _DevotionCard(
            title: l10n.rosaryDevotionLagrimas,
            description: l10n.rosaryDevotionLagrimasDescription,
            actionLabel: l10n.rosaryPrayDevotionAction,
            highlighted: preferredDevotion == DevotionType.lagrimas,
            onStart: () => _startSession(context, ref, devotion: DevotionType.lagrimas),
          ),

          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => showRosaryGuideSheet(context),
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: Text(l10n.rosaryGuideTrigger),
            ),
          ),
        ],
      ),
    );
  }
}

class _DevotionCard extends StatelessWidget {
  const _DevotionCard({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onStart,
    this.highlighted = false,
  });

  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onStart;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ChapelPanel(
      highlighted: highlighted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(description, style: textTheme.bodySmall),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: ChapelSecondaryButton(
              label: actionLabel,
              onPressed: onStart,
            ),
          ),
        ],
      ),
    );
  }
}
