import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/chapel_tokens.dart';

/// Thin segmented progress bar mirroring the physical structure of the active
/// devotion (opening · groups/decades · closing), replacing a generic linear
/// indicator.
class RosarySegmentedProgress extends StatelessWidget {
  const RosarySegmentedProgress({
    super.key,
    required this.segments,
    required this.currentIndex,
    this.onTap,
    this.tooltip,
  });

  final List<RosaryTrackSegment> segments;
  final int currentIndex;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();

    final tokens = ChapelTokens.of(context);
    final duration = chapelMotion(context, 260);
    final trackColor = tokens.rule.withValues(alpha: 0.55);
    final fillColor = tokens.seasonAccent;

    final bar = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        height: 3,
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                // Clamp flex so short opening/closing segments stay clearly visible.
                flex: segments[i].length.clamp(3, 14),
                child: _SegmentCapsule(
                  fraction: ((currentIndex + 1 - segments[i].startIndex) /
                          segments[i].length)
                      .clamp(0.0, 1.0),
                  duration: duration,
                  trackColor: trackColor,
                  fillColor: fillColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) {
      return ExcludeSemantics(child: bar);
    }

    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: bar,
      ),
    );
  }
}

class _SegmentCapsule extends StatelessWidget {
  const _SegmentCapsule({
    required this.fraction,
    required this.duration,
    required this.trackColor,
    required this.fillColor,
  });

  final double fraction;
  final Duration duration;
  final Color trackColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: trackColor),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: fraction),
            duration: duration,
            curve: AppTheme.sacredCurve,
            builder: (context, value, _) {
              if (value <= 0) return const SizedBox.shrink();
              return FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value.clamp(0.0, 1.0),
                child: ColoredBox(color: fillColor),
              );
            },
          ),
        ],
      ),
    );
  }
}
