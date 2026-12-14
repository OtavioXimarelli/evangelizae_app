import 'package:material_ui/material_ui.dart';

/// Custom-drawn sacred vector navigation icons matching the Modern Chapel
/// geometry and stroke weight of `sacred_ornament.dart`.
///
/// Wrapped in [ExcludeSemantics] because the parent [NavigationDestination]
/// owns the single accessible label for each tab.
class ChapelArchIcon extends StatelessWidget {
  const ChapelArchIcon({
    super.key,
    required this.selected,
    this.size = 24,
    this.color,
  });

  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ChapelArchPainter(color: resolvedColor, selected: selected),
      ),
    );
  }
}

class ChapelRosaryIcon extends StatelessWidget {
  const ChapelRosaryIcon({
    super.key,
    required this.selected,
    this.size = 24,
    this.color,
  });

  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ChapelRosaryPainter(color: resolvedColor, selected: selected),
      ),
    );
  }
}

class ChapelCodexIcon extends StatelessWidget {
  const ChapelCodexIcon({
    super.key,
    required this.selected,
    this.size = 24,
    this.color,
  });

  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ChapelCodexPainter(color: resolvedColor, selected: selected),
      ),
    );
  }
}

class ChapelSlidersIcon extends StatelessWidget {
  const ChapelSlidersIcon({
    super.key,
    required this.selected,
    this.size = 24,
    this.color,
  });

  final bool selected;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ChapelSlidersPainter(color: resolvedColor, selected: selected),
      ),
    );
  }
}

Paint _strokePaint(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class _ChapelArchPainter extends CustomPainter {
  const _ChapelArchPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final arch = Path()
      ..moveTo(5.5, 20.5)
      ..lineTo(5.5, 11.2)
      ..cubicTo(5.5, 7.6, 8.1, 4.9, 12.0, 3.3)
      ..cubicTo(15.9, 4.9, 18.5, 7.6, 18.5, 11.2)
      ..lineTo(18.5, 20.5)
      ..close();

    if (selected) {
      canvas.drawPath(
        arch,
        Paint()..color = color.withValues(alpha: 0.16),
      );
    }
    canvas.drawPath(arch, _strokePaint(color, selected ? 1.85 : 1.55));

    // Interior sanctuary cross
    final cross = Path()
      ..moveTo(12.0, 8.2)
      ..lineTo(12.0, 16.0)
      ..moveTo(9.2, 11.0)
      ..lineTo(14.8, 11.0);
    canvas.drawPath(cross, _strokePaint(color, selected ? 1.9 : 1.55));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChapelArchPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}

class _ChapelRosaryPainter extends CustomPainter {
  const _ChapelRosaryPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    // Bead loop
    final loopCenter = const Offset(12.0, 9.8);
    const radius = 5.9;
    canvas.drawCircle(
      loopCenter,
      radius,
      _strokePaint(color.withValues(alpha: 0.55), 1.25),
    );

    // 8 evenly spaced beads on the loop
    final beadFill = Paint()..color = color;
    const angles = [
      -1.5708,
      -0.7854,
      0.0,
      0.7854,
      2.3562,
      3.1416,
      3.9270,
    ];
    for (final a in angles) {
      final pt = Offset(
        loopCenter.dx + radius * _cosApprox(a),
        loopCenter.dy + radius * _sinApprox(a),
      );
      canvas.drawCircle(pt, selected ? 1.35 : 1.15, beadFill);
    }

    // Pater bead at bottom of loop + stem
    canvas.drawCircle(const Offset(12.0, 15.8), selected ? 1.7 : 1.45, beadFill);
    canvas.drawLine(
      const Offset(12.0, 15.8),
      const Offset(12.0, 21.3),
      _strokePaint(color, selected ? 1.85 : 1.55),
    );
    canvas.drawLine(
      const Offset(9.7, 19.1),
      const Offset(14.3, 19.1),
      _strokePaint(color, selected ? 1.85 : 1.55),
    );

    canvas.restore();
  }

  double _cosApprox(double rad) => switch (rad) {
        -1.5708 => 0.0,
        -0.7854 => 0.7071,
        0.0 => 1.0,
        0.7854 => 0.7071,
        2.3562 => -0.7071,
        3.1416 => -1.0,
        _ => -0.7071,
      };

  double _sinApprox(double rad) => switch (rad) {
        -1.5708 => -1.0,
        -0.7854 => -0.7071,
        0.0 => 0.0,
        0.7854 => 0.7071,
        2.3562 => 0.7071,
        3.1416 => 0.0,
        _ => -0.7071,
      };

  @override
  bool shouldRepaint(covariant _ChapelRosaryPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}

class _ChapelCodexPainter extends CustomPainter {
  const _ChapelCodexPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final pages = Path()
      ..moveTo(12.0, 6.4)
      ..cubicTo(9.8, 5.2, 6.8, 5.1, 3.8, 6.0)
      ..lineTo(3.8, 18.2)
      ..cubicTo(6.8, 17.4, 9.8, 17.6, 12.0, 18.9)
      ..cubicTo(14.2, 17.6, 17.2, 17.4, 20.2, 18.2)
      ..lineTo(20.2, 6.0)
      ..cubicTo(17.2, 5.1, 14.2, 5.2, 12.0, 6.4)
      ..close();

    if (selected) {
      canvas.drawPath(pages, Paint()..color = color.withValues(alpha: 0.14));
    }
    canvas.drawPath(pages, _strokePaint(color, selected ? 1.85 : 1.55));
    canvas.drawLine(
      const Offset(12.0, 6.4),
      const Offset(12.0, 18.9),
      _strokePaint(color, selected ? 1.7 : 1.4),
    );
    // Bookmark ribbon on right page
    final ribbon = Path()
      ..moveTo(15.6, 5.5)
      ..lineTo(15.6, 13.0)
      ..lineTo(16.8, 11.8)
      ..lineTo(18.0, 13.0)
      ..lineTo(18.0, 5.6);
    canvas.drawPath(ribbon, _strokePaint(color, 1.35));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChapelCodexPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}

class _ChapelSlidersPainter extends CustomPainter {
  const _ChapelSlidersPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s, s);

    final stroke = _strokePaint(color, selected ? 1.85 : 1.55);
    // Top rule + stop
    canvas.drawLine(const Offset(4.0, 7.0), const Offset(8.5, 7.0), stroke);
    canvas.drawLine(const Offset(12.5, 7.0), const Offset(20.0, 7.0), stroke);
    // Middle rule + stop
    canvas.drawLine(const Offset(4.0, 12.0), const Offset(13.5, 12.0), stroke);
    canvas.drawLine(const Offset(17.5, 12.0), const Offset(20.0, 12.0), stroke);
    // Bottom rule + stop
    canvas.drawLine(const Offset(4.0, 17.0), const Offset(7.0, 17.0), stroke);
    canvas.drawLine(const Offset(11.0, 17.0), const Offset(20.0, 17.0), stroke);

    final fillOrStroke = selected
        ? (Paint()..color = color)
        : _strokePaint(color, 1.55);
    canvas.drawCircle(const Offset(10.5, 7.0), 2.0, fillOrStroke);
    canvas.drawCircle(const Offset(15.5, 12.0), 2.0, fillOrStroke);
    canvas.drawCircle(const Offset(9.0, 17.0), 2.0, fillOrStroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChapelSlidersPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.selected != selected;
}
