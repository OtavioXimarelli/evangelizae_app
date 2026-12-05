import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';

/// Vector rendering of the canonical doorway-and-decade emblem from
/// `assets/brand/evangelizae-icon-v5.svg` (`MOBILE_PORT_GUIDE.md` §6.6).
/// Drawn directly on Canvas so it stays razor-sharp at any density with
/// zero external SVG parser dependencies.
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
        archColor: withBadgeBackground ? const Color(0xFFC5A15A) : tokens.seasonAccent,
        crossColor: withBadgeBackground ? const Color(0xFFF4EFE6) : tokens.ink,
        paterColor: withBadgeBackground ? const Color(0xFF7A2E35) : tokens.oxblood,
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
  });

  final bool withBadgeBackground;
  final Color archColor;
  final Color crossColor;
  final Color paterColor;

  static const List<Offset> _beads = [
    Offset(218, 371),
    Offset(247, 354),
    Offset(279, 346),
    Offset(307, 334),
    Offset(320, 311),
    Offset(309, 289),
    Offset(283, 281),
    Offset(259, 276),
    Offset(247, 260),
    Offset(248, 242),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 512.0;
    canvas.save();
    canvas.scale(s, s);

    if (withBadgeBackground) {
      final bgPaint = Paint()..color = const Color(0xFF142F29);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 512, 512), const Radius.circular(92)),
        bgPaint,
      );
    }

    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Pointed chapel doorway arch
    final arch = Path()
      ..moveTo(126, 371)
      ..lineTo(126, 225)
      ..cubicTo(126, 160, 174, 111, 256, 83)
      ..cubicTo(338, 111, 386, 160, 386, 225)
      ..lineTo(386, 371);
    canvas.drawPath(arch, stroke(archColor, 18));

    // Winding decade cord
    final cord = Path()
      ..moveTo(212, 395)
      ..cubicTo(215, 364, 251, 351, 286, 345)
      ..cubicTo(317, 339, 329, 319, 316, 299)
      ..cubicTo(300, 275, 262, 286, 249, 267)
      ..cubicTo(244, 260, 244, 251, 248, 242);
    canvas.drawPath(cord, stroke(archColor, 7));

    // 10 decade beads
    final beadPaint = Paint()..color = crossColor;
    for (final center in _beads) {
      canvas.drawCircle(center, 10, beadPaint);
    }

    // Pater bead + pendant link
    canvas.drawCircle(const Offset(212, 395), 14, Paint()..color = paterColor);
    canvas.drawLine(const Offset(212, 409), const Offset(212, 420), stroke(archColor, 6));

    // Pendant Rosary cross (brass outline + ivory core)
    final pendant = Path()
      ..moveTo(212, 420)
      ..lineTo(212, 456)
      ..moveTo(198, 435)
      ..lineTo(226, 435);
    canvas.drawPath(pendant, stroke(archColor, 12));
    canvas.drawPath(pendant, stroke(crossColor, 7));

    // Central sanctuary cross inside the doorway
    final mainCross = Path()
      ..moveTo(256, 139)
      ..lineTo(256, 239)
      ..moveTo(221, 171)
      ..lineTo(291, 171);
    canvas.drawPath(mainCross, stroke(crossColor, 28));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EvangelizaeMarkPainter oldDelegate) =>
      oldDelegate.withBadgeBackground != withBadgeBackground ||
      oldDelegate.archColor != archColor ||
      oldDelegate.crossColor != crossColor ||
      oldDelegate.paterColor != paterColor;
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
