import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 5 — Prayer window cards, custom reminder time picker, and honest
/// zero-guilt reminder preview.
class DailyRhythmStep extends ConsumerWidget {
  const DailyRhythmStep({
    super.key,
    required this.onSelectWindow,
    required this.onPickReminderTime,
    required this.onToggleOsReminder,
  });

  final ValueChanged<PrayerWindow> onSelectWindow;
  final ValueChanged<String> onPickReminderTime;
  final void Function(bool enabled, String reminderTime) onToggleOsReminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final mobileUx = ref.watch(mobileUxProvider);
    final notifier = ref.read(preferencesProvider.notifier);

    final anyReminderEnabled = preferences.reminderEnabled || mobileUx.osReminderEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.onboardingWindowLabel, style: textTheme.titleMedium),
              const SizedBox(height: 12),
              ChapelOptionGroup<PrayerWindow>(
                options: [
                  ChapelOption(
                    value: PrayerWindow.morning,
                    label: l10n.onboardingMorning,
                    subtitle: l10n.mobileOnboardingMorningSubtitle,
                  ),
                  ChapelOption(
                    value: PrayerWindow.afternoon,
                    label: l10n.onboardingAfternoon,
                    subtitle: l10n.mobileOnboardingAfternoonSubtitle,
                  ),
                  ChapelOption(
                    value: PrayerWindow.evening,
                    label: l10n.onboardingEvening,
                    subtitle: l10n.mobileOnboardingEveningSubtitle,
                  ),
                ],
                selected: preferences.prayerWindow,
                onSelected: onSelectWindow,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: ChapelRuleOrnament(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.onboardingReminderEnabled, style: textTheme.titleMedium),
                subtitle: Text(l10n.onboardingTimeHint, style: textTheme.bodySmall),
                value: preferences.reminderEnabled,
                onChanged: notifier.setReminderEnabled,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.mobileOsReminderEnabled, style: textTheme.titleMedium),
                subtitle: Text(l10n.mobileOsReminderHint, style: textTheme.bodySmall),
                value: mobileUx.osReminderEnabled,
                onChanged: (value) => onToggleOsReminder(value, preferences.reminderTime),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(l10n.onboardingTimeLabel, style: textTheme.bodyMedium),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(88, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: () => onPickReminderTime(preferences.reminderTime),
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(preferences.reminderTime),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Live Honest Reminder Preview
        ChapelPanel(
          highlighted: anyReminderEnabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChapelEyebrow(
                '${l10n.mobileOnboardingReminderPreviewLabel} · ${preferences.reminderTime}',
                accent: anyReminderEnabled,
              ),
              const SizedBox(height: 10),
              Text(l10n.sanctuaryReminderTitle, style: textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l10n.sanctuaryReminderBody,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
