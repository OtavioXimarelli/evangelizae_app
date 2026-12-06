import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Default reminder time suggested for each [PrayerWindow].
String defaultReminderTimeForWindow(PrayerWindow window) => switch (window) {
      PrayerWindow.morning => '07:00',
      PrayerWindow.afternoon => '12:30',
      PrayerWindow.evening => '20:30',
    };

/// Optional 3-step local onboarding (name, prayer window & reminder, reading
/// comfort & theme). No account, no network calls; prepared users land
/// directly in the Sanctuary (`MOBILE_PORT_GUIDE.md` §3.2).
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({
    super.key,
    this.onFinished,
    this.isRedoFromSettings = false,
  });

  /// Optional callback when opened as a pushed route.
  final VoidCallback? onFinished;

  /// When true and the user is already onboarded, displays the
  /// `onboardingAlready*` confirmation gate before re-entering Step 1.
  final bool isRedoFromSettings;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  bool _confirmedRedo = false;
  bool _customTimePicked = false;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(preferencesProvider);
    _nameController = TextEditingController(text: prefs.firstName);
    const defaultTimes = {'07:00', '12:30', '20:30'};
    _customTimePicked = !defaultTimes.contains(prefs.reminderTime);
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

  Future<void> _selectWindow(PrayerWindow window) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(preferencesProvider.notifier);
    notifier.setPrayerWindow(window);
    if (!_customTimePicked) {
      final suggested = defaultReminderTimeForWindow(window);
      notifier.setReminderTime(suggested);
      await ref.read(mobileUxProvider.notifier).rescheduleIfEnabled(
            reminderTime: suggested,
            title: l10n.sanctuaryReminderTitle,
            body: l10n.sanctuaryReminderBody,
          );
    }
  }

  Future<void> _pickReminderTime(String current) async {
    final l10n = AppLocalizations.of(context);
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 7,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    final formatted = '$hh:$mm';
    _customTimePicked = true;
    ref.read(preferencesProvider.notifier).setReminderTime(formatted);
    await ref.read(mobileUxProvider.notifier).rescheduleIfEnabled(
          reminderTime: formatted,
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        );
  }

  Future<void> _toggleOsReminder(bool enabled, String reminderTime) async {
    final l10n = AppLocalizations.of(context);
    final success = await ref.read(mobileUxProvider.notifier).toggleOsReminder(
          enabled: enabled,
          reminderTime: reminderTime,
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        );
    if (enabled && !success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileOsReminderDenied)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final mobileUx = ref.watch(mobileUxProvider);
    final notifier = ref.read(preferencesProvider.notifier);

    if (widget.isRedoFromSettings && preferences.onboardedAt != null && !_confirmedRedo) {
      final readyTitle = preferences.firstName.isNotEmpty
          ? l10n.onboardingAlreadyTitle(preferences.firstName)
          : l10n.onboardingAlreadyTitleNoName;
      return Scaffold(
        backgroundColor: tokens.paper,
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.commonBack,
            onPressed: () => widget.onFinished?.call(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(l10n.onboardingEyebrow),
        ),
        body: ChapelPageScaffold(
          eyebrow: l10n.onboardingAlreadyEyebrow,
          title: readyTitle,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.onboardingAlreadyBody,
                style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 28),
              ChapelPrimaryButton(
                label: l10n.onboardingSanctuaryAction,
                onPressed: () => widget.onFinished?.call(),
              ),
              const SizedBox(height: 12),
              ChapelSecondaryButton(
                label: l10n.onboardingRedoAction,
                onPressed: () => setState(() => _confirmedRedo = true),
              ),
            ],
          ),
        ),
      );
    }

    final stepTitle = switch (_step) {
      0 => l10n.onboardingStep1Title,
      1 => l10n.onboardingStep2Title,
      _ => l10n.onboardingStep3Title,
    };

    final scale = readerScaleFactor(preferences.readerScale);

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
                  padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      ChapelEyebrow(
                        l10n.onboardingStepOf(_step + 1, 3),
                        accent: true,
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
                        ChapelPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.onboardingNameLabel, style: textTheme.titleMedium),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.done,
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
                      ] else if (_step == 1) ...[
                        ChapelPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.onboardingWindowLabel, style: textTheme.titleMedium),
                              const SizedBox(height: 12),
                              ChapelOptionGroup<PrayerWindow>(
                                options: [
                                  ChapelOption(value: PrayerWindow.morning, label: l10n.onboardingMorning),
                                  ChapelOption(value: PrayerWindow.afternoon, label: l10n.onboardingAfternoon),
                                  ChapelOption(value: PrayerWindow.evening, label: l10n.onboardingEvening),
                                ],
                                selected: preferences.prayerWindow,
                                onSelected: _selectWindow,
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
                                onChanged: (value) => _toggleOsReminder(value, preferences.reminderTime),
                              ),
                              if (preferences.reminderEnabled || mobileUx.osReminderEnabled) ...[
                                const SizedBox(height: 8),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(l10n.onboardingTimeLabel, style: textTheme.bodyMedium),
                                  trailing: OutlinedButton(
                                    onPressed: () => _pickReminderTime(preferences.reminderTime),
                                    child: Text(preferences.reminderTime),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ] else ...[
                        ChapelPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.onboardingReaderLabel, style: textTheme.titleMedium),
                              const SizedBox(height: 12),
                              ChapelOptionGroup<ReaderScale>(
                                options: [
                                  ChapelOption(value: ReaderScale.normal, label: l10n.onboardingReaderNormal),
                                  ChapelOption(value: ReaderScale.large, label: l10n.onboardingReaderLarge),
                                  ChapelOption(value: ReaderScale.xl, label: l10n.onboardingReaderXl),
                                ],
                                selected: preferences.readerScale,
                                onSelected: notifier.setReaderScale,
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: tokens.paper,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: tokens.rule),
                                ),
                                child: Text(
                                  RosaryPrayers.hailMaryPt,
                                  style: textTheme.bodyLarge?.copyWith(
                                    fontFamily: 'Source Serif 4',
                                    fontSize: 18 * scale,
                                    height: 1.68,
                                    color: tokens.ink,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: ChapelRuleOrnament(),
                              ),
                              Text(l10n.onboardingThemeLabel, style: textTheme.titleMedium),
                              const SizedBox(height: 12),
                              ChapelOptionGroup<ThemePreference>(
                                options: [
                                  ChapelOption(value: ThemePreference.system, label: l10n.onboardingThemeSystem),
                                  ChapelOption(value: ThemePreference.light, label: l10n.onboardingThemeLight),
                                  ChapelOption(value: ThemePreference.dark, label: l10n.onboardingThemeDark),
                                ],
                                selected: preferences.theme,
                                onSelected: notifier.setTheme,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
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
                        ChapelSecondaryButton(
                          label: l10n.onboardingBack,
                          onPressed: () => setState(() => _step -= 1),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: ChapelPrimaryButton(
                          label: _step < 2 ? l10n.onboardingNext : l10n.onboardingSubmit,
                          onPressed: _step < 2
                              ? () => setState(() => _step += 1)
                              : _complete,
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
