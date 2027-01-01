import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';

/// Vector rendering of the canonical AM-2 doorway, crowned curved Marian
/// monogram, and Rosary decade emblem (`assets/brand/evangelizae-icon-v5.svg`,
/// EVG-001). Drawn directly on Canvas so it stays razor-sharp at any density
/// with zero external SVG parser dependencies.
class EvangelizaeMark extends StatelessWidget {
  const EvangelizaeMark({
    super.key,
    this.size = 56,
    this.withBadgeBackground = true,
    this.semanticLabel,
  });

  final double size;
  final bool withBadgeBackground;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final child = CustomPaint(
      size: Size.square(size),
      painter: _EvangelizaeMarkPainter(
        withBadgeBackground: withBadgeBackground,
        archColor: withBadgeBackground ? const Color(0xFFC3A567) : tokens.seasonAccent,
        crossColor: withBadgeBackground ? const Color(0xFFF3ECE2) : tokens.ink,
        paterColor: withBadgeBackground ? const Color(0xFF812638) : tokens.oxblood,
        knockoutColor: withBadgeBackground ? const Color(0xFF142F28) : tokens.paper,
      ),
    );
    if (semanticLabel != null) {
      return Semantics(image: true, label: semanticLabel, child: child);
    }
    return ExcludeSemantics(child: child);
  }
}

class _EvangelizaeMarkPainter extends CustomPainter {
  const _EvangelizaeMarkPainter({
    required this.withBadgeBackground,
    required this.archColor,
    required this.crossColor,
    required this.paterColor,
    required this.knockoutColor,
  });

  final bool withBadgeBackground;
  final Color archColor;
  final Color crossColor;
  final Color paterColor;
  final Color knockoutColor;

  static const List<Offset> _beads = [
    Offset(246.0, 256.0),
    Offset(270.3, 258.7),
    Offset(293.3, 266.6),
    Offset(310.7, 283.3),
    Offset(313.8, 307.1),
    Offset(297.7, 324.4),
    Offset(275.0, 333.5),
    Offset(251.9, 341.4),
    Offset(229.7, 351.5),
    Offset(212.0, 368.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 512.0;
    canvas.save();
    canvas.scale(s, s);

    if (withBadgeBackground) {
      final bgPaint = Paint()..color = const Color(0xFF142F28);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 512, 512), const Radius.circular(92)),
        bgPaint,
      );
    }

    Paint stroke(
      Color color,
      double width, {
      StrokeCap cap = StrokeCap.round,
      StrokeJoin join = StrokeJoin.round,
    }) =>
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = cap
          ..strokeJoin = join;

    // Double-ruled Gothic chapel portal & grounded threshold
    final outerArch = Path()
      ..moveTo(124, 410)
      ..lineTo(124, 218)
      ..cubicTo(124, 150, 174, 104, 256, 78)
      ..cubicTo(338, 104, 388, 150, 388, 218)
      ..lineTo(388, 410);
    canvas.drawPath(outerArch, stroke(archColor, 14, cap: StrokeCap.butt, join: StrokeJoin.miter));

    final innerArch = Path()
      ..moveTo(144, 410)
      ..lineTo(144, 220)
      ..cubicTo(144, 162, 186, 122, 256, 100)
      ..cubicTo(326, 122, 368, 162, 368, 220)
      ..lineTo(368, 410);
    canvas.drawPath(innerArch, stroke(archColor, 4.5, cap: StrokeCap.butt, join: StrokeJoin.miter));

    final archFill = Paint()..color = archColor;
    canvas.drawRect(const Rect.fromLTWH(108, 408, 296, 6), archFill);
    canvas.drawRect(const Rect.fromLTWH(102, 418, 308, 4.5), archFill);

    // Symmetrical upper spandrel flourishes
    final spandrelL = Path()
      ..moveTo(118, 142)
      ..cubicTo(118, 118, 128, 100, 152, 96)
      ..cubicTo(138, 106, 130, 122, 130, 142)
      ..close()
      ..moveTo(126, 112)
      ..cubicTo(122, 98, 124, 88, 136, 84)
      ..cubicTo(138, 94, 134, 104, 126, 112)
      ..close();
    final spandrelR = Path()
      ..moveTo(394, 142)
      ..cubicTo(394, 118, 384, 100, 360, 96)
      ..cubicTo(374, 106, 382, 122, 382, 142)
      ..close()
      ..moveTo(386, 112)
      ..cubicTo(390, 98, 388, 88, 376, 84)
      ..cubicTo(374, 94, 378, 104, 386, 112)
      ..close();
    canvas.drawPath(spandrelL, archFill);
    canvas.drawPath(spandrelR, archFill);

    // 3-fleuron Marian crown
    final crown = Path()
      ..moveTo(234, 154)
      ..lineTo(230, 138)
      ..quadraticBezierTo(242, 146, 250, 143)
      ..lineTo(256, 130)
      ..lineTo(262, 143)
      ..quadraticBezierTo(270, 146, 282, 138)
      ..lineTo(278, 154)
      ..close();
    canvas.drawPath(crown, archFill);
    canvas.drawCircle(const Offset(256, 127), 3.4, archFill);
    canvas.drawCircle(const Offset(229, 136), 2.7, archFill);
    canvas.drawCircle(const Offset(283, 136), 2.7, archFill);

    // Rosary cord & 10 decade beads hanging from monogram
    final cord = Path()
      ..moveTo(256, 238)
      ..lineTo(246, 256)
      ..cubicTo(294, 258, 318, 276, 314, 306)
      ..cubicTo(310, 336, 232, 334, 212, 368)
      ..lineTo(206, 392);
    canvas.drawPath(cord, stroke(archColor, 4.5));

    final beadPaint = Paint()..color = crossColor;
    for (final center in _beads) {
      canvas.drawCircle(center, 8.2, beadPaint);
    }

    // Curved vestment AM monogram
    final uncialM = Path()
      ..moveTo(212, 235)
      ..cubicTo(210, 198, 228, 188, 242, 193)
      ..cubicTo(252, 197, 256, 208, 256, 235)
      ..cubicTo(256, 208, 260, 197, 270, 193)
      ..cubicTo(284, 188, 302, 198, 300, 235);
    canvas.drawPath(uncialM, stroke(crossColor, 9.5));

    final serifs = Path()
      ..moveTo(206, 235)
      ..lineTo(218, 235)
      ..moveTo(250, 235)
      ..lineTo(262, 235)
      ..moveTo(294, 235)
      ..lineTo(306, 235);
    canvas.drawPath(serifs, stroke(crossColor, 5.5));

    final archA = Path()
      ..moveTo(231, 235)
      ..cubicTo(235, 204, 242, 163, 256, 163)
      ..cubicTo(270, 163, 277, 204, 281, 235);
    canvas.drawPath(archA, stroke(knockoutColor, 17.5));
    canvas.drawPath(archA, stroke(crossColor, 9.5));

    final barA = Path()
      ..moveTo(234, 209)
      ..cubicTo(244, 201, 268, 214, 278, 204);
    canvas.drawPath(barA, stroke(knockoutColor, 11.0));
    canvas.drawPath(barA, stroke(archColor, 5.5));

    // Oxblood Pater bead & pendant cross
    canvas.drawCircle(const Offset(206, 392), 13.5, Paint()..color = paterColor);
    canvas.drawLine(const Offset(206, 406), const Offset(206, 418), stroke(archColor, 5));

    final pendant = Path()
      ..moveTo(206, 416)
      ..lineTo(206, 454)
      ..moveTo(191, 431)
      ..lineTo(221, 431);
    canvas.drawPath(pendant, stroke(archColor, 11.5));
    canvas.drawPath(pendant, stroke(crossColor, 5.8));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EvangelizaeMarkPainter oldDelegate) =>
      oldDelegate.withBadgeBackground != withBadgeBackground ||
      oldDelegate.archColor != archColor ||
      oldDelegate.crossColor != crossColor ||
      oldDelegate.paterColor != paterColor ||
      oldDelegate.knockoutColor != knockoutColor;
}

/// Restrained hairline section rule centered around a subtle brass/season
/// crosslet (`✣`). Never animates (`MOBILE_PORT_GUIDE.md` §6.3).
class ChapelRuleOrnament extends StatelessWidget {
  const ChapelRuleOrnament({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: tokens.rule)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '✣',
              style: TextStyle(
                fontSize: 13,
                height: 1,
                color: tokens.seasonAccent.withValues(alpha: 0.85),
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: tokens.rule)),
        ],
      ),
    );
  }
}
