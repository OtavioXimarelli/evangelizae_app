import 'package:material_ui/material_ui.dart';

/// Subtle tiled fractal/fiber grain over the app surface (MOBILE_PORT_GUIDE.md
/// §6.3: ~3.5% in light mode, ~5% in dark mode). Makes digital surfaces read
/// like matte cotton paper without interfering with pointers or semantics.
class PaperGrainOverlay extends StatelessWidget {
  const PaperGrainOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: Opacity(
                opacity: isDark ? 0.05 : 0.035,
                child: Image.asset(
                  'assets/brand/paper_grain.png',
                  repeat: ImageRepeat.repeat,
                  alignment: Alignment.topLeft,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                  errorBuilder: (context, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
