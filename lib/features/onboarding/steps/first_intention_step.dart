import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 6 — Personal intention offering (up to 5 local-only intentions with
/// ecclesial inspiration chips) + prepared Sanctuary summary card.
class FirstIntentionStep extends ConsumerStatefulWidget {
  const FirstIntentionStep({
    super.key,
    required this.currentName,
    required this.onPrayNow,
  });

  final String currentName;
  final VoidCallback onPrayNow;

  @override
  ConsumerState<FirstIntentionStep> createState() => _FirstIntentionStepState();
}

class _FirstIntentionStepState extends ConsumerState<FirstIntentionStep> {
  final _intentionController = TextEditingController();

  @override
  void dispose() {
    _intentionController.dispose();
    super.dispose();
  }

  void _addCustomIntention() {
    final text = _intentionController.text.trim();
    if (text.isEmpty) return;
    ref.read(prayerSessionProvider.notifier).addIntentionText(text);
    _intentionController.clear();
  }

  void _togglePresetIntention(String preset, List<String> currentIntentions) {
    final notifier = ref.read(prayerSessionProvider.notifier);
    final existingIndex = currentIntentions.indexOf(preset);
    if (existingIndex >= 0) {
      notifier.removeIntentionAt(existingIndex);
      return;
    }
    if (currentIntentions.length < 5) {
      notifier.addIntentionText(preset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final mobileUx = ref.watch(mobileUxProvider);
    final intentions = ref.watch(prayerSessionProvider.select((s) => s.intentions));
    final canAddMore = intentions.length < 5;

    final presets = [
      l10n.mobileOnboardingIntentionChipFamily,
      l10n.mobileOnboardingIntentionChipChurch,
      l10n.mobileOnboardingIntentionChipSick,
      l10n.mobileOnboardingIntentionChipPeace,
      l10n.mobileOnboardingIntentionChipThanks,
    ];

    final windowLabel = switch (preferences.prayerWindow) {
      PrayerWindow.morning => l10n.onboardingMorning,
      PrayerWindow.afternoon => l10n.onboardingAfternoon,
      PrayerWindow.evening => l10n.onboardingEvening,
    };
    final themeLabel = switch (preferences.theme) {
      ThemePreference.system => l10n.onboardingThemeSystem,
      ThemePreference.light => l10n.onboardingThemeLight,
      ThemePreference.dark => l10n.onboardingThemeDark,
    };
    final trimmedName = widget.currentName.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Intention Offering Card
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.rosaryIntentionsTitle, style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                l10n.rosaryIntentionsHint,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 14),

              // Ecclesial Inspiration Chips (48dp height tap targets)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in presets)
                    _InspirationIntentionChip(
                      label: preset,
                      selected: intentions.contains(preset),
                      enabled: intentions.contains(preset) || canAddMore,
                      onTap: () => _togglePresetIntention(preset, intentions),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              if (intentions.isNotEmpty) ...[
                for (var i = 0; i < intentions.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: tokens.paper,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.rule),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(intentions[i], style: textTheme.bodyMedium),
                          ),
                          IconButton(
                            tooltip: l10n.rosaryRemoveIntention(i + 1),
                            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            onPressed: () =>
                                ref.read(prayerSessionProvider.notifier).removeIntentionAt(i),
                            icon: Icon(Icons.close, size: 18, color: tokens.mutedInk),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],

              if (canAddMore) ...[
                TextField(
                  controller: _intentionController,
                  maxLength: 140,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addCustomIntention(),
                  decoration: InputDecoration(
                    hintText: l10n.rosaryIntentionPlaceholder,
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
                const SizedBox(height: 8),
                ChapelSecondaryButton(
                  label: l10n.rosaryAddIntention,
                  icon: Icons.add,
                  onPressed: _addCustomIntention,
                ),
              ] else
                Text(
                  l10n.rosaryIntentionLimit,
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Prepared Sanctuary Summary Panel + Direct Prayer Option
        ChapelPanel(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChapelEyebrow(l10n.mobileOnboardingSummaryEyebrow, accent: true),
              const SizedBox(height: 8),
              Text(
                trimmedName.isNotEmpty
                    ? '$trimmedName · ${l10n.mobileOnboardingSummaryReady}'
                    : l10n.mobileOnboardingSummaryReady,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Text(
                '$windowLabel (${preferences.reminderTime}) · ${l10n.onboardingThemeLabel}: $themeLabel · ${devotionLabel(l10n, mobileUx.preferredDevotion)}',
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.mobileOnboardingSummaryIntentionsCount(intentions.length),
                style: textTheme.bodySmall?.copyWith(
                  color: intentions.isNotEmpty ? tokens.seasonAccent : tokens.mutedInk,
                  fontWeight: intentions.isNotEmpty ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 16),
              ChapelSecondaryButton(
                label: l10n.mobileOnboardingPrayNowWithIntentions,
                onPressed: widget.onPrayNow,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.privacyIntro, style: textTheme.bodySmall),
      ],
    );
  }
}

class _InspirationIntentionChip extends StatelessWidget {
  const _InspirationIntentionChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: selected ? tokens.paperDeep : tokens.paper,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? tokens.oxblood : tokens.rule,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? Icons.check : Icons.add,
                    size: 16,
                    color: selected ? tokens.oxblood : tokens.mutedInk,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected ? tokens.ink : tokens.mutedInk,
                      ),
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
