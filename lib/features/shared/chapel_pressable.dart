import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';

/// Tappable raised-paper surface with calm press feedback (`scale: 0.98` and
/// `seasonAccent` border tint over `chapelMotion(context, 120)`).
class ChapelPressable extends StatefulWidget {
  const ChapelPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.backgroundColor,
    this.restBorderColor,
    this.padding = EdgeInsets.zero,
    this.elevated = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? restBorderColor;
  final EdgeInsetsGeometry padding;
  final bool elevated;

  @override
  State<ChapelPressable> createState() => _ChapelPressableState();
}

class _ChapelPressableState extends State<ChapelPressable> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next || !mounted) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = widget.borderRadius ?? BorderRadius.circular(21.6);
    final duration = chapelMotion(context, 120);
    final restBorder = widget.restBorderColor ?? tokens.rule;
    final bg = widget.backgroundColor ?? tokens.paperRaised;

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: duration,
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(
            color: _pressed ? tokens.seasonAccent : restBorder,
            width: 1,
          ),
          boxShadow: widget.elevated
              ? [
                  BoxShadow(
                    color: (isDark ? Colors.black : const Color(0xFF211C18))
                        .withValues(alpha: isDark ? 0.34 : 0.08),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onTap,
            onHighlightChanged: _setPressed,
            onTapCancel: () => _setPressed(false),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
