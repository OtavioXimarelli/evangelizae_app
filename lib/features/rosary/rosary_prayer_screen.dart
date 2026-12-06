import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../platform/mobile_ux_platform.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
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
    await _platform.setPrayerChrome(immersive: true);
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
    await _platform.setPrayerChrome(immersive: enabled);
  }

  @override
  void dispose() {
    _platform.setPrayerChrome(immersive: false);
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
    final tokens = ChapelTokens.of(context);
    final choice = await showDialog<_ExitAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.rosaryExitTitle),
        content: Text(l10n.rosaryExitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_ExitAction.keep),
            child: Text(l10n.rosaryExitKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_ExitAction.discard),
            style: TextButton.styleFrom(foregroundColor: tokens.danger),
            child: Text(l10n.rosaryExitDiscard),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_ExitAction.saveAndExit),
            child: Text(l10n.rosaryExitSave),
          ),
        ],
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.rosaryFinishConfirmTitle),
        content: Text(l10n.rosaryFinishConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.rosaryFinishCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.rosaryFinishConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(prayerSessionProvider.notifier).complete();
      if (ref.read(mobileUxProvider).hapticsEnabled) {
        await _platform.featherTick();
      }
    }
  }

  Future<void> _advanceStep(List<RosaryStep> steps, int currentIndex) async {
    final nextIndex = (currentIndex + 1).clamp(0, steps.length - 1);
    final prevDecade = steps[currentIndex].decadeNumber;
    final nextDecade = steps[nextIndex].decadeNumber;
    if (prevDecade != nextDecade) {
      setState(() => _showAnchoredScripture = false);
    }
    ref.read(prayerSessionProvider.notifier).advance(steps.length);
    _scrollToTop();
    if (nextIndex != currentIndex &&
        ref.read(mobileUxProvider).hapticsEnabled &&
        shouldTriggerStepHaptic(steps[nextIndex])) {
      await _platform.featherTick();
    }
  }

  void _previousStep() {
    ref.read(prayerSessionProvider.notifier).back();
    _scrollToTop();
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
      return _CompletedView(
        intentions: session.intentions,
        reduceMotion: reduceMotion,
        reflectionController: _reflectionController,
        onReflectionChanged: (value) => ref.read(prayerSessionProvider.notifier).updateReflection(value),
        onReturnSanctuary: () {
          Navigator.of(context).pop();
          widget.onReturnToSanctuary?.call();
        },
        onPrayAgain: () {
          ref.read(prayerSessionProvider.notifier).discard();
          Navigator.of(context).pop();
        },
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Quiet top bar (collapses to 2 rows on narrow screens / large OS text scales)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                        child: LayoutBuilder(
                          builder: (context, barConstraints) {
                            final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
                            final compactBar = barConstraints.maxWidth < 400 || textScale > 1.25;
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
                                    Flexible(
                                      child: TextButton(
                                        onPressed: _pauseAndSave,
                                        style: TextButton.styleFrom(
                                          foregroundColor: tokens.mutedInk,
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          minimumSize: const Size(48, 48),
                                        ),
                                        child: Text(
                                          l10n.rosaryPauseAction,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    if (!compactBar)
                                      Expanded(child: progressBlock)
                                    else
                                      const Spacer(),
                                    IconButton(
                                      tooltip: l10n.rosaryIntentionsTitle,
                                      onPressed: () => showRosaryIntentionsSheet(context),
                                      icon: Badge(
                                        isLabelVisible: session.intentions.isNotEmpty,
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
                                if (compactBar)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                                    child: progressBlock,
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      LinearProgressIndicator(
                        value: step.stepNumber / step.totalSteps,
                        minHeight: 2,
                      ),

                      // Scrollable prayer reading area
                      Expanded(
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
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                              switchInCurve: AppTheme.sacredCurve,
                              switchOutCurve: AppTheme.sacredCurve,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(opacity: animation, child: child),
                              child: Column(
                                key: ValueKey<String>(step.id),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ChapelEyebrow(phaseLabel, accent: true),
                                  const SizedBox(height: 12),
                                  _BeadStrip(
                                    devotion: session.activeDevotion,
                                    progress: progress,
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

                      // Bottom one-handed reach controls (§7.1)
                      Container(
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
                    ],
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
  const _BeadStrip({required this.devotion, required this.progress});

  final DevotionType devotion;
  final RosaryProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);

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
                  Container(
                    width: i == current ? 12 : 10,
                    height: i == current ? 12 : 10,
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
    required this.intentions,
    required this.reduceMotion,
    required this.reflectionController,
    required this.onReflectionChanged,
    required this.onReturnSanctuary,
    required this.onPrayAgain,
  });

  final List<String> intentions;
  final bool reduceMotion;
  final TextEditingController reflectionController;
  final ValueChanged<String> onReflectionChanged;
  final VoidCallback onReturnSanctuary;
  final VoidCallback onPrayAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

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
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 480),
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
                  label: l10n.rosaryPrayAgain,
                  onPressed: onPrayAgain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
