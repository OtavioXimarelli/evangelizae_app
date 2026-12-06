import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 1 — Live Sanctuary greeting preview + optional name + familiarity path.
class WelcomeIdentityStep extends ConsumerWidget {
  const WelcomeIdentityStep({
    super.key,
    required this.nameController,
    required this.onNameChanged,
  });

  final TextEditingController nameController;
  final ValueChanged<String> onNameChanged;

  void _selectFamiliarity(WidgetRef ref, PrayerFamiliarity familiarity) {
    ref.read(mobileUxProvider.notifier).setFamiliarity(familiarity);
    // Experienced pray-ers skip the introductory "Primeira vez rezando o Rosário?"
    // prompt on the Rosary tab; beginners and returning users keep it available.
    ref
        .read(preferencesProvider.notifier)
        .setRosaryGuideSeen(familiarity == PrayerFamiliarity.regular);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final familiarity = ref.watch(mobileUxProvider.select((ux) => ux.familiarity));

    final greeting = switch (dayContext.daypart) {
      Daypart.dawn => l10n.dayContextGreetingsDawn,
      Daypart.morning => l10n.dayContextGreetingsMorning,
      Daypart.afternoon => l10n.dayContextGreetingsAfternoon,
      Daypart.night => l10n.dayContextGreetingsNight,
    };
    final seasonName = seasonLabel(l10n, dayContext.season);
    final mysteryName = mysteryLabel(l10n, dayContext.mystery);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: nameController,
      builder: (context, value, _) {
        final trimmed = value.text.trim();
        final liveGreeting = trimmed.isNotEmpty ? '$greeting, $trimmed.' : '$greeting.';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live Sanctuary Greeting Preview
            ChapelPanel(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ChapelEyebrow(l10n.mobileOnboardingGreetingPreviewLabel, accent: true),
                  const SizedBox(height: 10),
                  Text(liveGreeting, style: textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    '$seasonName · ${l10n.dayContextMysteryOfTheDay}: $mysteryName',
                    style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline, size: 15, color: tokens.seasonAccent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.mobileOnboardingLocalBadge,
                          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Optional First Name Input
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.onboardingNameLabel, style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onChanged: onNameChanged,
                    decoration: InputDecoration(
                      hintText: l10n.onboardingNamePlaceholder,
                      filled: true,
                      fillColor: tokens.paper,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: tokens.rule),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: tokens.rule),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Familiarity Path Selector
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.mobileOnboardingFamiliarityLabel, style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    l10n.mobileOnboardingFamiliarityHint,
                    style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                  const SizedBox(height: 14),
                  _FamiliarityCard(
                    title: l10n.mobileOnboardingFamiliarityBeginnerTitle,
                    body: l10n.mobileOnboardingFamiliarityBeginnerBody,
                    selected: familiarity == PrayerFamiliarity.beginner,
                    onTap: () => _selectFamiliarity(ref, PrayerFamiliarity.beginner),
                  ),
                  const SizedBox(height: 10),
                  _FamiliarityCard(
                    title: l10n.mobileOnboardingFamiliarityReturningTitle,
                    body: l10n.mobileOnboardingFamiliarityReturningBody,
                    selected: familiarity == PrayerFamiliarity.returning,
                    onTap: () => _selectFamiliarity(ref, PrayerFamiliarity.returning),
                  ),
                  const SizedBox(height: 10),
                  _FamiliarityCard(
                    title: l10n.mobileOnboardingFamiliarityRegularTitle,
                    body: l10n.mobileOnboardingFamiliarityRegularBody,
                    selected: familiarity == PrayerFamiliarity.regular,
                    onTap: () => _selectFamiliarity(ref, PrayerFamiliarity.regular),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FamiliarityCard extends StatelessWidget {
  const _FamiliarityCard({
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? tokens.paperDeep : tokens.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? tokens.oxblood : tokens.rule,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? tokens.oxblood : tokens.mutedInk,
                          width: selected ? 5 : 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          body,
                          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
