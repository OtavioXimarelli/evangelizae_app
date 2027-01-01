import 'dart:async';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../platform/mobile_ux_platform.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
import '../settings/info_pages.dart';
import '../shared/chapel_page_scaffold.dart';
import 'rosary_guide_sheet.dart';
import 'rosary_intentions_sheet.dart';
import 'rosary_map_sheet.dart';
import 'rosary_options_sheet.dart';
import 'widgets/prayer_folio_card.dart';
import 'widgets/rosary_segmented_progress.dart';
import 'widgets/tactile_rosary_rail.dart';

/// Full-screen guided prayer screen ("sacred territory", MOBILE_PORT_GUIDE §7.4).
/// Minimizes system chrome, keeps screen awake during prayer, offers opt-in
/// Focus/DND integration, anchors the active Mystery & Fruit throughout every
/// decade, guards against accidental back navigation, respects OS reduced
/// motion, and emits feather-light haptics only on major boundaries when
/// explicitly enabled.
class RosaryPrayerScreen extends ConsumerStatefulWidget {
  const RosaryPrayerScreen({super.key, this.onReturnToSanctuary});

  final VoidCallback? onReturnToSanctuary;

  @override
  ConsumerState<RosaryPrayerScreen> createState() => _RosaryPrayerScreenState();
}

class _RosaryPrayerScreenState extends ConsumerState<RosaryPrayerScreen>
    with WidgetsBindingObserver {
  static const int _autoAdvanceTickMs = 250;

  bool _showAnchoredScripture = false;
  bool _showTextPeek = false;
  bool _immersiveChrome = true;
  bool _dimChromeEnabled = true;
  bool _chromeDimmed = false;
  bool _dragDetentTicked = false;
  double _railDragProgress = 0.0;
  String? _lastPrayerText;
  bool _canOfferDnd = false;
  bool _dndActive = false;
  int _transitionDirection = 1;
  Timer? _autoAdvanceTimer;
  bool _autoAdvancePaused = false;
  int _autoAdvanceOverlayDepth = 0;
  String? _autoAdvanceContextKey;
  int _autoAdvanceTotalMs = 0;
  int _autoAdvanceRemainingMs = 0;
  late final MobileUxPlatform _platform;
  late final TextEditingController _reflectionController;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _platform = ref.read(mobileUxPlatformProvider);
    _reflectionController = TextEditingController(
      text: ref.read(prayerSessionProvider).reflection,
    );
    _enterSacredTerritory();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _pauseAutoAdvance();
    }
  }

  Future<void> _enterSacredTerritory() async {
    await _platform.setPrayerChrome(immersive: true, keepScreenOn: true);
    final canOpen = await _platform.canOpenDndSettings();
    final active = canOpen ? await _platform.isDndActive() : false;
    if (!mounted) return;
    setState(() {
      _canOfferDnd = canOpen;
      _dndActive = active;
    });
  }

  Future<void> _setImmersive(bool enabled) async {
    setState(() => _immersiveChrome = enabled);
    await _platform.setPrayerChrome(immersive: enabled, keepScreenOn: true);
  }

  @override
  void dispose() {
    _stopAutoAdvanceTimer();
    WidgetsBinding.instance.removeObserver(this);
    _platform.setPrayerChrome(immersive: false, keepScreenOn: false);
    _reflectionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _stopAutoAdvanceTimer() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
  }

  void _pauseAutoAdvance() {
    if (!ref.read(mobileUxProvider).autoAdvanceEnabled) return;
    _stopAutoAdvanceTimer();
    if (!_autoAdvancePaused && mounted) {
      setState(() => _autoAdvancePaused = true);
    }
  }

  void _resumeAutoAdvance() {
    if (_autoAdvanceRemainingMs <= 0) {
      _autoAdvanceRemainingMs = _autoAdvanceTotalMs;
    }
    setState(() => _autoAdvancePaused = false);
  }

  Future<T?> _withAutoAdvanceSuspended<T>(Future<T?> Function() action) async {
    _autoAdvanceOverlayDepth += 1;
    _stopAutoAdvanceTimer();
    try {
      return await action();
    } finally {
      _autoAdvanceOverlayDepth =
          (_autoAdvanceOverlayDepth - 1).clamp(0, 1 << 20);
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _syncAutoAdvance({
    required MobileUxPreferences mobileUx,
    required bool isCompleted,
    required bool isLast,
    required RosaryStep step,
  }) {
    if (!mobileUx.autoAdvanceEnabled) {
      _stopAutoAdvanceTimer();
      _autoAdvancePaused = false;
      _autoAdvanceContextKey = null;
      _autoAdvanceTotalMs = 0;
      _autoAdvanceRemainingMs = 0;
      return;
    }
    if (isCompleted || isLast) {
      _stopAutoAdvanceTimer();
      _autoAdvanceContextKey = step.id;
      _autoAdvanceTotalMs = 0;
      _autoAdvanceRemainingMs = 0;
      return;
    }

    final key =
        '${step.id}|${mobileUx.autoAdvancePace.name}|${mobileUx.autoAdvanceCustomSeconds}|'
        '${mobileUx.autoAdvanceProportional}|${mobileUx.prayerLanguageMode.name}|'
        '${mobileUx.hailMaryClausesEnabled}|${mobileUx.mysterySilenceCueEnabled}';
    final targetMs = computeAutoAdvanceDuration(
      step: step,
      pace: mobileUx.autoAdvancePace,
      customSeconds: mobileUx.autoAdvanceCustomSeconds,
      proportional: mobileUx.autoAdvanceProportional,
      languageMode: mobileUx.prayerLanguageMode,
      hailMaryClausesEnabled: mobileUx.hailMaryClausesEnabled,
      mysterySilenceCueEnabled: mobileUx.mysterySilenceCueEnabled,
    ).inMilliseconds;

    if (_autoAdvanceContextKey != key) {
      _autoAdvanceContextKey = key;
      _autoAdvanceTotalMs = targetMs;
      _autoAdvanceRemainingMs = targetMs;
      _stopAutoAdvanceTimer();
    }

    if (_autoAdvanceOverlayDepth > 0 || _autoAdvancePaused) {
      _stopAutoAdvanceTimer();
      return;
    }

    _autoAdvanceTimer ??= Timer.periodic(
      const Duration(milliseconds: _autoAdvanceTickMs),
      (_) => _onAutoAdvanceTick(),
    );
  }

  void _onAutoAdvanceTick() {
    if (!mounted) {
      _stopAutoAdvanceTimer();
      return;
    }
    _autoAdvanceRemainingMs -= _autoAdvanceTickMs;
    if (_autoAdvanceRemainingMs > 0) {
      setState(() {});
      return;
    }
    _stopAutoAdvanceTimer();
    final session = ref.read(prayerSessionProvider);
    final mobileUx = ref.read(mobileUxProvider);
    final steps = buildEnrichedDevotionSequence(
      session.activeDevotion,
      mysteryType: session.activeMysteryType,
      includeHailMaryClauses: mobileUx.hailMaryClausesEnabled,
      includeClosingLitany: mobileUx.includeClosingLitany,
    );
    final safeIndex = session.currentStepIndex.clamp(0, steps.length - 1);
    if (!mobileUx.autoAdvanceEnabled ||
        _autoAdvancePaused ||
        _autoAdvanceOverlayDepth > 0 ||
        session.isCompleted ||
        safeIndex >= steps.length - 1) {
      return;
    }
    _advanceStep(steps, safeIndex, fromAutoAdvance: true);
  }

  void _scrollToTop({bool animate = false}) {
    if (!_scrollController.hasClients) return;
    if (!animate) {
      _scrollController.jumpTo(0);
      return;
    }
    final duration = chapelMotion(context, 220);
    if (duration == Duration.zero) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.animateTo(
        0,
        duration: duration,
        curve: AppTheme.sacredCurve,
      );
    }
  }

  /// Calm one-tap pause: state is already persisted after every step, so
  /// pausing simply exits cleanly without discarding anything.
  void _pauseAndSave() {
    Navigator.of(context).pop();
  }

  Future<void> _confirmExit() async {
    final l10n = AppLocalizations.of(context);
    final choice = await _withAutoAdvanceSuspended(
      () => showChapelChoiceDialog<_ExitAction>(
        context: context,
        title: l10n.rosaryExitTitle,
        body: l10n.rosaryExitBody,
        destructiveAction: ChapelDialogAction(
          label: l10n.mobilePrayerExitDiscard,
          value: _ExitAction.discard,
        ),
        neutralAction: ChapelDialogAction(
          label: l10n.rosaryExitKeep,
          value: _ExitAction.keep,
        ),
        safeAction: ChapelDialogAction(
          label: l10n.mobilePrayerExitPauseSave,
          value: _ExitAction.saveAndExit,
        ),
      ),
    );
    if (!mounted || choice == null || choice == _ExitAction.keep) return;
    if (choice == _ExitAction.discard) {
      ref.read(prayerSessionProvider.notifier).discard();
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmFinish() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _withAutoAdvanceSuspended(
      () => showChapelConfirm(
        context: context,
        title: l10n.rosaryFinishConfirmTitle,
        body: l10n.rosaryFinishConfirmBody,
        confirmLabel: l10n.rosaryFinishConfirmAction,
        cancelLabel: l10n.rosaryFinishCancelAction,
        isDestructive: false,
      ),
    );
    if (confirmed == true) {
      ref.read(prayerSessionProvider.notifier).complete();
      if (ref.read(mobileUxProvider).hapticsEnabled) {
        await _platform.completionHaptic();
      }
    }
  }

  Future<void> _emitStepHaptic(RosaryStep targetStep) async {
    if (_dragDetentTicked) {
      _dragDetentTicked = false;
      return;
    }
    if (!ref.read(mobileUxProvider).hapticsEnabled) return;
    final kind = hapticKindForStep(targetStep);
    if (kind == PrayerHapticKind.boundaryMedium) {
      await _platform.featherTick();
    } else if (kind == PrayerHapticKind.beadLight) {
      await _platform.beadTick();
    }
  }

  bool _shouldPreserveScroll(RosaryStep from, RosaryStep to) {
    if (from.prayerTextPt == to.prayerTextPt &&
        from.decadeNumber == to.decadeNumber) {
      return true;
    }
    if (from.decadeNumber != null &&
        from.decadeNumber == to.decadeNumber &&
        from.type != PrayerStepType.mysteryIntro &&
        to.type != PrayerStepType.mysteryIntro) {
      return true;
    }
    return false;
  }

  Future<void> _advanceStep(
    List<RosaryStep> steps,
    int currentIndex, {
    bool fromAutoAdvance = false,
  }) async {
    if (!fromAutoAdvance) {
      _pauseAutoAdvance();
    }
    final nextIndex = (currentIndex + 1).clamp(0, steps.length - 1);
    final preserveScroll = _shouldPreserveScroll(steps[currentIndex], steps[nextIndex]);
    final prevDecade = steps[currentIndex].decadeNumber;
    final nextDecade = steps[nextIndex].decadeNumber;
    setState(() {
      _transitionDirection = 1;
      _showTextPeek = false;
      _lastPrayerText = steps[currentIndex].prayerTextPt;
      if (_dimChromeEnabled) {
        _chromeDimmed = true;
      }
      if (prevDecade != nextDecade) {
        _showAnchoredScripture = false;
      }
    });
    if (!fromAutoAdvance && !ref.read(mobileUxProvider).prayerTapHintSeen) {
      ref.read(mobileUxProvider.notifier).markPrayerTapHintSeen();
    }
    ref.read(prayerSessionProvider.notifier).advance(steps.length);
    if (!preserveScroll) {
      _scrollToTop(animate: true);
    }
    if (nextIndex != currentIndex) {
      await _emitStepHaptic(steps[nextIndex]);
    }
  }

  Future<void> _previousStep(List<RosaryStep> steps, int currentIndex) async {
    _pauseAutoAdvance();
    final prevIndex = (currentIndex - 1).clamp(0, steps.length - 1);
    final preserveScroll = _shouldPreserveScroll(steps[currentIndex], steps[prevIndex]);
    final prevDecade = steps[currentIndex].decadeNumber;
    final targetDecade = steps[prevIndex].decadeNumber;
    setState(() {
      _transitionDirection = -1;
      _showTextPeek = false;
      _lastPrayerText = steps[currentIndex].prayerTextPt;
      if (prevDecade != targetDecade) {
        _showAnchoredScripture = false;
      }
    });
    ref.read(prayerSessionProvider.notifier).back();
    if (!preserveScroll) {
      _scrollToTop(animate: true);
    }
    if (prevIndex != currentIndex) {
      await _emitStepHaptic(steps[prevIndex]);
    }
  }

  Future<void> _jumpToStep(
    List<RosaryStep> steps,
    int currentIndex,
    int targetIndex,
  ) async {
    _pauseAutoAdvance();
    final safeTarget = targetIndex.clamp(0, steps.length - 1);
    if (safeTarget == currentIndex) return;
    final preserveScroll = _shouldPreserveScroll(steps[currentIndex], steps[safeTarget]);
    final prevDecade = steps[currentIndex].decadeNumber;
    final targetDecade = steps[safeTarget].decadeNumber;
    setState(() {
      _transitionDirection = safeTarget >= currentIndex ? 1 : -1;
      _showTextPeek = false;
      _lastPrayerText = steps[currentIndex].prayerTextPt;
      if (prevDecade != targetDecade) {
        _showAnchoredScripture = false;
      }
    });
    ref.read(prayerSessionProvider.notifier).jumpTo(safeTarget);
    if (!preserveScroll) {
      _scrollToTop(animate: true);
    }
    await _emitStepHaptic(steps[safeTarget]);
  }

  Future<void> _shareCompletion(
    BuildContext context,
    AppLocalizations l10n,
    PrayerSessionState session,
  ) async {
    final isRosary = session.activeDevotion == DevotionType.rosario;
    final devotionTitle = isRosary
        ? mysteryLabel(l10n, session.activeMysteryType)
        : devotionLabel(l10n, session.activeDevotion);
    final body = isRosary
        ? l10n.mobilePrayerShareCompletionBody(devotionTitle)
        : l10n.mobilePrayerShareDevotionBody(devotionTitle);
    final mysteryNames = isRosary
        ? (rosaryMysteries[session.activeMysteryType]?.decades
                .map((d) => d.namePt)
                .toList() ??
            const <String>[])
        : const <String>[];

    await showChapelShareCardSheet(
      context: context,
      card: ChapelShareCard.rosaryCompleted(
        eyebrow: l10n.mobileShareCardRosaryEyebrow,
        headline: l10n.mobileShareCardRosaryTitle,
        mysteriesTitle: devotionTitle,
        mysteryNames: mysteryNames,
        wordmark: 'Evangelizae',
      ),
      filename: 'evangelizae-oracao.png',
      subject: l10n.mobilePrayerShareCompletionSubject,
      fallbackText: '$body\n\n— Evangelizae',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final session = ref.watch(prayerSessionProvider);
    final mobileUx = ref.watch(mobileUxProvider);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (session.isCompleted) {
      _stopAutoAdvanceTimer();
      final now = ref.read(clockProvider)();
      final showFeedbackLink = shouldShowCompletionFeedbackPrompt(
        mobileUx.lastFeedbackPromptDate,
        now,
      );
      return _CompletedView(
        devotion: session.activeDevotion,
        mysteryType: session.activeMysteryType,
        intentions: session.intentions,
        reduceMotion: reduceMotion,
        reflectionController: _reflectionController,
        onReflectionChanged: (value) => ref.read(prayerSessionProvider.notifier).updateReflection(value),
        onShare: () => _shareCompletion(context, l10n, session),
        onReturnSanctuary: () {
          Navigator.of(context).pop();
          widget.onReturnToSanctuary?.call();
        },
        onPrayAgain: () {
          ref.read(prayerSessionProvider.notifier).discard();
          Navigator.of(context).pop();
        },
        onFeedback: showFeedbackLink
            ? () {
                ref.read(mobileUxProvider.notifier).markFeedbackPrompted(
                      getDateKeyInTimeZone(ref.read(clockProvider)()),
                    );
                showNativeFeedbackSheet(context);
              }
            : null,
      );
    }

    final steps = buildEnrichedDevotionSequence(
      session.activeDevotion,
      mysteryType: session.activeMysteryType,
      includeHailMaryClauses: mobileUx.hailMaryClausesEnabled,
      includeClosingLitany: mobileUx.includeClosingLitany,
    );
    final beadTrack = buildRosaryBeadTrack(steps);
    final safeIndex = session.currentStepIndex.clamp(0, steps.length - 1);
    final step = steps[safeIndex];
    final currentNode = beadTrack.nodes[safeIndex];
    final progress = getRosaryProgress(step, session.activeDevotion);
    final isFirst = safeIndex == 0;
    final isLast = safeIndex == steps.length - 1;
    _syncAutoAdvance(
      mobileUx: mobileUx,
      isCompleted: session.isCompleted,
      isLast: isLast,
      step: step,
    );
    final isMysteryIntro = step.type == PrayerStepType.mysteryIntro;
    final decadeIntention = intentionForDecade(session.intentions, step.decadeNumber);
    final latinContent = completeLatinForStep(
      step,
      mysteryType: session.activeDevotion == DevotionType.rosario
          ? session.activeMysteryType
          : null,
      includeHailMaryClause: mobileUx.hailMaryClausesEnabled,
    );
    final isRepeatedPrayer =
        _lastPrayerText != null && _lastPrayerText == step.prayerTextPt;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chromeDimmed = _dimChromeEnabled && _chromeDimmed;
    final chromeFadeDuration = chapelMotion(context, 360);

    final phaseLabel = switch (progress.phase) {
      RosaryPhase.opening => l10n.rosaryPhaseOpening,
      RosaryPhase.closing => l10n.rosaryPhaseClosing,
      RosaryPhase.decades => session.activeDevotion == DevotionType.lagrimas
          ? l10n.rosaryGroupLabel(progress.decadeNumber ?? 1)
          : l10n.rosaryDecadeLabel(progress.decadeNumber ?? 1),
    };

    final contextSubtitle = session.activeDevotion == DevotionType.rosario
        ? mysteryLabel(l10n, session.activeMysteryType)
        : devotionLabel(l10n, session.activeDevotion);

    final showFocusPrompt = isFirst &&
        _canOfferDnd &&
        !_dndActive &&
        !mobileUx.focusPromptDismissed;

    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowRight): () {
            if (isLast) {
              _confirmFinish();
            } else {
              _advanceStep(steps, safeIndex);
            }
          },
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
            if (!isFirst) _previousStep(steps, safeIndex);
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: tokens.paper,
            body: Stack(
              children: [
                // Static faint seasonal ambient light behind the prayer canvas.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 240,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -1.05),
                          radius: 1.15,
                          colors: [
                            tokens.seasonAccent.withValues(alpha: isDark ? 0.09 : 0.05),
                            tokens.paper.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: FocusTraversalGroup(
                        policy: OrderedTraversalPolicy(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Quiet top bar that softly dims while praying and wakes on tap.
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(1),
                              child: Listener(
                                behavior: HitTestBehavior.translucent,
                                onPointerDown: (_) {
                                  if (_chromeDimmed) {
                                    setState(() => _chromeDimmed = false);
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
                                  child: LayoutBuilder(
                                    builder: (context, barConstraints) {
                                      final textScale =
                                          MediaQuery.textScalerOf(context).scale(14) / 14;
                                      final tightBar =
                                          barConstraints.maxWidth < 360 || textScale >= 1.5;
                                      final compactBar =
                                          barConstraints.maxWidth < 350 || textScale > 1.25;
                                      final iconOpacity = chromeDimmed ? 0.60 : 1.0;

                                      final pauseButton = TextButton(
                                        onPressed: _pauseAndSave,
                                        style: TextButton.styleFrom(
                                          foregroundColor: chromeDimmed
                                              ? tokens.ink.withValues(alpha: 0.82)
                                              : tokens.mutedInk,
                                          padding: const EdgeInsets.symmetric(horizontal: 10),
                                          minimumSize: const Size(48, 48),
                                        ),
                                        child: Text(
                                          l10n.rosaryPauseAction,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                      final progressBlock = Column(
                                        children: [
                                          Text(
                                            contextSubtitle,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: tokens.mutedInk,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            l10n.rosaryProgress(
                                              step.stepNumber,
                                              step.totalSteps,
                                            ),
                                            style: textTheme.labelLarge?.copyWith(
                                              fontSize: 13,
                                              color: chromeDimmed
                                                  ? tokens.ink.withValues(alpha: 0.82)
                                                  : tokens.ink,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      );

                                      Widget wrapDim(Widget child) => AnimatedOpacity(
                                            opacity: iconOpacity,
                                            duration: chromeFadeDuration,
                                            curve: AppTheme.sacredCurve,
                                            child: child,
                                          );

                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              wrapDim(
                                                IconButton(
                                                  tooltip: l10n.navigationLeavePrayer,
                                                  onPressed: _confirmExit,
                                                  icon: Icon(Icons.close, color: tokens.mutedInk),
                                                ),
                                              ),
                                              if (!tightBar) Flexible(child: pauseButton),
                                              if (!compactBar)
                                                Expanded(child: progressBlock)
                                              else
                                                const Spacer(),
                                              wrapDim(
                                                IconButton(
                                                  tooltip: l10n.rosaryIntentionsTitle,
                                                  onPressed: () =>
                                                      _withAutoAdvanceSuspended(
                                                    () => showRosaryIntentionsSheet(
                                                      context,
                                                    ),
                                                  ),
                                                  icon: Badge(
                                                    isLabelVisible: session.intentions.isNotEmpty,
                                                    offset: const Offset(4, -4),
                                                    label: Text('${session.intentions.length}'),
                                                    backgroundColor: tokens.seasonAccent,
                                                    textColor: tokens.onSeasonAccent,
                                                    child: Icon(
                                                      Icons.favorite_border,
                                                      color: tokens.mutedInk,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              wrapDim(
                                                IconButton(
                                                  tooltip: l10n.rosaryMapTitle,
                                                  onPressed: () =>
                                                      _withAutoAdvanceSuspended(
                                                    () => showRosaryMapSheet(
                                                      context: context,
                                                      devotion: session.activeDevotion,
                                                      steps: steps,
                                                      currentStepIndex: safeIndex,
                                                      furthestStepIndex:
                                                          session.furthestStepIndex,
                                                      onJumpTo: (index) {
                                                        _pauseAutoAdvance();
                                                        final safeTarget =
                                                            index.clamp(0, steps.length - 1);
                                                        final preserveScroll =
                                                            _shouldPreserveScroll(
                                                          steps[safeIndex],
                                                          steps[safeTarget],
                                                        );
                                                        setState(() {
                                                          _lastPrayerText = step.prayerTextPt;
                                                          _transitionDirection =
                                                              safeTarget >= safeIndex ? 1 : -1;
                                                        });
                                                        ref
                                                            .read(prayerSessionProvider.notifier)
                                                            .jumpTo(safeTarget);
                                                        if (!preserveScroll) {
                                                          _scrollToTop(animate: true);
                                                        }
                                                      },
                                                    ),
                                                  ),
                                                  icon: Icon(
                                                    Icons.map_outlined,
                                                    color: tokens.mutedInk,
                                                  ),
                                                ),
                                              ),
                                              wrapDim(
                                                IconButton(
                                                  tooltip: l10n.rosaryOptionsTitle,
                                                  onPressed: () =>
                                                      _withAutoAdvanceSuspended(
                                                    () => showRosaryOptionsSheet(
                                                      context: context,
                                                      isRosary: session.activeDevotion ==
                                                          DevotionType.rosario,
                                                      immersiveChrome: _immersiveChrome,
                                                      onImmersiveChanged: _setImmersive,
                                                      dimChromeDuringPrayer: _dimChromeEnabled,
                                                      onDimChromeChanged: (enabled) => setState(() {
                                                        _dimChromeEnabled = enabled;
                                                        if (!enabled) _chromeDimmed = false;
                                                      }),
                                                      onOpenGuide:
                                                          session.activeDevotion ==
                                                                  DevotionType.rosario
                                                              ? () =>
                                                                  _withAutoAdvanceSuspended(
                                                                    () =>
                                                                        showRosaryGuideSheet(
                                                                      context,
                                                                    ),
                                                                  )
                                                              : null,
                                                    ),
                                                  ),
                                                  icon: Icon(
                                                    Icons.tune_outlined,
                                                    color: tokens.mutedInk,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (compactBar || tightBar)
                                            Padding(
                                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                                              child: Wrap(
                                                alignment: WrapAlignment.center,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                spacing: 8,
                                                runSpacing: 4,
                                                children: [
                                                  if (tightBar) pauseButton,
                                                  progressBlock,
                                                ],
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            RosarySegmentedProgress(
                              segments: beadTrack.segments,
                              currentIndex: safeIndex,
                              tooltip: l10n.rosaryMapTitle,
                              onTap: () => _withAutoAdvanceSuspended(
                                () => showRosaryMapSheet(
                                  context: context,
                                  devotion: session.activeDevotion,
                                  steps: steps,
                                  currentStepIndex: safeIndex,
                                  furthestStepIndex: session.furthestStepIndex,
                                  onJumpTo: (index) =>
                                      _jumpToStep(steps, safeIndex, index),
                                ),
                              ),
                            ),

                      // Scrollable prayer reading area with swipe navigation
                      Expanded(
                        child: FocusTraversalOrder(
                          order: const NumericFocusOrder(2),
                          child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragEnd: (details) {
                            final velocity = details.primaryVelocity ?? 0;
                            if (velocity < -250) {
                              if (isLast) {
                                _confirmFinish();
                              } else {
                                _advanceStep(steps, safeIndex);
                              }
                            } else if (velocity > 250 && !isFirst) {
                              _previousStep(steps, safeIndex);
                            }
                          },
                          child: ListView(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                            children: [
                            // Pinned Mystery & Spiritual Fruit anchor throughout active decade beads
                            if (step.mystery != null && !isMysteryIntro) ...[
                              _MysteryAnchorCard(
                                mystery: step.mystery!,
                                decadeIntention: decadeIntention,
                                expanded: _showAnchoredScripture,
                                scale: scale,
                                onToggle: () {
                                  _pauseAutoAdvance();
                                  setState(
                                    () => _showAnchoredScripture =
                                        !_showAnchoredScripture,
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                            ],

                            Transform.translate(
                              offset: reduceMotion
                                  ? Offset.zero
                                  : Offset(-_railDragProgress * 22.0, 0),
                              child: Transform.scale(
                                scale: reduceMotion
                                    ? 1.0
                                    : 1.0 - _railDragProgress.abs() * 0.015,
                                child: AnimatedSwitcher(
                                  duration: chapelMotion(context, isRepeatedPrayer ? 200 : 280),
                                  switchInCurve: AppTheme.sacredCurve,
                                  switchOutCurve: AppTheme.sacredCurve,
                                  layoutBuilder: (currentChild, previousChildren) {
                                    return Stack(
                                      alignment: Alignment.topCenter,
                                      children: <Widget>[
                                        ...previousChildren,
                                        ?currentChild,
                                      ],
                                    );
                                  },
                                  transitionBuilder: (child, animation) {
                                    if (reduceMotion) return child;
                                    if (isRepeatedPrayer) {
                                      return FadeTransition(
                                        opacity: Tween<double>(begin: 0.80, end: 1.0)
                                            .animate(animation),
                                        child: child,
                                      );
                                    }
                                    final offsetTween = Tween<Offset>(
                                      begin: Offset(0.05 * _transitionDirection, 0),
                                      end: Offset.zero,
                                    );
                                    final scaleTween = Tween<double>(begin: 0.975, end: 1.0);
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: offsetTween.animate(animation),
                                        child: ScaleTransition(
                                          scale: scaleTween.animate(animation),
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: PrayerFolioCard(
                                    key: ValueKey<String>(step.id),
                                    step: step,
                                    beadNode: currentNode,
                                    devotion: session.activeDevotion,
                                    mysteryType: session.activeMysteryType,
                                    phaseLabel: phaseLabel,
                                    scale: scale,
                                    languageMode: mobileUx.prayerLanguageMode,
                                    onLanguageChanged: (mode) {
                                      _pauseAutoAdvance();
                                      ref
                                          .read(mobileUxProvider.notifier)
                                          .setPrayerLanguageMode(mode);
                                    },
                                    displayMode: mobileUx.prayerDisplayMode,
                                    showTextPeek: _showTextPeek,
                                    onToggleTextPeek: () {
                                      _pauseAutoAdvance();
                                      setState(
                                        () => _showTextPeek = !_showTextPeek,
                                      );
                                    },
                                    decadeIntention: decadeIntention,
                                    hailMaryClauseEnabled: mobileUx.hailMaryClausesEnabled,
                                    mysterySilenceCueEnabled: mobileUx.mysterySilenceCueEnabled,
                                    transitionDirection: _transitionDirection,
                                    reduceMotion: reduceMotion,
                                    onAdvance: isLast
                                        ? _confirmFinish
                                        : () => _advanceStep(steps, safeIndex),
                                    canGoBack: !isFirst,
                                    onPrevious: () => _previousStep(steps, safeIndex),
                                    latinContent: latinContent,
                                  ),
                                ),
                              ),
                            ),
                            if (showFocusPrompt) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                                decoration: BoxDecoration(
                                  color: tokens.paperRaised,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: tokens.rule),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.do_not_disturb_on_outlined,
                                        size: 18,
                                        color: tokens.mutedInk,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.mobileFocusPromptTitle,
                                            style: textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            l10n.mobileFocusPromptBody,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: tokens.mutedInk,
                                            ),
                                          ),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            children: [
                                              OutlinedButton(
                                                style: OutlinedButton.styleFrom(
                                                  visualDensity: VisualDensity.compact,
                                                  tapTargetSize: MaterialTapTargetSize.padded,
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                                ),
                                                onPressed: () async {
                                                  await _platform.openDndSettings();
                                                  final active = await _platform.isDndActive();
                                                  if (mounted) setState(() => _dndActive = active);
                                                },
                                                child: Text(l10n.mobileFocusOpenSettings),
                                              ),
                                              TextButton(
                                                style: TextButton.styleFrom(
                                                  visualDensity: VisualDensity.compact,
                                                  tapTargetSize: MaterialTapTargetSize.padded,
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                                ),
                                                onPressed: () => ref
                                                    .read(mobileUxProvider.notifier)
                                                    .dismissFocusPrompt(),
                                                child: Text(l10n.sanctuaryDismissReminder),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            ],
                          ),
                        ),
                        ),
                      ),

                      // Persistent bottom tactile bead dock replacing the "Próxima oração" button.
                      FocusTraversalOrder(
                        order: const NumericFocusOrder(3),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                tokens.paper.withValues(alpha: 0.0),
                                tokens.paper.withValues(alpha: 0.96),
                                tokens.paper,
                              ],
                              stops: const [0.0, 0.24, 1.0],
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (mobileUx.autoAdvanceEnabled)
                                _AutoAdvanceStrip(
                                  pace: mobileUx.autoAdvancePace,
                                  totalMs: _autoAdvanceTotalMs,
                                  remainingMs: _autoAdvanceRemainingMs,
                                  paused: _autoAdvancePaused,
                                  isLast: isLast,
                                  onTogglePause: () {
                                    if (_autoAdvancePaused) {
                                      _resumeAutoAdvance();
                                    } else {
                                      _pauseAutoAdvance();
                                    }
                                  },
                                  onOpenOptions: () => _withAutoAdvanceSuspended(
                                    () => showRosaryOptionsSheet(
                                      context: context,
                                      isRosary: session.activeDevotion ==
                                          DevotionType.rosario,
                                      immersiveChrome: _immersiveChrome,
                                      onImmersiveChanged: _setImmersive,
                                      dimChromeDuringPrayer: _dimChromeEnabled,
                                      onDimChromeChanged: (enabled) => setState(() {
                                        _dimChromeEnabled = enabled;
                                        if (!enabled) _chromeDimmed = false;
                                      }),
                                      onOpenGuide: session.activeDevotion ==
                                              DevotionType.rosario
                                          ? () => _withAutoAdvanceSuspended(
                                                () => showRosaryGuideSheet(
                                                  context,
                                                ),
                                              )
                                          : null,
                                    ),
                                  ),
                                ),
                              TactileRosaryRail(
                                nodes: beadTrack.nodes,
                                currentIndex: safeIndex,
                                furthestIndex: session.furthestStepIndex,
                                semanticsLabel: currentNode.labelPt,
                                onJumpTo: (target) => _jumpToStep(steps, safeIndex, target),
                                onDragProgress: (progress) {
                                  if (progress != 0.0) {
                                    _pauseAutoAdvance();
                                  }
                                  if (reduceMotion) return;
                                  if ((progress - _railDragProgress).abs() > 0.005 ||
                                      (progress == 0.0 && _railDragProgress != 0.0)) {
                                    setState(() => _railDragProgress = progress);
                                  }
                                },
                                onDetent: () {
                                  if (!ref.read(mobileUxProvider).hapticsEnabled) return;
                                  _dragDetentTicked = true;
                                  _platform.beadTick();
                                },
                                onDetentReset: () => _dragDetentTicked = false,
                                onAdvance: isLast
                                    ? _confirmFinish
                                    : () => _advanceStep(steps, safeIndex),
                                onBack: isFirst
                                    ? () {}
                                    : () => _previousStep(steps, safeIndex),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: l10n.rosaryPrevious,
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    onPressed: isFirst
                                        ? null
                                        : () => _previousStep(steps, safeIndex),
                                    icon: Icon(
                                      Icons.chevron_left,
                                      color: isFirst
                                          ? tokens.rule
                                          : tokens.mutedInk,
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedScale(
                                          scale: 1.0,
                                          duration: chapelMotion(context, 180),
                                          curve: AppTheme.sacredCurve,
                                          child: Text(
                                            currentNode.labelPt,
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: tokens.seasonAccent,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ),
                                        if (!mobileUx.prayerTapHintSeen) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            l10n.mobilePrayerTapToAdvanceHint,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall?.copyWith(
                                              fontSize: 11.5,
                                              color: tokens.mutedInk,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (!isLast)
                                    IconButton(
                                      tooltip: l10n.rosaryNext,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      onPressed: () => _advanceStep(steps, safeIndex),
                                      icon: Icon(
                                        Icons.chevron_right,
                                        color: tokens.oxblood,
                                      ),
                                    )
                                  else
                                    const SizedBox(width: 48),
                                ],
                              ),
                              if (isLast) ...[
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: ChapelPrimaryButton(
                                    label: l10n.rosaryFinish,
                                    onPressed: _confirmFinish,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  ),
                ),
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

enum _ExitAction { keep, saveAndExit, discard }

/// Compact opt-in auto-advance countdown strip rendered above the bead rail
/// only when the user explicitly enables hands-free pacing.
class _AutoAdvanceStrip extends StatelessWidget {
  const _AutoAdvanceStrip({
    required this.pace,
    required this.totalMs,
    required this.remainingMs,
    required this.paused,
    required this.isLast,
    required this.onTogglePause,
    required this.onOpenOptions,
  });

  final AutoAdvancePace pace;
  final int totalMs;
  final int remainingMs;
  final bool paused;
  final bool isLast;
  final VoidCallback onTogglePause;
  final VoidCallback onOpenOptions;

  String get _paceLabel => switch (pace) {
        AutoAdvancePace.slow => 'Lento',
        AutoAdvancePace.moderate => 'Moderado',
        AutoAdvancePace.brisk => 'Ágil',
        AutoAdvancePace.custom => 'Personalizado',
      };

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final safeTotal = totalMs <= 0 ? 1 : totalMs;
    final clampedRemaining = remainingMs.clamp(0, safeTotal);
    final progress = (safeTotal - clampedRemaining) / safeTotal;
    final remainingSec = (clampedRemaining / 1000).ceil();

    final statusText = isLast
        ? 'Última oração · conclua quando quiser'
        : paused
            ? 'Ritmo pausado · ${remainingSec}s'
            : '$_paceLabel · ${remainingSec}s';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isLast)
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 2.5,
                backgroundColor: tokens.rule,
                valueColor: AlwaysStoppedAnimation<Color>(tokens.seasonAccent),
              ),
            ),
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: paused || isLast ? tokens.mutedInk : tokens.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!isLast)
                TextButton.icon(
                  onPressed: onTogglePause,
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.ink,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: Icon(
                    paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    size: 18,
                  ),
                  label: Text(paused ? 'Retomar' : 'Pausar ritmo'),
                ),
              IconButton(
                tooltip: 'Ajustar ritmo automático',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onOpenOptions,
                icon: Icon(Icons.timer_outlined, size: 20, color: tokens.mutedInk),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Keeps the active Mystery name and Spiritual Fruit quietly anchored above
/// the beads throughout a decade so contemplation accompanies vocal prayer.
class _MysteryAnchorCard extends StatelessWidget {
  const _MysteryAnchorCard({
    required this.mystery,
    required this.expanded,
    required this.scale,
    required this.onToggle,
    this.decadeIntention,
  });

  final DecadeMystery mystery;
  final bool expanded;
  final double scale;
  final VoidCallback onToggle;
  final String? decadeIntention;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ChapelPanel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.rosaryRingDecadeLabel(mystery.decadeNumber, mystery.namePt),
                          style: textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.rosaryFruit}: ${mystery.fruitPt}',
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.seasonAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (decadeIntention != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Intenção: $decadeIntention',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.mutedInk,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: chapelMotion(context, 180),
                    curve: AppTheme.sacredCurve,
                    child: Icon(
                      Icons.expand_more,
                      size: 20,
                      color: tokens.mutedInk,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: chapelMotion(context, 180),
                curve: AppTheme.sacredCurve,
                alignment: Alignment.topCenter,
                child: expanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1),
                          ),
                          Text(
                            mystery.scripturePt,
                            style: textTheme.bodyMedium?.copyWith(
                              fontFamily: 'Source Serif 4',
                              fontStyle: FontStyle.italic,
                              fontSize: 15.5 * scale,
                              height: 1.6,
                              color: tokens.ink,
                            ),
                          ),
                          if (mystery.meditationPt != null &&
                              mystery.meditationPt!.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              mystery.meditationPt!,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 15 * scale,
                                height: 1.55,
                                color: tokens.mutedInk,
                              ),
                            ),
                          ],
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletedView extends StatelessWidget {
  const _CompletedView({
    required this.devotion,
    required this.mysteryType,
    required this.intentions,
    required this.reduceMotion,
    required this.reflectionController,
    required this.onReflectionChanged,
    required this.onShare,
    required this.onReturnSanctuary,
    required this.onPrayAgain,
    this.onFeedback,
  });

  final DevotionType devotion;
  final MysteryType mysteryType;
  final List<String> intentions;
  final bool reduceMotion;
  final TextEditingController reflectionController;
  final ValueChanged<String> onReflectionChanged;
  final VoidCallback onShare;
  final VoidCallback onReturnSanctuary;
  final VoidCallback onPrayAgain;
  final VoidCallback? onFeedback;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mysteriesGroup = devotion == DevotionType.rosario
        ? rosaryMysteries[mysteryType]
        : null;
    final prayedSummaryTitle = devotion == DevotionType.rosario
        ? mysteryLabel(l10n, mysteryType)
        : devotionLabel(l10n, devotion);

    return Scaffold(
      backgroundColor: tokens.paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 40),
              children: [
                // Single brief completion illumination (MOBILE_PORT_GUIDE.md §6.5)
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
                  duration: chapelMotion(context, 480),
                  curve: AppTheme.sacredCurve,
                  builder: (context, glow, child) {
                    return Center(
                      child: Container(
                        width: 112,
                        height: 112,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              tokens.seasonAccent.withValues(alpha: 0.24 * glow),
                              tokens.brassPale.withValues(alpha: 0.12 * glow),
                              tokens.paper.withValues(alpha: 0),
                            ],
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: const EvangelizaeMark(size: 60, withBadgeBackground: false),
                ),
                const SizedBox(height: 16),
                ChapelPanel(
                  highlighted: true,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChapelEyebrow(l10n.rosaryCompletedEyebrow, accent: true),
                      const SizedBox(height: 12),
                      Text(l10n.rosaryCompletedTitle, style: textTheme.headlineMedium),
                      const SizedBox(height: 12),
                      Text(l10n.rosaryCompletedBody, style: textTheme.bodyLarge),
                    ],
                  ),
                ),
                if (intentions.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  ChapelPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ChapelEyebrow(l10n.rosaryIntentionsTitle),
                        const SizedBox(height: 10),
                        for (final intention in intentions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('•  ', style: textTheme.bodyMedium?.copyWith(color: tokens.seasonAccent)),
                                Expanded(child: Text(intention, style: textTheme.bodyMedium)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ChapelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChapelEyebrow(l10n.mobilePrayerCompletedMysteriesTitle),
                      const SizedBox(height: 8),
                      Text(prayedSummaryTitle, style: textTheme.titleMedium),
                      if (mysteriesGroup != null) ...[
                        const SizedBox(height: 10),
                        for (final decade in mysteriesGroup.decades)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${decade.decadeNumber}. ${decade.namePt}',
                              style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(l10n.rosaryReflectionPrompt, style: textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: reflectionController,
                  onChanged: onReflectionChanged,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText: l10n.rosaryReflectionPlaceholder,
                    filled: true,
                    fillColor: tokens.paperRaised,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: tokens.rule),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: tokens.rule),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ChapelPrimaryButton(
                  label: l10n.rosaryReturnSanctuary,
                  onPressed: onReturnSanctuary,
                ),
                const SizedBox(height: 12),
                ChapelSecondaryButton(
                  label: l10n.mobilePrayerShareCompletionAction,
                  icon: Icons.ios_share_outlined,
                  onPressed: onShare,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: onPrayAgain,
                    child: Text(l10n.rosaryPrayAgain),
                  ),
                ),
                if (onFeedback != null) ...[
                  const SizedBox(height: 4),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: tokens.mutedInk,
                      ),
                      onPressed: onFeedback,
                      child: Text(l10n.mobileFeedbackCompletionPrompt),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
