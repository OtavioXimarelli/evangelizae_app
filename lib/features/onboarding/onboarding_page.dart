import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Optional 3-step local onboarding (name, prayer window, reading/theme).
/// No account, no network calls; prepared users skip directly to Sanctuary.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key, this.onFinished});

  /// Optional callback when opened as a pushed route (e.g. from Settings).
  final VoidCallback? onFinished;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: ref.read(preferencesProvider).firstName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _complete() {
    final notifier = ref.read(preferencesProvider.notifier);
    notifier.setFirstName(_nameController.text);
    notifier.finishOnboarding();
    widget.onFinished?.call();
  }

  void _skip() {
    ref.read(preferencesProvider.notifier).finishOnboarding();
    widget.onFinished?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);

    final stepTitle = switch (_step) {
      0 => l10n.onboardingStep1Title,
      1 => l10n.onboardingStep2Title,
      _ => l10n.onboardingStep3Title,
    };

    return Scaffold(
      backgroundColor: tokens.paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ChapelEyebrow(l10n.onboardingStepOf(_step + 1, 3), accent: true),
                      ),
                      TextButton(
                        onPressed: _skip,
                        child: Text(l10n.onboardingSkip),
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(value: (_step + 1) / 3, minHeight: 2),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    children: [
                      Text(stepTitle, style: textTheme.displayMedium),
                      const SizedBox(height: 10),
                      Text(
                        l10n.onboardingSubtitle,
                        style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
                      ),
                      const SizedBox(height: 28),
                      if (_step == 0) ...[
                        Text(l10n.onboardingNameLabel, style: textTheme.titleMedium),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            hintText: l10n.onboardingNamePlaceholder,
                            filled: true,
                            fillColor: tokens.paperRaised,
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
                      ] else if (_step == 1) ...[
                        Text(l10n.onboardingWindowLabel, style: textTheme.titleMedium),
                        const SizedBox(height: 12),
                        SegmentedButton<PrayerWindow>(
                          segments: [
                            ButtonSegment(value: PrayerWindow.morning, label: Text(l10n.onboardingMorning)),
                            ButtonSegment(value: PrayerWindow.afternoon, label: Text(l10n.onboardingAfternoon)),
                            ButtonSegment(value: PrayerWindow.evening, label: Text(l10n.onboardingEvening)),
                          ],
                          selected: {preferences.prayerWindow},
                          onSelectionChanged: (selection) => notifier.setPrayerWindow(selection.first),
                        ),
                        const SizedBox(height: 24),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.onboardingReminderEnabled, style: textTheme.titleMedium),
                          subtitle: Text(l10n.onboardingTimeHint, style: textTheme.bodySmall),
                          value: preferences.reminderEnabled,
                          onChanged: notifier.setReminderEnabled,
                        ),
                      ] else ...[
                        Text(l10n.onboardingReaderLabel, style: textTheme.titleMedium),
                        const SizedBox(height: 12),
                        SegmentedButton<ReaderScale>(
                          segments: [
                            ButtonSegment(value: ReaderScale.normal, label: Text(l10n.onboardingReaderNormal)),
                            ButtonSegment(value: ReaderScale.large, label: Text(l10n.onboardingReaderLarge)),
                            ButtonSegment(value: ReaderScale.xl, label: Text(l10n.onboardingReaderXl)),
                          ],
                          selected: {preferences.readerScale},
                          onSelectionChanged: (selection) => notifier.setReaderScale(selection.first),
                        ),
                        const SizedBox(height: 24),
                        Text(l10n.onboardingThemeLabel, style: textTheme.titleMedium),
                        const SizedBox(height: 12),
                        SegmentedButton<ThemePreference>(
                          segments: [
                            ButtonSegment(value: ThemePreference.system, label: Text(l10n.onboardingThemeSystem)),
                            ButtonSegment(value: ThemePreference.light, label: Text(l10n.onboardingThemeLight)),
                            ButtonSegment(value: ThemePreference.dark, label: Text(l10n.onboardingThemeDark)),
                          ],
                          selected: {preferences.theme},
                          onSelectionChanged: (selection) => notifier.setTheme(selection.first),
                        ),
                        const SizedBox(height: 24),
                        Text(l10n.privacyIntro, style: textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    border: Border(top: BorderSide(color: tokens.rule)),
                  ),
                  child: Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton(
                          onPressed: () => setState(() => _step -= 1),
                          child: Text(l10n.onboardingBack),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _step < 2
                              ? () => setState(() => _step += 1)
                              : _complete,
                          child: Text(_step < 2 ? l10n.onboardingNext : l10n.onboardingSubmit),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
