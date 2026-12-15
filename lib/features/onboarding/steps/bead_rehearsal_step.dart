import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 3 — Hands-on 3-bead prayer rehearsal, live Pt/Latin toggle, pause/resume
/// demonstration, and immediate feather-light haptic boundary preview.
class BeadRehearsalStep extends ConsumerStatefulWidget {
  const BeadRehearsalStep({super.key});

  @override
  ConsumerState<BeadRehearsalStep> createState() => _BeadRehearsalStepState();
}

class _BeadRehearsalStepState extends ConsumerState<BeadRehearsalStep> {
  int _activeNode = 0;
  bool _showLatin = false;
  bool _simulatedPaused = false;

  Future<void> _selectNode(int index) async {
    if (index == _activeNode) return;
    setState(() {
      _activeNode = index;
      if (index != 2) _simulatedPaused = false;
    });
    if (ref.read(mobileUxProvider).hapticsEnabled) {
      await ref.read(mobileUxPlatformProvider).featherTick();
    }
  }

  Future<void> _advanceOrReset() async {
    final next = _activeNode < 2 ? _activeNode + 1 : 0;
    await _selectNode(next);
  }

  Future<void> _toggleHaptics(bool enabled) async {
    ref.read(mobileUxProvider.notifier).setHapticsEnabled(enabled);
    if (enabled) {
      await ref.read(mobileUxPlatformProvider).featherTick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final todayMystery = getDayContext(now).mystery;
    final firstDecade = rosaryMysteries[todayMystery]!.decades.first;
    final mobileUx = ref.watch(mobileUxProvider);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);

    final nodeBadges = [
      l10n.mobileOnboardingRehearsalNode1Badge,
      l10n.mobileOnboardingRehearsalNode2Badge,
      l10n.mobileOnboardingRehearsalNode3Badge,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mobileUx.familiarity == PrayerFamiliarity.beginner) ...[
          ChapelPanel(
            highlighted: true,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.menu_book_outlined, size: 18, color: tokens.seasonAccent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.mobileOnboardingStep3BeginnerNote,
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Interactive 3-Bead Rehearsal Panel
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tactile 3-bead cord
              _RehearsalBeadCord(
                activeNode: _activeNode,
                labels: nodeBadges,
                onSelectNode: _selectNode,
              ),
              const SizedBox(height: 18),

              // Active Rehearsal Stage Card
              AnimatedSwitcher(
                duration: chapelMotion(context, 160),
                switchInCurve: AppTheme.sacredCurve,
                switchOutCurve: AppTheme.sacredCurve,
                child: _buildNodeCard(
                  context: context,
                  l10n: l10n,
                  tokens: tokens,
                  textTheme: textTheme,
                  firstDecade: firstDecade,
                  todayMystery: todayMystery,
                  scale: scale,
                ),
              ),
              const SizedBox(height: 16),

              ChapelSecondaryButton(
                label: _activeNode < 2
                    ? l10n.mobileOnboardingRehearsalAdvance
                    : l10n.mobileOnboardingRehearsalReset,
                icon: _activeNode < 2 ? Icons.touch_app_outlined : Icons.replay,
                onPressed: _advanceOrReset,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Live Feather-Light Haptic Boundary Trial
        ChapelPanel(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.mobileHapticsLabel, style: textTheme.titleMedium),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.mobileOnboardingHapticsTrialHint,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
            ),
            value: mobileUx.hapticsEnabled,
            onChanged: _toggleHaptics,
          ),
        ),
      ],
    );
  }

  Widget _buildNodeCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required ChapelTokens tokens,
    required TextTheme textTheme,
    required DecadeMystery firstDecade,
    required MysteryType todayMystery,
    required double scale,
  }) {
    if (_activeNode == 0) {
      return GestureDetector(
        key: const ValueKey<String>('rehearsal-0'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectNode(1),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tokens.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChapelEyebrow(l10n.mobileOnboardingRehearsalNode1Badge, accent: true),
              const SizedBox(height: 8),
              Text(firstDecade.namePt, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${l10n.rosaryFruit}: ${firstDecade.fruitPt}',
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.seasonAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                firstDecade.scripturePt,
                style: textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Source Serif 4',
                  fontSize: 16 * scale,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_activeNode == 1) {
      return Container(
        key: ValueKey<String>('rehearsal-1-$_showLatin'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.rule),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChapelEyebrow(l10n.rosaryHailMaryOf(1, 10), accent: true),
            const SizedBox(height: 10),
            ChapelOptionGroup<bool>(
              options: [
                ChapelOption(
                  value: false,
                  label: l10n.mobileOnboardingRehearsalLangPt,
                ),
                ChapelOption(
                  value: true,
                  label: l10n.mobileOnboardingRehearsalLangLa,
                ),
              ],
              selected: _showLatin,
              onSelected: (useLatin) => setState(() => _showLatin = useLatin),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _selectNode(2),
              child: Text(
                _showLatin ? RosaryPrayers.hailMaryLa : RosaryPrayers.hailMaryPt,
                style: textTheme.bodyLarge?.copyWith(
                  fontFamily: 'Source Serif 4',
                  fontStyle: _showLatin ? FontStyle.italic : FontStyle.normal,
                  fontSize: 17.5 * scale,
                  height: 1.65,
                  color: tokens.ink,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: ValueKey<String>('rehearsal-2-$_simulatedPaused'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _simulatedPaused ? tokens.seasonAccent : tokens.rule,
          width: _simulatedPaused ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChapelEyebrow(
            _simulatedPaused
                ? l10n.sanctuaryResumeEyebrow
                : l10n.mobileOnboardingRehearsalNode3Badge,
            accent: true,
          ),
          const SizedBox(height: 8),
          Text(
            _simulatedPaused
                ? l10n.sanctuaryResumeTitle
                : l10n.mobileOnboardingRehearsalPauseTitle,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            _simulatedPaused
                ? '${mysteryLabel(l10n, todayMystery)} · ${l10n.sanctuaryStepProgress(12, 73)}'
                : l10n.mobileOnboardingRehearsalPauseBody,
            style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 48),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              onPressed: () => setState(() => _simulatedPaused = !_simulatedPaused),
              child: Text(
                _simulatedPaused
                    ? l10n.mobileOnboardingRehearsalSimulateResume
                    : l10n.mobileOnboardingRehearsalSimulatePause,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RehearsalBeadCord extends StatelessWidget {
  const _RehearsalBeadCord({
    required this.activeNode,
    required this.labels,
    required this.onSelectNode,
  });

  final int activeNode;
  final List<String> labels;
  final ValueChanged<int> onSelectNode;

  static const _glyphs = ['✣', '●', '✦'];

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final duration = chapelMotion(context, 180);

    return CustomPaint(
      painter: _CordLinePainter(
        cordColor: tokens.seasonAccent.withValues(alpha: 0.55),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 3; i++)
            Semantics(
              button: true,
              selected: activeNode == i,
              label: labels[i],
              child: AnimatedScale(
                scale: activeNode == i ? 1.08 : 1.0,
                duration: duration,
                curve: Curves.easeOut,
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelectNode(i),
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOut,
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: activeNode == i
                            ? tokens.oxblood
                            : i < activeNode
                                ? tokens.paperDeep
                                : tokens.paper,
                        border: Border.all(
                          color: activeNode == i
                              ? tokens.oxblood
                              : i < activeNode
                                  ? tokens.seasonAccent
                                  : tokens.rule,
                          width: activeNode == i ? 2.0 : 1.2,
                        ),
                      ),
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            _glyphs[i],
                            style: TextStyle(
                              fontSize: i == 1 ? 15 : 17,
                              fontWeight: FontWeight.w700,
                              color: activeNode == i
                                  ? const Color(0xFFFFFAF0)
                                  : i < activeNode
                                      ? tokens.seasonAccent
                                      : tokens.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CordLinePainter extends CustomPainter {
  const _CordLinePainter({required this.cordColor});

  final Color cordColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paint = Paint()
      ..color = cordColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(26, y), Offset(size.width - 26, y), paint);
  }

  @override
  bool shouldRepaint(covariant _CordLinePainter oldDelegate) =>
      oldDelegate.cordColor != cordColor;
}
