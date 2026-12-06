import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 2 — Interactive Liturgical Season, 5-Mystery Medallion Explorer, and
/// starting Devotion choice.
class LiturgicalTodayStep extends ConsumerStatefulWidget {
  const LiturgicalTodayStep({super.key});

  @override
  ConsumerState<LiturgicalTodayStep> createState() => _LiturgicalTodayStepState();
}

class _LiturgicalTodayStepState extends ConsumerState<LiturgicalTodayStep> {
  int _selectedDecadeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final preferredDevotion = ref.watch(
      mobileUxProvider.select((ux) => ux.preferredDevotion),
    );

    final seasonName = seasonLabel(l10n, dayContext.season);
    final mysteryGroup = rosaryMysteries[dayContext.mystery]!;
    final activeDecade = mysteryGroup.decades[_selectedDecadeIndex.clamp(0, 4)];

    final devotionDescription = switch (preferredDevotion) {
      DevotionType.rosario => l10n.sanctuaryRosaryDescription,
      DevotionType.saoJose => l10n.rosaryDevotionSaoJoseDescription,
      DevotionType.lagrimas => l10n.rosaryDevotionLagrimasDescription,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Today's Liturgical Context & Interactive 5-Decade Explorer
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: tokens.seasonAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.seasonAccent.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '${l10n.homeTodaySeasonLabel}: $seasonName',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.seasonAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    mysteryGroup.daysPt,
                    style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                mysteryLabel(l10n, dayContext.mystery),
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.mobileOnboardingDecadeTapHint,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 14),

              // 5 Interactive Decade Medallions (48x48dp semantic buttons)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < mysteryGroup.decades.length; i++)
                    _DecadeMedallionButton(
                      number: mysteryGroup.decades[i].decadeNumber,
                      semanticLabel: l10n.rosaryRingDecadeLabel(
                        mysteryGroup.decades[i].decadeNumber,
                        mysteryGroup.decades[i].namePt,
                      ),
                      selected: _selectedDecadeIndex == i,
                      onTap: () => setState(() => _selectedDecadeIndex = i),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Selected Decade Contemplation Card
              AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                switchInCurve: AppTheme.sacredCurve,
                switchOutCurve: AppTheme.sacredCurve,
                child: Container(
                  key: ValueKey<int>(activeDecade.decadeNumber),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.rule),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChapelEyebrow(
                        l10n.rosaryDecadeLabel(activeDecade.decadeNumber),
                        accent: true,
                      ),
                      const SizedBox(height: 8),
                      Text(activeDecade.namePt, style: textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.rosaryFruit}: ${activeDecade.fruitPt}',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.seasonAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        activeDecade.scripturePt,
                        style: textTheme.bodyMedium?.copyWith(
                          fontFamily: 'Source Serif 4',
                          fontStyle: FontStyle.italic,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Preferred Starting Devotion Explorer
        ChapelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.mobileOnboardingDevotionLabel, style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                l10n.mobileOnboardingDevotionHint,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 14),
              ChapelOptionGroup<DevotionType>(
                options: [
                  ChapelOption(
                    value: DevotionType.rosario,
                    label: l10n.rosaryDevotionRosario,
                  ),
                  ChapelOption(
                    value: DevotionType.saoJose,
                    label: l10n.rosaryDevotionSaoJose,
                  ),
                  ChapelOption(
                    value: DevotionType.lagrimas,
                    label: l10n.rosaryDevotionLagrimas,
                  ),
                ],
                selected: preferredDevotion,
                onSelected: (devotion) =>
                    ref.read(mobileUxProvider.notifier).setPreferredDevotion(devotion),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.rule),
                ),
                child: Text(
                  devotionDescription,
                  style: textTheme.bodySmall?.copyWith(color: tokens.ink, height: 1.55),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DecadeMedallionButton extends StatelessWidget {
  const _DecadeMedallionButton({
    required this.number,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final fill = selected ? tokens.oxblood : tokens.paper;
    final fg = selected ? const Color(0xFFFFFAF0) : tokens.ink;
    final border = selected ? tokens.oxblood : tokens.rule;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: fill,
        shape: CircleBorder(
          side: BorderSide(color: border, width: selected ? 1.8 : 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: ExcludeSemantics(
                child: Text(
                  '$number',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
