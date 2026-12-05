import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';

/// Signature "modern chapel" primary pill button (MOBILE_PORT_GUIDE.md §6.1 &
/// §6.3):
/// - Full pill (`StadiumBorder`), minimum height `54dp` (`3.35rem`).
/// - Keeps light oxblood (`#812638`) in both light and dark themes on purpose.
/// - Tactile depth: hard `0 5px 0` offset shadow (`#5F1726`) that physically
///   collapses (`translateY(5dp)`) on press — a reverent press, never a glow.
class ChapelPrimaryButton extends StatefulWidget {
  const ChapelPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  State<ChapelPrimaryButton> createState() => _ChapelPrimaryButtonState();
}

class _ChapelPrimaryButtonState extends State<ChapelPrimaryButton> {
  static const double _ledgeDepth = 5.0;
  static const double _minHeight = 54.0;
  static const Color _primaryFill = Color(0xFF812638);
  static const Color _primaryLedge = Color(0xFF5F1726);
  static const Color _destructiveFill = Color(0xFF8D3037);
  static const Color _destructiveLedge = Color(0xFF5D1B20);
  static const Color _ivoryLabel = Color(0xFFFFFAF0);

  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  void _handleInvoke() {
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 120);

    final fillColor = !_enabled
        ? tokens.paperDeep
        : widget.destructive
            ? _destructiveFill
            : _primaryFill;
    final ledgeColor = widget.destructive ? _destructiveLedge : _primaryLedge;
    final fgColor = _enabled ? _ivoryLabel : tokens.mutedInk;

    final activePress = _enabled && _pressed;
    final currentLedge = !_enabled ? 0.0 : (activePress ? 0.0 : _ledgeDepth);
    final yOffset = !_enabled ? 0.0 : (activePress ? _ledgeDepth : 0.0);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleInvoke();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTap: _enabled ? _handleInvoke : null,
          child: Padding(
            padding: const EdgeInsets.only(bottom: _ledgeDepth),
            child: AnimatedContainer(
              duration: duration,
              curve: AppTheme.sacredCurve,
              transform: Matrix4.translationValues(0, yOffset, 0),
              constraints: const BoxConstraints(minHeight: _minHeight, minWidth: 64),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: ShapeDecoration(
                color: fillColor,
                shape: StadiumBorder(
                  side: _focused
                      ? BorderSide(color: tokens.seasonAccent, width: 2)
                      : BorderSide.none,
                ),
                shadows: currentLedge > 0
                    ? [
                        BoxShadow(
                          color: ledgeColor,
                          offset: Offset(0, currentLedge),
                          blurRadius: 0,
                        ),
                      ]
                    : const [],
              ),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 19, color: fgColor),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Source Sans 3',
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          height: 1.2,
                          color: fgColor,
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
    );
  }
}

/// Secondary pill button (`54dp` min height, subtle hairline rule, raised
/// paper surface) paired with [ChapelPrimaryButton].
class ChapelSecondaryButton extends StatelessWidget {
  const ChapelSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final fg = destructive ? tokens.danger : tokens.ink;
    final border = destructive ? tokens.danger.withValues(alpha: 0.55) : tokens.rule;

    final style = OutlinedButton.styleFrom(
      foregroundColor: fg,
      backgroundColor: tokens.paperRaised,
      minimumSize: const Size(64, 54),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      shape: const StadiumBorder(),
      side: BorderSide(color: onPressed != null ? border : tokens.rule.withValues(alpha: 0.5)),
      textStyle: const TextStyle(
        fontFamily: 'Source Sans 3',
        fontWeight: FontWeight.w700,
        fontSize: 15.5,
        height: 1.2,
      ),
    );

    if (icon != null) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: style,
      child: Text(label),
    );
  }
}
