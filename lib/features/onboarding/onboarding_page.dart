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

enum OnboardingMode { firstRun, deferredPersonalization, full }

enum _OnboardingStage {
  identity,
  liturgicalToday,
  beadRehearsal,
  atmosphereComfort,
  dailyRhythm,
  firstIntention,
}

/// Interactive local onboarding ("O Limiar do Santuário"):
/// - [OnboardingMode.firstRun]: fast 4-step path (identity, today's mysteries,
///   3-bead rehearsal, first intention), deferring appearance & reminders until
///   after the first completed prayer.
/// - [OnboardingMode.deferredPersonalization]: 2-step follow-up (appearance &
///   daily rhythm) linked from Sanctuary after the first prayer.
/// - [OnboardingMode.full]: all 6 steps (reachable from Settings).
///
/// Account-free, offline-first, and skippable at any stage.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({
    super.key,
    this.onFinished,
    this.onStartPrayerAfterFinish,
    this.isRedoFromSettings = false,
    this.mode,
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

  /// Controls which steps are shown. Defaults to [OnboardingMode.full] when
  /// [isRedoFromSettings] is true, and [OnboardingMode.firstRun] otherwise.
  final OnboardingMode? mode;

  static const int firstRunStepCount = 4;
  static const int deferredStepCount = 2;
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

  OnboardingMode get _effectiveMode =>
      widget.mode ??
      (widget.isRedoFromSettings ? OnboardingMode.full : OnboardingMode.firstRun);

  List<_OnboardingStage> get _stages => switch (_effectiveMode) {
        OnboardingMode.firstRun => const [
            _OnboardingStage.identity,
            _OnboardingStage.liturgicalToday,
            _OnboardingStage.beadRehearsal,
            _OnboardingStage.firstIntention,
          ],
        OnboardingMode.deferredPersonalization => const [
            _OnboardingStage.atmosphereComfort,
            _OnboardingStage.dailyRhythm,
          ],
        OnboardingMode.full => const [
            _OnboardingStage.identity,
            _OnboardingStage.liturgicalToday,
            _OnboardingStage.beadRehearsal,
            _OnboardingStage.atmosphereComfort,
            _OnboardingStage.dailyRhythm,
            _OnboardingStage.firstIntention,
          ],
      };

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _goToStep(int next) {
    final clamped = next.clamp(0, _stages.length - 1);
    if (clamped > _step && ref.read(mobileUxProvider).hapticsEnabled) {
      ref.read(mobileUxPlatformProvider).beadTick();
    }
    setState(() => _step = clamped);
    _scrollToTop();
  }

  void _complete() {
    if (ref.read(mobileUxProvider).hapticsEnabled) {
      ref.read(mobileUxPlatformProvider).beadTick();
    }
    if (_effectiveMode == OnboardingMode.deferredPersonalization) {
      ref.read(mobileUxProvider.notifier).dismissPersonalizePrompt();
      widget.onFinished?.call();
      return;
    }
    final notifier = ref.read(preferencesProvider.notifier);
    notifier.setFirstName(_nameController.text);
    notifier.finishOnboarding();
    if (_effectiveMode == OnboardingMode.full) {
      ref.read(mobileUxProvider.notifier).dismissPersonalizePrompt();
    }
    ref.read(intentionsBookProvider.notifier).commitDrafts(
          ref.read(prayerSessionProvider).intentions,
        );
    widget.onFinished?.call();
  }

  void _completeAndPrayNow() {
    if (ref.read(mobileUxProvider).hapticsEnabled) {
      ref.read(mobileUxPlatformProvider).beadTick();
    }
    final prefsNotifier = ref.read(preferencesProvider.notifier);
    final preferredDevotion = ref.read(mobileUxProvider).preferredDevotion;
    prefsNotifier.setFirstName(_nameController.text);
    prefsNotifier.finishOnboarding();
    if (_effectiveMode == OnboardingMode.full) {
      ref.read(mobileUxProvider.notifier).dismissPersonalizePrompt();
    }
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
    if (_effectiveMode == OnboardingMode.deferredPersonalization) {
      ref.read(mobileUxProvider.notifier).dismissPersonalizePrompt();
      widget.onFinished?.call();
      return;
    }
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
    if (enabled) {
      final accepted = await showNotificationPrePromptSheet(context);
      if (!accepted || !mounted) return;
    }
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

    final stages = _stages;
    final activeStage = stages[_step.clamp(0, stages.length - 1)];

    final (stepTitle, stepSubtitle) = switch (activeStage) {
      _OnboardingStage.identity => (l10n.onboardingStep1Title, l10n.onboardingSubtitle),
      _OnboardingStage.liturgicalToday => (
          l10n.mobileOnboardingStep2LiturgicalTitle,
          l10n.mobileOnboardingStep2LiturgicalSubtitle,
        ),
      _OnboardingStage.beadRehearsal => (
          l10n.mobileOnboardingStep3RehearsalTitle,
          l10n.mobileOnboardingStep3RehearsalSubtitle,
        ),
      _OnboardingStage.atmosphereComfort => (
          l10n.mobileOnboardingStep4ComfortTitle,
          l10n.mobileOnboardingStep4ComfortSubtitle,
        ),
      _OnboardingStage.dailyRhythm => (
          l10n.mobileOnboardingStep5RhythmTitle,
          l10n.mobileOnboardingStep5RhythmSubtitle,
        ),
      _OnboardingStage.firstIntention => (
          l10n.mobileOnboardingStep6IntentionTitle,
          l10n.mobileOnboardingStep6IntentionSubtitle,
        ),
    };

    final stepBody = switch (activeStage) {
      _OnboardingStage.identity => WelcomeIdentityStep(
          key: const ValueKey<int>(0),
          nameController: _nameController,
          onNameChanged: (val) => ref.read(preferencesProvider.notifier).setFirstName(val),
        ),
      _OnboardingStage.liturgicalToday => const LiturgicalTodayStep(key: ValueKey<int>(1)),
      _OnboardingStage.beadRehearsal => const BeadRehearsalStep(key: ValueKey<int>(2)),
      _OnboardingStage.atmosphereComfort => const AtmosphereComfortStep(key: ValueKey<int>(3)),
      _OnboardingStage.dailyRhythm => DailyRhythmStep(
          key: const ValueKey<int>(4),
          onSelectWindow: _selectWindow,
          onPickReminderTime: _pickReminderTime,
          onToggleOsReminder: _toggleOsReminder,
        ),
      _OnboardingStage.firstIntention => FirstIntentionStep(
          key: const ValueKey<int>(5),
          currentName: _nameController.text,
          onPrayNow: _completeAndPrayNow,
        ),
    };

    final isLastStep = _step >= stages.length - 1;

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
                                      .onboardingStepOf(_step + 1, stages.length)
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
                                  totalSteps: stages.length,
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
                          duration: chapelMotion(context, 180),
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
                      label: isLastStep
                          ? (_effectiveMode == OnboardingMode.deferredPersonalization
                              ? l10n.commonSave
                              : l10n.onboardingSubmit)
                          : l10n.onboardingNext,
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
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final duration = chapelMotion(context, 160);
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: duration,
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
