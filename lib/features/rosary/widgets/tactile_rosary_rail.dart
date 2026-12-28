import 'dart:math' as math;

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../theme/chapel_tokens.dart';

/// Persistent, interactive 3D-shaded bead rail covering every step of any
/// devotion (`RosaryBeadNode`). Remains mounted across step transitions so the
/// cord smoothly rolls through the central fingertip cradle as the user drags,
/// taps, or navigates via the Rosary Map / keyboard arrows.
class TactileRosaryRail extends StatefulWidget {
  const TactileRosaryRail({
    super.key,
    required this.nodes,
    required this.currentIndex,
    required this.onAdvance,
    required this.onBack,
    this.furthestIndex,
    this.onJumpTo,
    this.onDragProgress,
    this.semanticsLabel,
    this.onDetent,
    this.onDetentReset,
  });

  final List<RosaryBeadNode> nodes;
  final int currentIndex;
  final VoidCallback onAdvance;
  final VoidCallback onBack;

  /// Furthest step index reached so direct right-side jumps never skip
  /// unprayed steps unintentionally.
  final int? furthestIndex;

  /// Direct navigation when the user taps a specific bead on the left (or an
  /// already-reached bead on the right).
  final ValueChanged<int>? onJumpTo;

  /// Normalized live drag progress (`-1.0..1.0`) for card parallax coupling.
  final ValueChanged<double>? onDragProgress;

  final String? semanticsLabel;

  /// Fired once when a drag crosses the commit detent in **either** direction
  /// (forward or backward) so haptic feedback matches the physical click.
  final VoidCallback? onDetent;

  /// Fired when a drag that crossed the detent settles back without committing.
  final VoidCallback? onDetentReset;

  @override
  State<TactileRosaryRail> createState() => _TactileRosaryRailState();
}

class _TactileRosaryRailState extends State<TactileRosaryRail>
    with SingleTickerProviderStateMixin {
  static const double _beadSpacing = 50.0;
  static const double _railHeight = 76.0;
  static const double _detentThreshold = 0.30;
  static const double _maxSingleDrag = 1.15;

  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;
  double _dragOffsetBeads = 0.0;
  bool _isDragging = false;
  int _detentState = 0; // -1 backward armed, 0 neutral, 1 forward armed
  int? _pressedBeadIndex;

  double get _currentVisualIndex {
    final eased = AppTheme.sacredCurve.transform(_controller.value);
    final base = _fromIndex + (_toIndex - _fromIndex) * eased;
    return base + _dragOffsetBeads;
  }

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex.toDouble();
    _toIndex = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(TactileRosaryRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nodes.length != widget.nodes.length) {
      _controller.stop();
      _dragOffsetBeads = 0.0;
      _isDragging = false;
      _detentState = 0;
      _pressedBeadIndex = null;
      _fromIndex = widget.currentIndex.toDouble();
      _toIndex = widget.currentIndex.toDouble();
      _controller.value = 1.0;
      return;
    }
    if (oldWidget.currentIndex != widget.currentIndex) {
      final startPos = _currentVisualIndex;
      _dragOffsetBeads = 0.0;
      _detentState = 0;
      _animateTo(widget.currentIndex.toDouble(), from: startPos, ms: 340);
    }
  }

  void _animateTo(double target, {required double from, required int ms}) {
    final duration = chapelMotion(context, ms);
    _fromIndex = from;
    _toIndex = target;
    if (duration == Duration.zero) {
      _controller.stop();
      _controller.value = 1.0;
      return;
    }
    _controller.duration = duration;
    _controller.forward(from: 0.0);
  }

  void _settleBack() {
    final hadDetent = _detentState != 0;
    final visual = _currentVisualIndex;
    _dragOffsetBeads = 0.0;
    _isDragging = false;
    _detentState = 0;
    _pressedBeadIndex = null;
    if (hadDetent) {
      widget.onDetentReset?.call();
    }
    widget.onDragProgress?.call(0.0);
    _animateTo(widget.currentIndex.toDouble(), from: visual, ms: 220);
  }

  /// Exact spatial hit-test matching `_TactileRosaryPainter`'s bead geometry
  /// so tapping any visible bead hits that exact prayer step.
  int? _hitTestBead(Offset localPosition, double width) {
    if (widget.nodes.isEmpty) return null;
    final cx = width / 2.0;
    final half = width / 2.0;
    final baseY = _railHeight - 34.0;
    final displayIndex = _currentVisualIndex;

    double yAt(double dx) {
      final t = (dx / math.max(half, 1.0)).clamp(-1.4, 1.4);
      return baseY - 20.0 * t * t;
    }

    final firstVisible = math.max(0, (displayIndex - 5.5).floor());
    final lastVisible = math.min(widget.nodes.length - 1, (displayIndex + 5.5).ceil());

    int? closestIndex;
    var closestDistance = double.infinity;
    for (var i = firstVisible; i <= lastVisible; i++) {
      final dx = (i - displayIndex) * _beadSpacing;
      final beadCenter = Offset(cx + dx, yAt(dx));
      final distance = (beadCenter - localPosition).distance;
      if (distance < closestDistance) {
        closestDistance = distance;
        closestIndex = i;
      }
    }
    return closestDistance <= 28.0 ? closestIndex : null;
  }

  void _handleDragStart(DragStartDetails details) {
    final visual = _currentVisualIndex;
    _controller.stop();
    _fromIndex = visual;
    _toIndex = visual;
    _controller.value = 1.0;
    _dragOffsetBeads = 0.0;
    _detentState = 0;
    _pressedBeadIndex = null;
    _isDragging = true;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (widget.nodes.isEmpty) return;
    final rawDelta = -details.delta.dx / _beadSpacing;
    final candidate = _fromIndex + _dragOffsetBeads + rawDelta;
    final maxIdx = (widget.nodes.length - 1).toDouble();
    final outOfBounds = candidate < 0.0 || candidate > maxIdx;
    final overSingle = (_dragOffsetBeads + rawDelta).abs() > _maxSingleDrag;
    final damping = (outOfBounds || overSingle) ? 0.28 : 1.0;

    final prevDetent = _detentState;
    double displacement = 0.0;
    setState(() {
      _dragOffsetBeads += rawDelta * damping;
      displacement = _currentVisualIndex - widget.currentIndex;
      if (displacement >= _detentThreshold) {
        _detentState = 1;
      } else if (displacement <= -_detentThreshold && widget.currentIndex > 0) {
        _detentState = -1;
      } else {
        _detentState = 0;
      }
    });

    widget.onDragProgress?.call(displacement.clamp(-1.0, 1.0));

    if (prevDetent == 0 && _detentState != 0) {
      widget.onDetent?.call();
    } else if (prevDetent != 0 && _detentState == 0) {
      widget.onDetentReset?.call();
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    final v = details.primaryVelocity ?? 0.0;
    final visual = _currentVisualIndex;
    final displacement = visual - widget.currentIndex;
    final lastIndex = widget.nodes.length - 1;
    _isDragging = false;
    _detentState = 0;
    widget.onDragProgress?.call(0.0);

    if (displacement >= _detentThreshold || v < -220.0) {
      if (widget.currentIndex >= lastIndex) {
        // On final bead: settle gently and ask to finish.
        _settleBack();
        widget.onAdvance();
      } else {
        _fromIndex = visual;
        _toIndex = visual;
        _dragOffsetBeads = 0.0;
        widget.onAdvance();
      }
      return;
    }

    if ((displacement <= -_detentThreshold || v > 220.0) && widget.currentIndex > 0) {
      _fromIndex = visual;
      _toIndex = visual;
      _dragOffsetBeads = 0.0;
      widget.onBack();
      return;
    }

    _settleBack();
  }

  void _handleTapDown(TapDownDetails details, double width) {
    if (widget.nodes.isEmpty) return;
    final hit = _hitTestBead(details.localPosition, width);
    setState(() => _pressedBeadIndex = hit);
  }

  void _handleTapUp(TapUpDetails details, double width) {
    if (widget.nodes.isEmpty) return;
    final hit = _hitTestBead(details.localPosition, width);
    setState(() => _pressedBeadIndex = null);

    if (hit != null) {
      if (hit < widget.currentIndex) {
        if (widget.onJumpTo != null) {
          widget.onJumpTo!(hit);
        } else {
          widget.onBack();
        }
        return;
      }
      if (hit == widget.currentIndex || hit == widget.currentIndex + 1) {
        widget.onAdvance();
        return;
      }
      final furthest = widget.furthestIndex ?? widget.currentIndex;
      if (hit <= furthest && widget.onJumpTo != null) {
        widget.onJumpTo!(hit);
        return;
      }
      widget.onAdvance();
      return;
    }

    // Fallback when tapping empty cord space between beads.
    if (details.localPosition.dx < width / 2.0 - 18.0 && widget.currentIndex > 0) {
      widget.onBack();
    } else {
      widget.onAdvance();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.nodes.isEmpty) return const SizedBox.shrink();

    final tokens = ChapelTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: widget.semanticsLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: () {
              if (_isDragging) setState(_settleBack);
            },
            onTapDown: (details) => _handleTapDown(details, width),
            onTapCancel: () {
              if (_pressedBeadIndex != null) setState(() => _pressedBeadIndex = null);
            },
            onTapUp: (details) => _handleTapUp(details, width),
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final visual = _currentVisualIndex;
                  final detentStrength =
                      ((visual - widget.currentIndex).abs() / _detentThreshold).clamp(0.0, 1.0);
                  return CustomPaint(
                    size: Size(width, _railHeight),
                    painter: _TactileRosaryPainter(
                      nodes: widget.nodes,
                      displayIndex: visual,
                      currentIndex: widget.currentIndex,
                      spacing: _beadSpacing,
                      detentArmed: _detentState != 0,
                      detentStrength: detentStrength,
                      pressedBeadIndex: _pressedBeadIndex,
                      prayedColor: tokens.seasonAccent,
                      onPrayedColor: tokens.onSeasonAccent,
                      activeColor: tokens.oxblood,
                      onActiveColor: tokens.onOxblood,
                      activeDeepColor: tokens.oxbloodDeep,
                      upcomingColor: tokens.paperDeep,
                      brassColor: tokens.brass,
                      brassPaleColor: tokens.brassPale,
                      paperRaisedColor: tokens.paperRaised,
                      inkColor: tokens.ink,
                      ruleColor: tokens.rule,
                      isDark: isDark,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TactileRosaryPainter extends CustomPainter {
  _TactileRosaryPainter({
    required this.nodes,
    required this.displayIndex,
    required this.currentIndex,
    required this.spacing,
    required this.detentArmed,
    required this.detentStrength,
    required this.pressedBeadIndex,
    required this.prayedColor,
    required this.onPrayedColor,
    required this.activeColor,
    required this.onActiveColor,
    required this.activeDeepColor,
    required this.upcomingColor,
    required this.brassColor,
    required this.brassPaleColor,
    required this.paperRaisedColor,
    required this.inkColor,
    required this.ruleColor,
    required this.isDark,
  });

  final List<RosaryBeadNode> nodes;
  final double displayIndex;
  final int currentIndex;
  final double spacing;
  final bool detentArmed;
  final double detentStrength;
  final int? pressedBeadIndex;
  final Color prayedColor;
  final Color onPrayedColor;
  final Color activeColor;
  final Color onActiveColor;
  final Color activeDeepColor;
  final Color upcomingColor;
  final Color brassColor;
  final Color brassPaleColor;
  final Color paperRaisedColor;
  final Color inkColor;
  final Color ruleColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;

    final cx = size.width / 2;
    final half = size.width / 2;
    final baseY = size.height - 34.0;

    // Gentle catenary curve: lowest right under the fingertip cradle.
    double yAt(double dx) {
      final t = (dx / math.max(half, 1.0)).clamp(-1.4, 1.4);
      return baseY - 20.0 * t * t;
    }

    // Approximate cord span strictly between the first and last node so the
    // cord physically starts at the crucifix and ends at the centerpiece medal.
    final minCordDx = (0 - displayIndex) * spacing - 14.0;
    final maxCordDx = ((nodes.length - 1) - displayIndex) * spacing + 14.0;
    final startX = (cx + minCordDx).clamp(0.0, size.width);
    final endX = (cx + maxCordDx).clamp(0.0, size.width);

    if (endX > startX) {
      final cord = Path()..moveTo(startX, yAt(startX - cx));
      for (var x = startX + 5.0; x < endX; x += 5.0) {
        cord.lineTo(x, yAt(x - cx));
      }
      cord.lineTo(endX, yAt(endX - cx));

      canvas.drawPath(
        cord,
        Paint()
          ..color = ruleColor.withValues(alpha: isDark ? 0.72 : 0.90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // Central fingertip cradle: warm radial aura + fine circular guide ring
    // that softly intensifies when a drag crosses the detent in either direction.
    final cradleCenter = Offset(cx, baseY);
    final haloRadius = 28.0 + (detentArmed ? 5.0 : 2.5 * detentStrength);
    final haloAlpha = (isDark ? 0.22 : 0.14) + (detentArmed ? 0.14 : 0.06 * detentStrength);
    final cradleGlowRect = Rect.fromCircle(center: cradleCenter, radius: haloRadius);
    canvas.drawCircle(
      cradleCenter,
      haloRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            activeColor.withValues(alpha: haloAlpha),
            activeColor.withValues(alpha: 0.0),
          ],
        ).createShader(cradleGlowRect),
    );
    canvas.drawCircle(
      cradleCenter,
      23.5 + (detentArmed ? 1.5 : 0.0),
      Paint()
        ..color = activeColor.withValues(
          alpha: (isDark ? 0.36 : 0.28) + (detentArmed ? 0.28 : 0.10 * detentStrength),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = detentArmed ? 1.6 : 1.15,
    );

    // Draw visible local window (~7–11 beads depending on screen width).
    final firstVisible = math.max(0, (displayIndex - 5.5).floor());
    final lastVisible = math.min(nodes.length - 1, (displayIndex + 5.5).ceil());

    for (var i = firstVisible; i <= lastVisible; i++) {
      final node = nodes[i];
      final dx = (i - displayIndex) * spacing;
      final x = cx + dx;
      if (x < -30 || x > size.width + 30) continue;

      final edge = (dx.abs() / math.max(half, 1.0)).clamp(0.0, 1.0);
      final opacity = (1.0 - 0.78 * math.pow(edge, 1.6).toDouble()).clamp(0.0, 1.0);
      if (opacity <= 0.02) continue;

      final distanceFromCenter = (i - displayIndex).abs().clamp(0.0, 1.0);
      final activeBloom = 1.0 + 0.16 * (1.0 - distanceFromCenter);
      final edgeTaper = 1.0 - 0.22 * edge;
      final isPressedBead = pressedBeadIndex == i;
      final pressScale = isPressedBead ? 0.90 : 1.0;
      final scale = edgeTaper * activeBloom * pressScale;

      final center = Offset(x, yAt(dx));
      final isActive = i == currentIndex;
      final isPrayed = i < currentIndex;

      if (isPressedBead) {
        canvas.drawCircle(
          center,
          20.0 * edgeTaper,
          Paint()..color = activeColor.withValues(alpha: isDark ? 0.24 : 0.16),
        );
      }

      final bodyColor = isActive
          ? activeColor
          : (isPrayed ? prayedColor : upcomingColor);
      final strokeColor = isActive
          ? activeDeepColor
          : (isPrayed ? prayedColor : inkColor.withValues(alpha: isDark ? 0.68 : 0.56));
      final emblemColor = isActive
          ? onActiveColor
          : (isPrayed ? onPrayedColor : inkColor);

      switch (node.shape) {
        case RosaryBeadShape.crucifix:
          _drawCrucifix(
            canvas,
            center,
            scale,
            opacity,
            bodyColor,
            strokeColor,
            emblemColor,
            isActive,
          );
        case RosaryBeadShape.centerMedal:
          _drawCenterMedal(
            canvas,
            center,
            scale,
            opacity,
            bodyColor,
            strokeColor,
            emblemColor,
            isActive,
          );
        case RosaryBeadShape.largePater:
          _drawLargePater(canvas, center, scale, opacity, bodyColor, strokeColor, dx, half);
        case RosaryBeadShape.smallAve:
          _drawSphereBead(
            canvas,
            center,
            10.5 * scale,
            opacity,
            bodyColor,
            strokeColor,
            strokeWidth: 1.35,
          );
        case RosaryBeadShape.mysteryMedallion:
          _drawMysteryMedallion(
            canvas,
            center,
            13.0 * scale,
            opacity,
            bodyColor,
            strokeColor,
            emblemColor,
            node.emblemText,
            isActive || isPrayed,
          );
        case RosaryBeadShape.chainSpacer:
          _drawChainSpacer(canvas, center, 6.5 * scale, opacity, isActive, isPrayed);
      }
    }
  }

  void _drawBeadShadow(Canvas canvas, Offset center, double radius, double opacity) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, radius * 0.72),
        width: radius * 1.55,
        height: radius * 0.52,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, (isDark ? 0.34 : 0.14) * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
  }

  void _drawSphereBead(
    Canvas canvas,
    Offset center,
    double radius,
    double opacity,
    Color bodyColor,
    Color strokeColor, {
    required double strokeWidth,
  }) {
    _drawBeadShadow(canvas, center, radius, opacity);

    final highlightColor = Color.lerp(bodyColor, const Color(0xFFFFFFFF), isDark ? 0.28 : 0.42)!;
    final shadowTint = Color.lerp(bodyColor, const Color(0xFF000000), isDark ? 0.34 : 0.20)!;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.38),
          radius: 0.95,
          colors: [
            highlightColor.withValues(alpha: opacity),
            bodyColor.withValues(alpha: opacity),
            shadowTint.withValues(alpha: opacity),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(rect),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = strokeColor.withValues(alpha: strokeColor.a * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Delicate matte specular pinpoint.
    canvas.drawCircle(
      center.translate(-radius * 0.32, -radius * 0.34),
      radius * 0.20,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: (isDark ? 0.28 : 0.44) * opacity),
    );
  }

  void _drawLargePater(
    Canvas canvas,
    Offset center,
    double scale,
    double opacity,
    Color bodyColor,
    Color strokeColor,
    double dx,
    double half,
  ) {
    final radius = 14.5 * scale;
    final t = (dx / math.max(half, 1.0)).clamp(-1.4, 1.4);
    final slope = -40.0 * t / math.max(half, 1.0);
    final angle = math.atan(slope);
    final dir = Offset(math.cos(angle), math.sin(angle));

    // Delicate brass bead-caps flanking the Pater bead along the cord tangent.
    final capPaint = Paint()
      ..color = brassColor.withValues(alpha: opacity * 0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center - dir * (radius + 3.2 * scale), 2.3 * scale, capPaint);
    canvas.drawCircle(center + dir * (radius + 3.2 * scale), 2.3 * scale, capPaint);

    _drawSphereBead(
      canvas,
      center,
      radius,
      opacity,
      bodyColor,
      strokeColor,
      strokeWidth: 1.7,
    );
  }

  void _drawChainSpacer(
    Canvas canvas,
    Offset center,
    double radius,
    double opacity,
    bool isActive,
    bool isPrayed,
  ) {
    final fill = isActive
        ? activeColor
        : (isPrayed ? prayedColor : brassPaleColor);
    final rim = isActive ? activeDeepColor : brassColor;

    // Fine flanking chain rings.
    final ringPaint = Paint()
      ..color = brassColor.withValues(alpha: opacity * 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    canvas.drawCircle(center.translate(-radius - 4.0, 0), 2.2, ringPaint);
    canvas.drawCircle(center.translate(radius + 4.0, 0), 2.2, ringPaint);

    _drawSphereBead(
      canvas,
      center,
      radius,
      opacity,
      fill,
      rim,
      strokeWidth: 1.35,
    );
  }

  void _drawMysteryMedallion(
    Canvas canvas,
    Offset center,
    double radius,
    double opacity,
    Color bodyColor,
    Color strokeColor,
    Color emblemColor,
    String? emblemText,
    bool filledTone,
  ) {
    _drawBeadShadow(canvas, center, radius, opacity);

    final fill = filledTone ? bodyColor : paperRaisedColor;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final highlight = Color.lerp(fill, const Color(0xFFFFFFFF), 0.25)!;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            highlight.withValues(alpha: opacity),
            fill.withValues(alpha: opacity),
          ],
        ).createShader(rect),
    );

    // Outer brass/active ring + fine inner engraved ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = (filledTone ? strokeColor : brassColor).withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      center,
      radius - 2.6,
      Paint()
        ..color = (filledTone ? emblemColor : brassColor)
            .withValues(alpha: (filledTone ? 0.50 : 0.48) * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    if (emblemText != null && emblemText.isNotEmpty) {
      final textColor = filledTone
          ? emblemColor.withValues(alpha: opacity)
          : inkColor.withValues(alpha: 0.90 * opacity);
      final tp = TextPainter(
        text: TextSpan(
          text: emblemText,
          style: TextStyle(
            fontFamily: 'Source Serif 4',
            fontSize: radius * 0.88,
            fontWeight: FontWeight.w700,
            color: textColor,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
      );
    }
  }

  void _drawCrucifix(
    Canvas canvas,
    Offset center,
    double scale,
    double opacity,
    Color bodyColor,
    Color strokeColor,
    Color emblemColor,
    bool isActive,
  ) {
    final vHalf = 17.5 * scale;
    final hHalf = 12.0 * scale;
    final crossBarY = center.dy - 4.0 * scale;

    _drawBeadShadow(canvas, center.translate(0, 6.0 * scale), 12.0 * scale, opacity);

    // Subtle halo behind active crucifix.
    if (isActive) {
      canvas.drawCircle(
        center,
        19.0 * scale,
        Paint()
          ..color = activeColor.withValues(alpha: 0.16 * opacity)
          ..style = PaintingStyle.fill,
      );
    }

    // Outer chapel cross.
    final outer = Paint()
      ..color = bodyColor.withValues(alpha: opacity)
      ..strokeWidth = 6.2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(center.dx, center.dy - vHalf)
      ..lineTo(center.dx, center.dy + vHalf)
      ..moveTo(center.dx - hHalf, crossBarY)
      ..lineTo(center.dx + hHalf, crossBarY);
    canvas.drawPath(path, outer);

    // Contrast-safe inner inlay echoing EvangelizaeMark.
    final inlay = Paint()
      ..color = (isActive ? emblemColor : brassColor)
          .withValues(alpha: (isActive ? 0.85 : 0.72) * opacity)
      ..strokeWidth = 1.9 * scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final innerPath = Path()
      ..moveTo(center.dx, center.dy - vHalf + 3.0 * scale)
      ..lineTo(center.dx, center.dy + vHalf - 3.0 * scale)
      ..moveTo(center.dx - hHalf + 2.8 * scale, crossBarY)
      ..lineTo(center.dx + hHalf - 2.8 * scale, crossBarY);
    canvas.drawPath(innerPath, inlay);

    // Subtle contour edge for clarity when unprayed on light paper.
    if (!isActive) {
      canvas.drawCircle(
        Offset(center.dx, crossBarY),
        2.0 * scale,
        Paint()..color = strokeColor.withValues(alpha: 0.45 * opacity),
      );
    }
  }

  void _drawCenterMedal(
    Canvas canvas,
    Offset center,
    double scale,
    double opacity,
    Color bodyColor,
    Color strokeColor,
    Color emblemColor,
    bool isActive,
  ) {
    final w = 13.0 * scale;
    final h = 16.5 * scale;
    _drawBeadShadow(canvas, center.translate(0, 3.0 * scale), 12.0 * scale, opacity);

    // Pointed chapel-arch medallion silhouette echoing EvangelizaeMark.
    Path buildArchPath(double inset) {
      final iw = w - inset;
      final ih = h - inset;
      return Path()
        ..moveTo(center.dx - iw, center.dy + ih * 0.42)
        ..lineTo(center.dx - iw, center.dy - ih * 0.08)
        ..cubicTo(
          center.dx - iw,
          center.dy - ih * 0.62,
          center.dx - iw * 0.45,
          center.dy - ih * 0.92,
          center.dx,
          center.dy - ih,
        )
        ..cubicTo(
          center.dx + iw * 0.45,
          center.dy - ih * 0.92,
          center.dx + iw,
          center.dy - ih * 0.62,
          center.dx + iw,
          center.dy - ih * 0.08,
        )
        ..lineTo(center.dx + iw, center.dy + ih * 0.42)
        ..quadraticBezierTo(center.dx, center.dy + ih * 0.96, center.dx - iw, center.dy + ih * 0.42)
        ..close();
    }

    final outerPath = buildArchPath(0);
    final fill = isActive ? activeColor : Color.lerp(bodyColor, brassPaleColor, 0.25)!;
    canvas.drawPath(outerPath, Paint()..color = fill.withValues(alpha: opacity));
    canvas.drawPath(
      outerPath,
      Paint()
        ..color = (isActive ? activeDeepColor : strokeColor).withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      buildArchPath(2.8 * scale),
      Paint()
        ..color = (isActive ? emblemColor : brassColor)
            .withValues(alpha: (isActive ? 0.72 : 0.58) * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95,
    );
  }

  @override
  bool shouldRepaint(_TactileRosaryPainter old) =>
      old.displayIndex != displayIndex ||
      old.currentIndex != currentIndex ||
      old.nodes.length != nodes.length ||
      old.detentArmed != detentArmed ||
      old.detentStrength != detentStrength ||
      old.pressedBeadIndex != pressedBeadIndex ||
      old.prayedColor != prayedColor ||
      old.onPrayedColor != onPrayedColor ||
      old.activeColor != activeColor ||
      old.onActiveColor != onActiveColor ||
      old.upcomingColor != upcomingColor ||
      old.inkColor != inkColor ||
      old.ruleColor != ruleColor ||
      old.isDark != isDark;
}
