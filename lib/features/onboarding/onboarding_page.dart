import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
import '../rosary/rosary_prayer_screen.dart';
import '../shared/chapel_page_scaffold.dart';
import 'steps/atmosphere_comfort_step.dart';
import 'steps/bead_rehearsal_step.dart';
import 'steps/daily_rhythm_step.dart';
import 'steps/first_intention_step.dart';
import 'steps/liturgical_today_step.dart';
import 'steps/welcome_identity_step.dart';

/// Default reminder time suggested for each [PrayerWindow].
String defaultReminderTimeForWindow(PrayerWindow window) => switch (window) {
      PrayerWindow.morning => '07:00',
      PrayerWindow.afternoon => '12:30',
      PrayerWindow.evening => '20:30',
    };

/// 6-stage interactive local onboarding ("O Limiar do Santuário"):
/// 1. Live Sanctuary greeting & familiarity path
/// 2. Interactive Liturgical Today & 5-Mystery explorer
/// 3. Hands-on 3-bead prayer rehearsal & haptic boundary feel
/// 4. Live appearance, dual-specimen reading studio & quiet territory check
/// 5. Daily prayer rhythm & honest reminder preview
/// 6. First personal intention offering & Sanctuary threshold
///
/// Account-free, offline-first, and skippable at any stage.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({
    super.key,
    this.onFinished,
    this.onStartPrayerAfterFinish,
    this.isRedoFromSettings = false,
  });

  /// Callback invoked when onboarding finishes or is skipped.
  final VoidCallback? onFinished;

  /// Optional callback used by root `WelcomePage` when the user finishes
  /// Stage 6 via "Rezar o Rosário agora" so `AppShell` mounts underneath the
  /// pushed prayer screen.
  final VoidCallback? onStartPrayerAfterFinish;

  /// When true and the user is already onboarded, displays the
  /// `onboardingAlready*` confirmation gate before re-entering Stage 1.
  final bool isRedoFromSettings;

  static const int totalSteps = 6;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _step = 0;
  bool _confirmedRedo = false;
  bool _customTimePicked = false;
  late final TextEditingController _nameController;
  final _scrollController = ScrollController();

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
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _goToStep(int next) {
    setState(() => _step = next.clamp(0, OnboardingPage.totalSteps - 1));
    _scrollToTop();
  }

  void _complete() {
    final notifier = ref.read(preferencesProvider.notifier);
    notifier.setFirstName(_nameController.text);
    notifier.finishOnboarding();
    ref.read(intentionsBookProvider.notifier).commitDrafts(
          ref.read(prayerSessionProvider).intentions,
        );
    widget.onFinished?.call();
  }

  void _completeAndPrayNow() {
    final prefsNotifier = ref.read(preferencesProvider.notifier);
    final preferredDevotion = ref.read(mobileUxProvider).preferredDevotion;
    prefsNotifier.setFirstName(_nameController.text);
    prefsNotifier.finishOnboarding();
    ref.read(intentionsBookProvider.notifier).commitDrafts(
          ref.read(prayerSessionProvider).intentions,
        );

    // Starts the preferred devotion while carrying over any pre-session
    // intentions offered in Stage 6, but never wipes an in-progress session.
    final session = ref.read(prayerSessionProvider);
    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;
    if (!hasInProgress) {
      ref.read(prayerSessionProvider.notifier).start(devotion: preferredDevotion);
    }

    if (widget.onStartPrayerAfterFinish != null) {
      widget.onFinished?.call();
      widget.onStartPrayerAfterFinish!.call();
      return;
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
      );
    } else {
      widget.onFinished?.call();
    }
  }

  void _skip() {
    final trimmed = _nameController.text.trim();
    final notifier = ref.read(preferencesProvider.notifier);
    if (trimmed.isNotEmpty) {
      notifier.setFirstName(trimmed);
    }
    notifier.finishOnboarding();
    final drafts = ref.read(prayerSessionProvider).intentions;
    if (drafts.isNotEmpty) {
      ref.read(intentionsBookProvider.notifier).commitDrafts(drafts);
    }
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final preferences = ref.watch(preferencesProvider);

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

    final (stepTitle, stepSubtitle) = switch (_step) {
      0 => (l10n.onboardingStep1Title, l10n.onboardingSubtitle),
      1 => (
          l10n.mobileOnboardingStep2LiturgicalTitle,
          l10n.mobileOnboardingStep2LiturgicalSubtitle,
        ),
      2 => (
          l10n.mobileOnboardingStep3RehearsalTitle,
          l10n.mobileOnboardingStep3RehearsalSubtitle,
        ),
      3 => (
          l10n.mobileOnboardingStep4ComfortTitle,
          l10n.mobileOnboardingStep4ComfortSubtitle,
        ),
      4 => (
          l10n.mobileOnboardingStep5RhythmTitle,
          l10n.mobileOnboardingStep5RhythmSubtitle,
        ),
      _ => (
          l10n.mobileOnboardingStep6IntentionTitle,
          l10n.mobileOnboardingStep6IntentionSubtitle,
        ),
    };

    final stepBody = switch (_step) {
      0 => WelcomeIdentityStep(
          key: const ValueKey<int>(0),
          nameController: _nameController,
          onNameChanged: (val) => ref.read(preferencesProvider.notifier).setFirstName(val),
        ),
      1 => const LiturgicalTodayStep(key: ValueKey<int>(1)),
      2 => const BeadRehearsalStep(key: ValueKey<int>(2)),
      3 => const AtmosphereComfortStep(key: ValueKey<int>(3)),
      4 => DailyRhythmStep(
          key: const ValueKey<int>(4),
          onSelectWindow: _selectWindow,
          onPickReminderTime: _pickReminderTime,
          onToggleOsReminder: _toggleOsReminder,
        ),
      _ => FirstIntentionStep(
          key: const ValueKey<int>(5),
          currentName: _nameController.text,
          onPrayNow: _completeAndPrayNow,
        ),
    };

    final isLastStep = _step >= OnboardingPage.totalSteps - 1;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) {
          _goToStep(_step - 1);
        }
      },
      child: Scaffold(
        backgroundColor: tokens.paper,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Native Mobile Top Chrome: Back button + Step Eyebrow + Skip
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: _step > 0 ? l10n.onboardingBack : l10n.commonBack,
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          onPressed: _step > 0
                              ? () => _goToStep(_step - 1)
                              : () => widget.onFinished?.call(),
                          icon: Icon(
                            _step > 0 ? Icons.arrow_back_rounded : Icons.close_rounded,
                            color: tokens.ink,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n
                                      .onboardingStepOf(_step + 1, OnboardingPage.totalSteps)
                                      .toUpperCase(),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: tokens.seasonAccent,
                                    fontSize: 10.5,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _SegmentedStepBar(
                                  currentStep: _step,
                                  totalSteps: OnboardingPage.totalSteps,
                                  reduceMotion: reduceMotion,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 0,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 148),
                            child: TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              onPressed: _skip,
                              child: Text(
                                l10n.onboardingSkip,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Scrollable Interactive Stage Body
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      children: [
                        Text(
                          stepTitle,
                          style: TextStyle(
                            fontFamily: 'Source Serif 4',
                            fontSize: 28,
                            fontWeight: const FontWeight(600),
                            letterSpacing: -0.45,
                            height: 1.12,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          stepSubtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 15.5,
                            height: 1.5,
                            color: tokens.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          switchInCurve: AppTheme.sacredCurve,
                          switchOutCurve: AppTheme.sacredCurve,
                          child: stepBody,
                        ),
                      ],
                    ),
                  ),

                  // Focused One-Handed Thumb-Zone Primary Action Dock
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                    decoration: BoxDecoration(
                      color: tokens.paper,
                      border: Border(top: BorderSide(color: tokens.rule)),
                    ),
                    child: ChapelPrimaryButton(
                      label: isLastStep ? l10n.onboardingSubmit : l10n.onboardingNext,
                      onPressed: isLastStep ? _complete : () => _goToStep(_step + 1),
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

class _SegmentedStepBar extends StatelessWidget {
  const _SegmentedStepBar({
    required this.currentStep,
    required this.totalSteps,
    required this.reduceMotion,
  });

  final int currentStep;
  final int totalSteps;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                curve: AppTheme.sacredCurve,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: i == currentStep
                      ? tokens.oxblood
                      : i < currentStep
                          ? tokens.seasonAccent.withValues(alpha: 0.7)
                          : tokens.paperDeep,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
