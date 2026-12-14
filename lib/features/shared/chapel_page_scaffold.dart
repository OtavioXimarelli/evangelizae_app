import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';

export 'chapel_button.dart';
export 'chapel_option_group.dart';
export 'paper_grain.dart';
export 'sacred_ornament.dart';

/// Reading scale multiplier for prayer and liturgy prose (§6.2 / §8).
double readerScaleFactor(ReaderScale scale) => switch (scale) {
      ReaderScale.normal => 1.0,
      ReaderScale.large => 1.15,
      ReaderScale.xl => 1.32,
    };

/// Localized display name for a [MysteryType].
String mysteryLabel(AppLocalizations l10n, MysteryType type) => switch (type) {
      MysteryType.gozosos => l10n.rosaryJoyful,
      MysteryType.luminosos => l10n.rosaryLuminous,
      MysteryType.dolorosos => l10n.rosarySorrowful,
      MysteryType.gloriosos => l10n.rosaryGlorious,
    };

/// Localized display name for a [DevotionType].
String devotionLabel(AppLocalizations l10n, DevotionType devotion) => switch (devotion) {
      DevotionType.rosario => l10n.rosaryDevotionRosario,
      DevotionType.saoJose => l10n.rosaryDevotionSaoJose,
      DevotionType.lagrimas => l10n.rosaryDevotionLagrimas,
    };

/// Localized display name for a [LiturgicalSeason].
String seasonLabel(AppLocalizations l10n, LiturgicalSeason season) => switch (season) {
      LiturgicalSeason.advent => l10n.dayContextSeasonsAdvent,
      LiturgicalSeason.christmas => l10n.dayContextSeasonsChristmas,
      LiturgicalSeason.lent => l10n.dayContextSeasonsLent,
      LiturgicalSeason.easter => l10n.dayContextSeasonsEaster,
      LiturgicalSeason.ordinary => l10n.dayContextSeasonsOrdinary,
    };

/// Eyebrow label with its short horizontal rule (§6.2).
class ChapelEyebrow extends StatelessWidget {
  const ChapelEyebrow(this.text, {super.key, this.accent = false});

  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final ruleColor = (accent ? tokens.seasonAccent : tokens.mutedInk).withValues(alpha: 0.62);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 20, height: 1, color: ruleColor),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accent ? tokens.seasonAccent : tokens.mutedInk,
                ),
          ),
        ),
      ],
    );
  }
}

/// Raised paper surface with hairline rule and optional soft ambient shadow
/// (`0 12px 32px`, `MOBILE_PORT_GUIDE.md` §6.3).
class ChapelPanel extends StatelessWidget {
  const ChapelPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.highlighted = false,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlighted;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showAmbientShadow = elevated || highlighted;

    final surface = Material(
      color: tokens.paperRaised,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(21.6),
        side: BorderSide(
          color: highlighted ? tokens.seasonAccent : tokens.rule,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (!showAmbientShadow) return surface;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.075),
            offset: const Offset(0, 12),
            blurRadius: 32,
          ),
        ],
      ),
      child: surface,
    );
  }
}

/// Shared quiet scaffold for top-level tab pages: eyebrow with its short
/// rule, mobile-proportioned serif title, generous space, adaptive phone/tablet
/// single-column measure.
class ChapelPageScaffold extends StatelessWidget {
  const ChapelPageScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final maxMeasure = MediaQuery.sizeOf(context).width < 700 ? 540.0 : 720.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxMeasure),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 92),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(alignment: Alignment.centerLeft, child: ChapelEyebrow(eyebrow)),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Source Serif 4',
                    fontSize: 30,
                    fontWeight: const FontWeight(600),
                    letterSpacing: -0.5,
                    height: 1.1,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: 20),
                body,
                if (footer != null) ...[const SizedBox(height: 28), footer!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
