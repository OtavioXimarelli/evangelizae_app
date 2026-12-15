import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/semantics.dart';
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

class _RosaryPrayerScreenState extends ConsumerState<RosaryPrayerScreen> {
  bool _showLatin = false;
  bool _showAnchoredScripture = false;
  bool _immersiveChrome = true;
  bool _canOfferDnd = false;
  bool _dndActive = false;
  int _transitionDirection = 1;
  late final MobileUxPlatform _platform;
  late final TextEditingController _reflectionController;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _platform = ref.read(mobileUxPlatformProvider);
    _reflectionController = TextEditingController(
      text: ref.read(prayerSessionProvider).reflection,
    );
    _enterSacredTerritory();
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
    _platform.setPrayerChrome(immersive: false, keepScreenOn: false);
    _reflectionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  /// Calm one-tap pause: state is already persisted after every step, so
  /// pausing simply exits cleanly without discarding anything.
  void _pauseAndSave() {
    Navigator.of(context).pop();
  }

  Future<void> _confirmExit() async {
    final l10n = AppLocalizations.of(context);
    final choice = await showChapelChoiceDialog<_ExitAction>(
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
    );
    if (!mounted || choice == null || choice == _ExitAction.keep) return;
    if (choice == _ExitAction.discard) {
      ref.read(prayerSessionProvider.notifier).discard();
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmFinish() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showChapelConfirm(
      context: context,
      title: l10n.rosaryFinishConfirmTitle,
      body: l10n.rosaryFinishConfirmBody,
      confirmLabel: l10n.rosaryFinishConfirmAction,
      cancelLabel: l10n.rosaryFinishCancelAction,
      isDestructive: false,
    );
    if (confirmed == true) {
      ref.read(prayerSessionProvider.notifier).complete();
      if (ref.read(mobileUxProvider).hapticsEnabled) {
        await _platform.completionHaptic();
      }
    }
  }

  Future<void> _advanceStep(List<RosaryStep> steps, int currentIndex) async {
    final nextIndex = (currentIndex + 1).clamp(0, steps.length - 1);
    final prevDecade = steps[currentIndex].decadeNumber;
    final nextDecade = steps[nextIndex].decadeNumber;
    setState(() {
      _transitionDirection = 1;
      if (prevDecade != nextDecade) {
        _showAnchoredScripture = false;
      }
    });
    if (!ref.read(mobileUxProvider).prayerTapHintSeen) {
      ref.read(mobileUxProvider.notifier).markPrayerTapHintSeen();
    }
    ref.read(prayerSessionProvider.notifier).advance(steps.length);
    _scrollToTop();
    if (nextIndex != currentIndex && ref.read(mobileUxProvider).hapticsEnabled) {
      final kind = hapticKindForStep(steps[nextIndex]);
      if (kind == PrayerHapticKind.boundaryMedium) {
        await _platform.featherTick();
      } else if (kind == PrayerHapticKind.beadLight) {
        await _platform.beadTick();
      }
    }
  }

  void _previousStep() {
    setState(() => _transitionDirection = -1);
    ref.read(prayerSessionProvider.notifier).back();
    _scrollToTop();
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

    final steps = buildDevotionSequence(
      session.activeDevotion,
      mysteryType: session.activeMysteryType,
    );
    final safeIndex = session.currentStepIndex.clamp(0, steps.length - 1);
    final step = steps[safeIndex];
    final progress = getRosaryProgress(step, session.activeDevotion);
    final isFirst = safeIndex == 0;
    final isLast = safeIndex == steps.length - 1;
    final isMysteryIntro = step.type == PrayerStepType.mysteryIntro;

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

    final primaryActionLabel = isLast
        ? l10n.rosaryFinish
        : (isMysteryIntro && session.activeDevotion == DevotionType.rosario)
            ? l10n.rosaryStartDecade
            : l10n.rosaryNext;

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
            if (!isFirst) _previousStep();
          },
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: tokens.paper,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Quiet top bar (collapses to 2 rows on narrow screens / large OS text scales)
                        FocusTraversalOrder(
                          order: const NumericFocusOrder(1),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                        child: LayoutBuilder(
                          builder: (context, barConstraints) {
                            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                            final tightBar = barConstraints.maxWidth < 360 || textScale >= 1.5;
                            final compactBar = barConstraints.maxWidth < 400 || textScale > 1.25;
                            final pauseButton = TextButton(
                              onPressed: _pauseAndSave,
                              style: TextButton.styleFrom(
                                foregroundColor: tokens.mutedInk,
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
                                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  l10n.rosaryProgress(step.stepNumber, step.totalSteps),
                                  style: textTheme.labelLarge?.copyWith(fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            );

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: l10n.navigationLeavePrayer,
                                      onPressed: _confirmExit,
                                      icon: Icon(Icons.close, color: tokens.mutedInk),
                                    ),
                                    if (!tightBar) ...[
                                      Flexible(child: pauseButton),
                                    ],
                                    if (!compactBar)
                                      Expanded(child: progressBlock)
                                    else
                                      const Spacer(),
                                    IconButton(
                                      tooltip: l10n.rosaryIntentionsTitle,
                                      onPressed: () => showRosaryIntentionsSheet(context),
                                      icon: Badge(
                                        isLabelVisible: session.intentions.isNotEmpty,
                                        offset: const Offset(4, -4),
                                        label: Text('${session.intentions.length}'),
                                        backgroundColor: tokens.seasonAccent,
                                        child: Icon(Icons.favorite_border, color: tokens.mutedInk),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l10n.rosaryMapTitle,
                                      onPressed: () => showRosaryMapSheet(
                                        context: context,
                                        devotion: session.activeDevotion,
                                        steps: steps,
                                        currentStepIndex: safeIndex,
                                        furthestStepIndex: session.furthestStepIndex,
                                        onJumpTo: (index) {
                                          ref.read(prayerSessionProvider.notifier).jumpTo(index);
                                          _scrollToTop();
                                        },
                                      ),
                                      icon: Icon(Icons.map_outlined, color: tokens.mutedInk),
                                    ),
                                    IconButton(
                                      tooltip: l10n.rosaryOptionsTitle,
                                      onPressed: () => showRosaryOptionsSheet(
                                        context: context,
                                        immersiveChrome: _immersiveChrome,
                                        onImmersiveChanged: _setImmersive,
                                      ),
                                      icon: Icon(Icons.tune_outlined, color: tokens.mutedInk),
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
                      LinearProgressIndicator(
                        value: step.stepNumber / step.totalSteps,
                        minHeight: 2,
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
                              _previousStep();
                            }
                          },
                          child: ListView(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                            children: [
                            if (showFocusPrompt) ...[
                              ChapelPanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l10n.mobileFocusPromptTitle, style: textTheme.titleMedium),
                                    const SizedBox(height: 6),
                                    Text(l10n.mobileFocusPromptBody, style: textTheme.bodySmall),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: () async {
                                            await _platform.openDndSettings();
                                            final active = await _platform.isDndActive();
                                            if (mounted) setState(() => _dndActive = active);
                                          },
                                          child: Text(l10n.mobileFocusOpenSettings),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              ref.read(mobileUxProvider.notifier).dismissFocusPrompt(),
                                          child: Text(l10n.sanctuaryDismissReminder),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],

                            // Pinned Mystery & Spiritual Fruit anchor throughout active decade beads
                            if (step.mystery != null && !isMysteryIntro) ...[
                              _MysteryAnchorCard(
                                mystery: step.mystery!,
                                expanded: _showAnchoredScripture,
                                scale: scale,
                                onToggle: () => setState(
                                  () => _showAnchoredScripture = !_showAnchoredScripture,
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],

                            AnimatedSwitcher(
                              duration: chapelMotion(context, 180),
                              switchInCurve: AppTheme.sacredCurve,
                              switchOutCurve: AppTheme.sacredCurve,
                              transitionBuilder: (child, animation) {
                                if (reduceMotion) return child;
                                final offsetTween = Tween<Offset>(
                                  begin: Offset(0.04 * _transitionDirection, 0),
                                  end: Offset.zero,
                                );
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: offsetTween.animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                              child: Column(
                                key: ValueKey<String>(step.id),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Semantics(
                                    customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                                      CustomSemanticsAction(
                                        label: l10n.mobilePrayerNextBeadAction,
                                      ): () {
                                        if (isLast) {
                                          _confirmFinish();
                                        } else {
                                          _advanceStep(steps, safeIndex);
                                        }
                                      },
                                      if (!isFirst)
                                        CustomSemanticsAction(
                                          label: l10n.mobilePrayerPreviousBeadAction,
                                        ): _previousStep,
                                    },
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: isLast
                                          ? _confirmFinish
                                          : () => _advanceStep(steps, safeIndex),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          ChapelEyebrow(phaseLabel, accent: true),
                                          const SizedBox(height: 12),
                                          _BeadStrip(
                                            devotion: session.activeDevotion,
                                            progress: progress,
                                            reduceMotion: reduceMotion,
                                          ),
                                          Text(
                                            step.titlePt,
                                            style: textTheme.headlineMedium?.copyWith(
                                              fontSize: 26 * scale,
                                              height: 1.18,
                                            ),
                                          ),
                                          if (step.mystery != null && isMysteryIntro) ...[
                                            const SizedBox(height: 14),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: tokens.paperDeep,
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: tokens.rule),
                                              ),
                                              child: Text(
                                                '${l10n.rosaryFruit}: ${step.mystery!.fruitPt}',
                                                style: textTheme.bodyMedium?.copyWith(
                                                  color: tokens.seasonAccent,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            ChapelPanel(
                                              padding: const EdgeInsets.all(18),
                                              child: IntrinsicHeight(
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                                  children: [
                                                    Container(
                                                      width: 3,
                                                      decoration: BoxDecoration(
                                                        color: tokens.seasonAccent,
                                                        borderRadius: BorderRadius.circular(2),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 14),
                                                    Expanded(
                                                      child: Text(
                                                        step.prayerTextPt,
                                                        style: textTheme.bodyLarge?.copyWith(
                                                          fontFamily: 'Source Serif 4',
                                                          fontStyle: FontStyle.italic,
                                                          fontSize: 19 * scale,
                                                          height: 1.72,
                                                          color: tokens.ink,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ] else ...[
                                            const SizedBox(height: 24),
                                            Text(
                                              step.prayerTextPt,
                                              style: textTheme.bodyLarge?.copyWith(
                                                fontFamily: 'Source Serif 4',
                                                fontSize: 19 * scale,
                                                height: 1.72,
                                                color: tokens.ink,
                                              ),
                                            ),
                                          ],
                                          if (!mobileUx.prayerTapHintSeen) ...[
                                            const SizedBox(height: 14),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.touch_app_outlined,
                                                  size: 15,
                                                  color: tokens.mutedInk,
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    l10n.mobilePrayerTapToAdvanceHint,
                                                    style: textTheme.bodySmall?.copyWith(
                                                      color: tokens.mutedInk,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (step.latinText != null) ...[
                                    const SizedBox(height: 20),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton(
                                        onPressed: () => setState(() => _showLatin = !_showLatin),
                                        child: Text(_showLatin ? l10n.rosaryHideLatin : l10n.rosaryShowLatin),
                                      ),
                                    ),
                                    if (_showLatin)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          step.latinText!,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontFamily: 'Source Serif 4',
                                            fontStyle: FontStyle.italic,
                                            fontSize: 16 * scale,
                                            height: 1.65,
                                            color: tokens.mutedInk,
                                          ),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    l10n.rosaryAutosaveHint,
                                    style: textTheme.bodySmall,
                                  ),
                                ),
                                if (session.activeDevotion == DevotionType.rosario)
                                  TextButton(
                                    onPressed: () => showRosaryGuideSheet(context),
                                    child: Text(l10n.rosaryGuideTrigger),
                                  ),
                              ],
                            ),
                            ],
                          ),
                        ),
                        ),
                      ),

                      // Bottom one-handed reach controls (§7.1)
                      FocusTraversalOrder(
                        order: const NumericFocusOrder(3),
                        child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        decoration: BoxDecoration(
                          color: tokens.paper,
                          border: Border(top: BorderSide(color: tokens.rule)),
                        ),
                        child: LayoutBuilder(
                          builder: (context, bottomConstraints) {
                            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                            final stackVertically =
                                bottomConstraints.maxWidth < 340 && textScale > 1.25;
                            if (stackVertically) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ChapelPrimaryButton(
                                    label: primaryActionLabel,
                                    onPressed: isLast
                                        ? _confirmFinish
                                        : () => _advanceStep(steps, safeIndex),
                                  ),
                                  const SizedBox(height: 8),
                                  ChapelSecondaryButton(
                                    label: l10n.rosaryPrevious,
                                    onPressed: isFirst ? null : _previousStep,
                                  ),
                                ],
                              );
                            }
                            return Row(
                              children: [
                                ChapelSecondaryButton(
                                  label: l10n.rosaryPrevious,
                                  onPressed: isFirst ? null : _previousStep,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ChapelPrimaryButton(
                                    label: primaryActionLabel,
                                    onPressed: isLast
                                        ? _confirmFinish
                                        : () => _advanceStep(steps, safeIndex),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _ExitAction { keep, saveAndExit, discard }

/// Keeps the active Mystery name and Spiritual Fruit quietly anchored above
/// the beads throughout a decade so contemplation accompanies vocal prayer.
class _MysteryAnchorCard extends StatelessWidget {
  const _MysteryAnchorCard({
    required this.mystery,
    required this.expanded,
    required this.scale,
    required this.onToggle,
  });

  final DecadeMystery mystery;
  final bool expanded;
  final double scale;
  final VoidCallback onToggle;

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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: tokens.mutedInk,
                  ),
                ],
              ),
              if (expanded) ...[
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BeadStrip extends StatelessWidget {
  const _BeadStrip({
    required this.devotion,
    required this.progress,
    required this.reduceMotion,
  });

  final DevotionType devotion;
  final RosaryProgress progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final duration = chapelMotion(context, 180);

    int? total;
    int? current;
    String? label;

    if (progress.openingHailMary != null) {
      total = 3;
      current = progress.openingHailMary;
      label = l10n.rosaryOpeningHailMaryOf(current!);
    } else if (devotion == DevotionType.rosario && progress.beadInDecade != null) {
      total = 10;
      current = progress.beadInDecade;
      label = l10n.rosaryHailMaryOf(current!, total);
    } else if (devotion == DevotionType.saoJose && progress.beadInDecade != null && progress.beadInDecade! > 1) {
      total = 10;
      current = progress.beadInDecade! - 1;
    } else if (devotion == DevotionType.lagrimas && progress.beadInDecade != null && progress.beadInDecade! > 1) {
      total = 7;
      current = progress.beadInDecade! - 1;
    }

    if (total == null || current == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        label: label ?? l10n.rosaryBeadsLabel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 1; i <= total; i++)
                  AnimatedScale(
                    scale: i == current ? 1.2 : 1.0,
                    duration: duration,
                    curve: Curves.easeOut,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOut,
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < current
                            ? tokens.seasonAccent
                            : i == current
                                ? tokens.oxblood
                                : tokens.paperDeep,
                        border: Border.all(
                          color: i == current ? tokens.oxblood : tokens.rule,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (label != null) ...[
              const SizedBox(height: 6),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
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
