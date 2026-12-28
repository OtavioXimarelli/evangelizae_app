import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Refined, archetype-aware prayer folio card for the active step of any
/// devotion: Crucifix opening, illuminated Mystery announcement, cadenced
/// vocal prayer (PT / complete Latin / Both), contemplative minimal mode, and
/// closing Medal / Litany presentation.
class PrayerFolioCard extends StatelessWidget {
  const PrayerFolioCard({
    super.key,
    required this.step,
    required this.beadNode,
    required this.devotion,
    required this.mysteryType,
    required this.phaseLabel,
    required this.scale,
    required this.languageMode,
    required this.onLanguageChanged,
    required this.displayMode,
    required this.showTextPeek,
    required this.onToggleTextPeek,
    required this.hailMaryClauseEnabled,
    required this.mysterySilenceCueEnabled,
    required this.transitionDirection,
    required this.reduceMotion,
    required this.onAdvance,
    required this.canGoBack,
    required this.onPrevious,
    this.decadeIntention,
    this.latinContent,
  });

  final RosaryStep step;
  final RosaryBeadNode beadNode;
  final DevotionType devotion;
  final MysteryType mysteryType;
  final String phaseLabel;
  final double scale;
  final PrayerLanguageMode languageMode;
  final ValueChanged<PrayerLanguageMode> onLanguageChanged;
  final PrayerDisplayMode displayMode;
  final bool showTextPeek;
  final VoidCallback onToggleTextPeek;
  final bool hailMaryClauseEnabled;
  final bool mysterySilenceCueEnabled;
  final int transitionDirection;
  final bool reduceMotion;
  final VoidCallback onAdvance;
  final bool canGoBack;
  final VoidCallback onPrevious;
  final String? decadeIntention;
  final StepLatinContent? latinContent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final isMysteryIntro = step.type == PrayerStepType.mysteryIntro;
    final isClosing = step.type == PrayerStepType.salveRegina;
    final isCrucifix = beadNode.shape == RosaryBeadShape.crucifix;
    final isHailMary = step.type == PrayerStepType.decadeHailMary ||
        step.type == PrayerStepType.threeHailMarys;
    final isContemplativeActive =
        displayMode == PrayerDisplayMode.contemplative &&
            isHailMary &&
            !showTextPeek;

    // Resolve enriched mystery metadata when available.
    MysteryEnrichment? mysteryEnrichment;
    if (devotion == DevotionType.rosario && step.decadeNumber != null) {
      final list = mysteryEnrichments[mysteryType];
      final d = step.decadeNumber!;
      if (list != null && d >= 1 && d <= list.length) {
        mysteryEnrichment = list[d - 1];
      }
    }

    // Brief calm luminous border breath whenever the bead settles into a new step.
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('breath-${step.id}'),
      tween: Tween<double>(begin: reduceMotion ? 0.0 : 1.0, end: 0.0),
      duration: chapelMotion(context, 420),
      curve: AppTheme.sacredCurve,
      builder: (context, pulse, child) {
        final borderColor = Color.lerp(
          tokens.rule,
          tokens.seasonAccent.withValues(alpha: 0.78),
          pulse,
        )!;
        return Container(
          decoration: BoxDecoration(
            color: tokens.paperRaised,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isMysteryIntro
                  ? Color.lerp(
                      tokens.seasonAccent.withValues(alpha: 0.45),
                      tokens.seasonAccent,
                      pulse,
                    )!
                  : borderColor,
              width: isMysteryIntro ? 1.25 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.24
                      : 0.06,
                ),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Folio header: phase + rolling bead odometer + compact language switch
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChapelEyebrow(phaseLabel, accent: true),
                    if (beadNode.indexInRun != null &&
                        beadNode.runLength != null)
                      _OdometerBeadCounter(
                        current: beadNode.indexInRun!,
                        total: beadNode.runLength!,
                        direction: transitionDirection,
                        reduceMotion: reduceMotion,
                      ),
                  ],
                ),
                if (latinContent != null)
                  _CompactLanguageSwitch(
                    selected: languageMode,
                    onChanged: onLanguageChanged,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Divider(color: tokens.rule.withValues(alpha: 0.65), height: 1),
            const SizedBox(height: 10),

            // Tappable prayer body with TalkBack custom actions
            Semantics(
              customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                CustomSemanticsAction(
                  label: l10n.mobilePrayerNextBeadAction,
                ): onAdvance,
                if (canGoBack)
                  CustomSemanticsAction(
                    label: l10n.mobilePrayerPreviousBeadAction,
                  ): onPrevious,
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAdvance,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isMysteryIntro && step.mystery != null)
                      _MysteryStageContent(
                        step: step,
                        beadNode: beadNode,
                        enrichment: mysteryEnrichment,
                        scale: scale,
                        languageMode: languageMode,
                        latinContent: latinContent,
                        decadeIntention: decadeIntention,
                        mysterySilenceCueEnabled: mysterySilenceCueEnabled,
                        reduceMotion: reduceMotion,
                      )
                    else if (isContemplativeActive)
                      _ContemplativeHailMaryContent(
                        step: step,
                        enrichment: mysteryEnrichment,
                        scale: scale,
                        languageMode: languageMode,
                        decadeIntention: decadeIntention,
                        onPeekText: onToggleTextPeek,
                      )
                    else ...[
                      // Title (with inline Crucifix / Medal badge when applicable)
                      if (isCrucifix || isClosing)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _OrnamentBadge(
                              icon: isCrucifix
                                  ? Icons.add
                                  : Icons.auto_awesome_outlined,
                              color: isCrucifix
                                  ? tokens.oxblood
                                  : tokens.seasonAccent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _resolveTitle(step, latinContent, languageMode),
                                style: textTheme.headlineMedium?.copyWith(
                                  fontSize: 22 * scale,
                                  height: 1.22,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          _resolveTitle(step, latinContent, languageMode),
                          style: textTheme.headlineMedium?.copyWith(
                            fontSize: 22 * scale,
                            height: 1.22,
                          ),
                        ),
                      if (languageMode == PrayerLanguageMode.both &&
                          latinContent != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          latinContent!.titleLa,
                          style: textTheme.bodySmall?.copyWith(
                            fontFamily: 'Source Serif 4',
                            fontStyle: FontStyle.italic,
                            color: tokens.mutedInk,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      // Prayer body (PT, complete LA, or Both)
                      if (languageMode == PrayerLanguageMode.la &&
                          latinContent != null)
                        _CadencedPrayerText(
                          text: latinContent!.bodyLa,
                          scale: scale,
                          isLatin: true,
                          clauseToHighlight:
                              hailMaryClauseEnabled ? mysteryEnrichment?.clauseLa : null,
                        )
                      else ...[
                        _CadencedPrayerText(
                          text: step.prayerTextPt,
                          scale: scale,
                          isLatin: false,
                          clauseToHighlight:
                              hailMaryClauseEnabled ? mysteryEnrichment?.clausePt : null,
                        ),
                        if (languageMode == PrayerLanguageMode.both &&
                            latinContent != null) ...[
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: tokens.rule.withValues(alpha: 0.7),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'LATIM',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    letterSpacing: 1.8,
                                    color: tokens.seasonAccent,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: tokens.rule.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _CadencedPrayerText(
                            text: latinContent!.bodyLa,
                            scale: scale * 0.92,
                            isLatin: true,
                            clauseToHighlight:
                                hailMaryClauseEnabled ? mysteryEnrichment?.clauseLa : null,
                          ),
                        ],
                      ],
                      if (displayMode == PrayerDisplayMode.contemplative &&
                          isHailMary &&
                          showTextPeek) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: onToggleTextPeek,
                            child: const Text('Voltar ao modo contemplativo'),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _resolveTitle(
    RosaryStep step,
    StepLatinContent? latin,
    PrayerLanguageMode mode,
  ) {
    if (mode == PrayerLanguageMode.la && latin != null) {
      return latin.titleLa;
    }
    return step.titlePt;
  }
}

class _OdometerBeadCounter extends StatelessWidget {
  const _OdometerBeadCounter({
    required this.current,
    required this.total,
    required this.direction,
    required this.reduceMotion,
  });

  final int current;
  final int total;
  final int direction;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final padded = current.toString().padLeft(2, '0');
    final paddedTotal = total.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.paperDeep,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.rule),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRect(
            child: AnimatedSwitcher(
              duration: chapelMotion(context, 220),
              switchInCurve: AppTheme.sacredCurve,
              switchOutCurve: AppTheme.sacredCurve,
              transitionBuilder: (child, animation) {
                if (reduceMotion) return child;
                final tween = Tween<Offset>(
                  begin: Offset(0, 0.55 * direction),
                  end: Offset.zero,
                );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: tween.animate(animation),
                    child: child,
                  ),
                );
              },
              child: Text(
                padded,
                key: ValueKey<int>(current),
                style: TextStyle(
                  fontFamily: 'Source Sans 3',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tokens.oxblood,
                  height: 1.1,
                ),
              ),
            ),
          ),
          Text(
            ' / $paddedTotal',
            style: TextStyle(
              fontFamily: 'Source Sans 3',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: tokens.mutedInk,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactLanguageSwitch extends StatelessWidget {
  const _CompactLanguageSwitch({
    required this.selected,
    required this.onChanged,
  });

  final PrayerLanguageMode selected;
  final ValueChanged<PrayerLanguageMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    const items = <(PrayerLanguageMode, String, String)>[
      (PrayerLanguageMode.pt, 'PT', 'Português'),
      (PrayerLanguageMode.la, 'LA', 'Latim'),
      (PrayerLanguageMode.both, 'PT+LA', 'Português e Latim'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: tokens.paperDeep,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.rule),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (mode, shortLabel, semantic) in items)
            Semantics(
              button: true,
              selected: selected == mode,
              label: semantic,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => onChanged(mode),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: selected == mode
                            ? tokens.oxblood
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        shortLabel,
                        style: TextStyle(
                          fontFamily: 'Source Sans 3',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected == mode
                              ? tokens.onOxblood
                              : tokens.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrnamentBadge extends StatelessWidget {
  const _OrnamentBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

class _MysteryStageContent extends StatelessWidget {
  const _MysteryStageContent({
    required this.step,
    required this.beadNode,
    required this.enrichment,
    required this.scale,
    required this.languageMode,
    required this.latinContent,
    required this.decadeIntention,
    required this.mysterySilenceCueEnabled,
    required this.reduceMotion,
  });

  final RosaryStep step;
  final RosaryBeadNode beadNode;
  final MysteryEnrichment? enrichment;
  final double scale;
  final PrayerLanguageMode languageMode;
  final StepLatinContent? latinContent;
  final String? decadeIntention;
  final bool mysterySilenceCueEnabled;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mystery = step.mystery!;

    final title = (languageMode == PrayerLanguageMode.la && latinContent != null)
        ? latinContent!.titleLa
        : step.titlePt;
    final fruit = (languageMode == PrayerLanguageMode.la && enrichment != null)
        ? enrichment!.fruitLa
        : mystery.fruitPt;
    final scripture =
        (languageMode == PrayerLanguageMode.la && enrichment != null)
            ? enrichment!.scriptureLa
            : mystery.scripturePt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.seasonAccent.withValues(alpha: 0.16),
                border: Border.all(color: tokens.seasonAccent, width: 1.4),
              ),
              child: Text(
                beadNode.emblemText ?? '${mystery.decadeNumber}',
                style: TextStyle(
                  fontFamily: 'Source Serif 4',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: tokens.seasonAccent,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 22 * scale,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
        if (mystery.fruitPt.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.paperDeep,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.rule),
                ),
                child: Text(
                  '${l10n.rosaryFruit}: $fruit',
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.seasonAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (decadeIntention != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: tokens.oxblood.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: tokens.oxblood.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Intenção: $decadeIntention',
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: tokens.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(color: tokens.seasonAccent, width: 3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                scripture,
                style: textTheme.bodyLarge?.copyWith(
                  fontFamily: 'Source Serif 4',
                  fontStyle: FontStyle.italic,
                  fontSize: 18 * scale,
                  height: 1.65,
                  color: tokens.ink,
                ),
              ),
              if (languageMode == PrayerLanguageMode.both &&
                  enrichment != null) ...[
                const SizedBox(height: 12),
                Divider(color: tokens.rule.withValues(alpha: 0.7), height: 1),
                const SizedBox(height: 10),
                Text(
                  enrichment!.scriptureLa,
                  style: textTheme.bodyMedium?.copyWith(
                    fontFamily: 'Source Serif 4',
                    fontStyle: FontStyle.italic,
                    fontSize: 15.5 * scale,
                    height: 1.6,
                    color: tokens.mutedInk,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (mystery.meditationPt != null &&
            mystery.meditationPt!.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            mystery.meditationPt!,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15.5 * scale,
              height: 1.6,
              color: tokens.mutedInk,
            ),
          ),
        ],
        if (mysterySilenceCueEnabled && !reduceMotion) ...[
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            key: ValueKey<String>('silence-${step.id}'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(seconds: 5),
            curve: Curves.easeInOut,
            builder: (context, value, _) {
              final remaining = ((1.0 - value) * 5).ceil();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Momento de silêncio',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.mutedInk,
                        ),
                      ),
                      Text(
                        remaining > 0 ? '${remaining}s' : 'Amém',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.seasonAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      height: 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: tokens.paperDeep),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: value,
                            child: ColoredBox(color: tokens.seasonAccent),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ContemplativeHailMaryContent extends StatelessWidget {
  const _ContemplativeHailMaryContent({
    required this.step,
    required this.enrichment,
    required this.scale,
    required this.languageMode,
    required this.decadeIntention,
    required this.onPeekText,
  });

  final RosaryStep step;
  final MysteryEnrichment? enrichment;
  final double scale;
  final PrayerLanguageMode languageMode;
  final String? decadeIntention;
  final VoidCallback onPeekText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mystery = step.mystery;

    final heading = mystery != null
        ? (languageMode == PrayerLanguageMode.la && enrichment != null
            ? enrichment!.titleLa
            : mystery.namePt)
        : step.titlePt;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            heading,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: 23 * scale,
              height: 1.24,
            ),
          ),
          if (mystery != null && mystery.fruitPt.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '${l10n.rosaryFruit}: ${languageMode == PrayerLanguageMode.la && enrichment != null ? enrichment!.fruitLa : mystery.fruitPt}',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.seasonAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (mystery != null) ...[
            const SizedBox(height: 18),
            Text(
              languageMode == PrayerLanguageMode.la && enrichment != null
                  ? enrichment!.scriptureLa
                  : mystery.scripturePt,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                fontFamily: 'Source Serif 4',
                fontStyle: FontStyle.italic,
                fontSize: 18 * scale,
                height: 1.65,
                color: tokens.ink,
              ),
            ),
          ],
          if (decadeIntention != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.paperDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.rule),
              ),
              child: Text(
                'Oferecida por: $decadeIntention',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: tokens.ink),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onPeekText,
            child: const Text('Ver texto da oração'),
          ),
        ],
      ),
    );
  }
}

/// Renders vocal prayers with gentle stanza rhythm (Hail Mary split into
/// invocation/petition, highlighted contemplative clause, and styled V./R.
/// responses).
class _CadencedPrayerText extends StatelessWidget {
  const _CadencedPrayerText({
    required this.text,
    required this.scale,
    required this.isLatin,
    this.clauseToHighlight,
  });

  final String text;
  final double scale;
  final bool isLatin;
  final String? clauseToHighlight;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final baseStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontFamily: 'Source Serif 4',
          fontStyle: isLatin ? FontStyle.italic : FontStyle.normal,
          fontSize: 19 * scale,
          height: 1.72,
          color: isLatin ? tokens.ink.withValues(alpha: 0.90) : tokens.ink,
        );

    // Split standard Hail Mary into its two natural prayer stanzas.
    var formatted = text;
    if (formatted.contains('Santa Maria, Mãe de Deus') &&
        !formatted.contains('\n\nSanta Maria')) {
      formatted = formatted.replaceFirst(
        ' Santa Maria, Mãe de Deus',
        '\n\nSanta Maria, Mãe de Deus',
      );
    } else if (formatted.contains('Sancta Maria, Mater Dei') &&
        !formatted.contains('\n\nSancta Maria')) {
      formatted = formatted.replaceFirst(
        ' Sancta Maria, Mater Dei',
        '\n\nSancta Maria, Mater Dei',
      );
    }

    final paragraphs = formatted.split('\n\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          _buildParagraph(paragraphs[i], baseStyle, tokens),
        ],
      ],
    );
  }

  Widget _buildParagraph(
    String paragraph,
    TextStyle? baseStyle,
    ChapelTokens tokens,
  ) {
    final clause = clauseToHighlight;
    if (clause != null && paragraph.contains(clause)) {
      final idx = paragraph.indexOf(clause);
      final before = paragraph.substring(0, idx);
      final after = paragraph.substring(idx + clause.length);
      return Text.rich(
        TextSpan(
          style: baseStyle,
          children: [
            TextSpan(text: before),
            TextSpan(
              text: clause,
              style: baseStyle?.copyWith(
                color: tokens.seasonAccent,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(text: after),
          ],
        ),
      );
    }

    if (paragraph.startsWith('V. ') || paragraph.startsWith('R. ')) {
      final lines = paragraph.split('\n');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                style: baseStyle?.copyWith(fontSize: 17 * scale, height: 1.55),
                children: lines[i].startsWith('V. ') || lines[i].startsWith('R. ')
                    ? [
                        TextSpan(
                          text: lines[i].substring(0, 3),
                          style: baseStyle?.copyWith(
                            fontSize: 17 * scale,
                            fontWeight: FontWeight.w700,
                            color: tokens.seasonAccent,
                          ),
                        ),
                        TextSpan(text: lines[i].substring(3)),
                      ]
                    : [TextSpan(text: lines[i])],
              ),
            ),
          ],
        ],
      );
    }

    return Text(paragraph, style: baseStyle);
  }
}
