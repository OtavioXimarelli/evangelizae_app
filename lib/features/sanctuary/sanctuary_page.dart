import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// The personal daily sanctuary — home for the prepared user. Greeting by
/// time of day, the day's mystery, and the invitation to pray. Real domain
/// data via [getDayContext]; the history strip, resume card, and liturgy
/// panel arrive with the sanctuary build (Phase 3).
class SanctuaryPage extends StatelessWidget {
  const SanctuaryPage({super.key, required this.onBeginRosary});

  final VoidCallback onBeginRosary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final context7 = getDayContext(DateTime.now());

    final greeting = switch (context7.daypart) {
      Daypart.dawn => l10n.dayContextGreetingsDawn,
      Daypart.morning => l10n.dayContextGreetingsMorning,
      Daypart.afternoon => l10n.dayContextGreetingsAfternoon,
      Daypart.night => l10n.dayContextGreetingsNight,
    };
    final season = switch (context7.season) {
      LiturgicalSeason.advent => l10n.dayContextSeasonsAdvent,
      LiturgicalSeason.christmas => l10n.dayContextSeasonsChristmas,
      LiturgicalSeason.lent => l10n.dayContextSeasonsLent,
      LiturgicalSeason.easter => l10n.dayContextSeasonsEaster,
      LiturgicalSeason.ordinary => l10n.dayContextSeasonsOrdinary,
    };
    final mysteryName = switch (context7.mystery) {
      MysteryType.gozosos => l10n.rosaryJoyful,
      MysteryType.luminosos => l10n.rosaryLuminous,
      MysteryType.dolorosos => l10n.rosarySorrowful,
      MysteryType.gloriosos => l10n.rosaryGlorious,
    };

    return ChapelPageScaffold(
      eyebrow: l10n.sanctuaryEyebrow,
      title: '$greeting.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$season · ${l10n.dayContextMysteryOfTheDay}: $mysteryName',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 40),
          Row(
            children: [
              Container(width: 20, height: 1, color: tokens.seasonAccent.withValues(alpha: 0.62)),
              const SizedBox(width: 8),
              Text(l10n.sanctuaryBeginEyebrow, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.sanctuaryBeginTitle(mysteryName),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(l10n.sanctuarySubtitle, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 32),
          // One-handed reach: the primary action sits in the bottom third
          // of the viewport (§7.1) via the outer ListView padding math.
          FilledButton(
            onPressed: onBeginRosary,
            child: Text(l10n.sanctuaryBeginAction),
          ),
        ],
      ),
    );
  }
}
