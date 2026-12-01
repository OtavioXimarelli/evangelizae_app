import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Phase-0 Rosary tab: honest scaffold showing today's mysteries and the
/// supported devotions. The complete guided 73-step screen — session
/// persistence, resume, completion illumination — is the next build step
/// and lands behind this tab.
class RosaryPage extends StatelessWidget {
  const RosaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);

    return ChapelPageScaffold(
      eyebrow: l10n.rosaryDevotionSubtitle,
      title: l10n.rosaryDevotionRosario,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.sanctuaryOfferTodayMystery,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 24),
          _DevotionRow(label: l10n.rosaryDevotionRosario, enabled: true),
          _DevotionRow(label: l10n.rosaryDevotionSaoJose, enabled: false),
          _DevotionRow(label: l10n.rosaryDevotionLagrimas, enabled: false),
        ],
      ),
    );
  }
}

class _DevotionRow extends StatelessWidget {
  const _DevotionRow({required this.label, required this.enabled});

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: tokens.paperRaised,
          borderRadius: BorderRadius.circular(21.6),
          border: Border.all(color: tokens.rule),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: enabled ? tokens.ink : tokens.mutedInk,
                    ),
              ),
            ),
            if (!enabled)
              Text(
                l10n.rosaryComingSoon,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tokens.seasonAccent),
              ),
          ],
        ),
      ),
    );
  }
}
