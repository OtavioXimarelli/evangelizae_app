import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';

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

/// Raised paper surface with hairline rule — the quiet card primitive (§6.3).
class ChapelPanel extends StatelessWidget {
  const ChapelPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return Material(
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
  }
}

/// Shared quiet scaffold for top-level tab pages: eyebrow with its short
/// rule, serif title, generous space, single-column measure (max 800px).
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
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 96),
            children: [
              ChapelEyebrow(eyebrow),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.displayMedium),
              const SizedBox(height: 24),
              body,
              if (footer != null) ...[const SizedBox(height: 32), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
