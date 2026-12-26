import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../sanctuary/prayer_history_sheet.dart';
import '../shared/chapel_page_scaffold.dart';
import 'rosary_prayer_screen.dart';
import 'widgets/devotions_carousel.dart';
import 'widgets/mystery_explorer_card.dart';
import 'widgets/rosary_how_to_pray.dart';
import 'widgets/rosary_intentions_card.dart';
import 'widgets/rosary_stats_strip.dart';

enum _RosaryTab { pray, howTo }

/// Rosary & devotions tab with two sections: "Rezar" (resume, mysteries,
/// journey, devotions) and "Como rezar" (guide, structure and the prayers).
/// All three devotions use the canonical pure-Dart engine.
class RosaryPage extends ConsumerStatefulWidget {
  const RosaryPage({super.key, this.onReturnToSanctuary, this.scrollController});

  final VoidCallback? onReturnToSanctuary;
  final ScrollController? scrollController;

  @override
  ConsumerState<RosaryPage> createState() => _RosaryPageState();
}

class _RosaryPageState extends ConsumerState<RosaryPage> {
  _RosaryTab _tab = _RosaryTab.pray;

  Future<void> _openPrayer(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            RosaryPrayerScreen(onReturnToSanctuary: widget.onReturnToSanctuary),
      ),
    );
  }

  Future<void> _startSession(
    BuildContext context, {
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

  Widget _prayTab(BuildContext context) {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                        setState(() => _tab = _RosaryTab.howTo);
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

        MysteryExplorerCard(
          todayMystery: todayMystery,
          hasInProgress: hasInProgress && activeSequence != null,
          onPray: (mystery) => _startSession(
            context,
            devotion: DevotionType.rosario,
            mysteryType: mystery,
          ),
        ),

        const SizedBox(height: 16),
        RosaryStatsStrip(
          completions: session.completions,
          now: now,
          onOpenHistory: () => showPrayerHistorySheet(
            context: context,
            completions: session.completions,
          ),
        ),
        const SizedBox(height: 16),
        const RosaryIntentionsCard(),

        const SizedBox(height: 24),
        ChapelEyebrow(l10n.rosaryChooseDevotion),
        const SizedBox(height: 6),
        Text(
          l10n.rosaryDevotionSubtitle,
          style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
        ),
        const SizedBox(height: 12),
        DevotionsCarousel(
          devotions: [
            DevotionCardData(
              title: l10n.rosaryDevotionSaoJose,
              description: l10n.rosaryDevotionSaoJoseDescription,
              actionLabel: l10n.rosaryPrayDevotionAction,
              highlighted: preferredDevotion == DevotionType.saoJose,
              onStart: () => _startSession(context, devotion: DevotionType.saoJose),
            ),
            DevotionCardData(
              title: l10n.rosaryDevotionLagrimas,
              description: l10n.rosaryDevotionLagrimasDescription,
              actionLabel: l10n.rosaryPrayDevotionAction,
              highlighted: preferredDevotion == DevotionType.lagrimas,
              onStart: () => _startSession(context, devotion: DevotionType.lagrimas),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ChapelPageScaffold(
      scrollController: widget.scrollController,
      eyebrow: l10n.rosaryGateEyebrow,
      title: l10n.rosaryDevotionRosario,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_RosaryTab>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _RosaryTab.pray, label: Text('Rezar')),
              ButtonSegment(value: _RosaryTab.howTo, label: Text('Como rezar')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
          const SizedBox(height: 20),
          if (_tab == _RosaryTab.pray) _prayTab(context) else const RosaryHowToPray(),
        ],
      ),
    );
  }
}
