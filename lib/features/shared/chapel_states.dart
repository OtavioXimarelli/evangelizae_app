import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';
import 'chapel_page_scaffold.dart';

enum _ChapelSkeletonMode { standard, liturgy, gospelPreview }

/// Paper-toned loading skeleton (`paperDeep` ↔ `paperRaised`) that becomes
/// completely static when OS reduce-motion (`MediaQuery.disableAnimationsOf`)
/// is enabled.
class ChapelSkeleton extends StatefulWidget {
  const ChapelSkeleton({
    super.key,
    this.lines = 3,
    this.semanticLabel,
    this.showHeader = true,
  }) : _mode = _ChapelSkeletonMode.standard;

  const ChapelSkeleton.liturgy({
    super.key,
    this.semanticLabel,
  })  : lines = 4,
        showHeader = true,
        _mode = _ChapelSkeletonMode.liturgy;

  const ChapelSkeleton.gospelPreview({
    super.key,
    this.semanticLabel,
  })  : lines = 3,
        showHeader = false,
        _mode = _ChapelSkeletonMode.gospelPreview;

  final int lines;
  final String? semanticLabel;
  final bool showHeader;
  final _ChapelSkeletonMode _mode;

  @override
  State<ChapelSkeleton> createState() => _ChapelSkeletonState();
}

class _ChapelSkeletonState extends State<ChapelSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    Widget buildBody(Color fillColor) {
      switch (widget._mode) {
        case _ChapelSkeletonMode.liturgy:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChapelPanel(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonBar(widthFactor: 0.34, height: 12, color: fillColor),
                    const SizedBox(height: 12),
                    _SkeletonBar(widthFactor: 0.85, height: 24, color: fillColor),
                    const SizedBox(height: 8),
                    _SkeletonBar(widthFactor: 0.56, height: 16, color: fillColor),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < 2; i++) ...[
                ChapelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBar(widthFactor: 0.38, height: 12, color: fillColor),
                      const SizedBox(height: 12),
                      _SkeletonBar(widthFactor: 0.70, height: 18, color: fillColor),
                      const SizedBox(height: 14),
                      _SkeletonBar(widthFactor: 1.0, height: 14, color: fillColor),
                      const SizedBox(height: 8),
                      _SkeletonBar(widthFactor: 0.94, height: 14, color: fillColor),
                      const SizedBox(height: 8),
                      _SkeletonBar(widthFactor: 0.68, height: 14, color: fillColor),
                    ],
                  ),
                ),
                if (i == 0) const SizedBox(height: 16),
              ],
            ],
          );
        case _ChapelSkeletonMode.gospelPreview:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SkeletonBar(widthFactor: 0.62, height: 15, color: fillColor),
              const SizedBox(height: 6),
              _SkeletonBar(widthFactor: 0.44, height: 12, color: fillColor),
              const SizedBox(height: 12),
              _SkeletonBar(widthFactor: 1.0, height: 14, color: fillColor),
              const SizedBox(height: 6),
              _SkeletonBar(widthFactor: 0.92, height: 14, color: fillColor),
              const SizedBox(height: 6),
              _SkeletonBar(widthFactor: 0.72, height: 14, color: fillColor),
            ],
          );
        case _ChapelSkeletonMode.standard:
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showHeader) ...[
                _SkeletonBar(widthFactor: 0.45, height: 16, color: fillColor),
                const SizedBox(height: 12),
              ],
              for (var i = 0; i < widget.lines; i++) ...[
                _SkeletonBar(
                  widthFactor: i == widget.lines - 1 ? 0.68 : 1.0,
                  height: 14,
                  color: fillColor,
                ),
                if (i < widget.lines - 1) const SizedBox(height: 8),
              ],
            ],
          );
      }
    }

    final Widget visual = disableAnimations
        ? buildBody(tokens.paperDeep)
        : AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final fill = Color.lerp(
                tokens.paperDeep,
                tokens.paperRaised,
                Curves.easeInOut.transform(_controller.value) * 0.65,
              )!;
              return buildBody(fill);
            },
          );

    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: ExcludeSemantics(child: visual),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    required this.widthFactor,
    required this.height,
    required this.color,
  });

  final double widthFactor;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// Shared calm empty state with a decorative ornament, serif title, muted
/// explanation, and an optional CTA button.
class ChapelEmptyState extends StatelessWidget {
  const ChapelEmptyState({
    super.key,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.compact = false,
    this.ornament,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final bool compact;
  final Widget? ornament;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ornament ??
            (compact
                ? const ChapelRuleOrnament()
                : const EvangelizaeMark(size: 40, withBadgeBackground: false)),
        SizedBox(height: compact ? 12 : 16),
        Text(
          title,
          style: (compact ? textTheme.titleMedium : textTheme.titleLarge)?.copyWith(
            fontFamily: 'Source Serif 4',
            fontWeight: FontWeight.w600,
            color: tokens.ink,
          ),
        ),
        SizedBox(height: compact ? 6 : 8),
        Text(
          body,
          style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
        ),
        if (actionLabel != null && onAction != null) ...[
          SizedBox(height: compact ? 14 : 18),
          ChapelSecondaryButton(
            label: actionLabel!,
            icon: actionIcon,
            onPressed: onAction,
          ),
        ],
      ],
    );
  }
}

/// Shared calm error state with a retry button and an optional secondary
/// offline fallback panel (such as opening the Rosary).
class ChapelErrorState extends StatelessWidget {
  const ChapelErrorState({
    super.key,
    required this.title,
    required this.body,
    this.retryLabel,
    this.onRetry,
    this.fallbackEyebrow,
    this.fallbackTitle,
    this.fallbackBody,
    this.fallbackActionLabel,
    this.onFallback,
    this.compact = false,
  });

  final String title;
  final String body;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final String? fallbackEyebrow;
  final String? fallbackTitle;
  final String? fallbackBody;
  final String? fallbackActionLabel;
  final VoidCallback? onFallback;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasFallback = fallbackTitle != null ||
        (fallbackActionLabel != null && onFallback != null);

    final hasRetry = retryLabel != null && onRetry != null;
    final Widget? retryWidget = !hasRetry
        ? null
        : compact
            ? Align(
                alignment: Alignment.centerLeft,
                child: ChapelSecondaryButton(
                  label: retryLabel!,
                  onPressed: onRetry,
                ),
              )
            : ChapelPrimaryButton(
                label: retryLabel!,
                onPressed: onRetry,
              );

    if (compact && !hasFallback) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontFamily: 'Source Serif 4',
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
          ),
          if (retryWidget != null) ...[
            const SizedBox(height: 14),
            retryWidget,
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelPanel(
          elevated: !compact,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(
                  fontFamily: 'Source Serif 4',
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                body,
                style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
              ),
              if (retryWidget != null) ...[
                const SizedBox(height: 20),
                retryWidget,
              ],
            ],
          ),
        ),
        if (hasFallback) ...[
          const SizedBox(height: 20),
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (fallbackEyebrow != null) ...[
                  ChapelEyebrow(fallbackEyebrow!, accent: true),
                  const SizedBox(height: 10),
                ],
                if (fallbackTitle != null)
                  Text(fallbackTitle!, style: textTheme.titleMedium),
                if (fallbackBody != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    fallbackBody!,
                    style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                  ),
                ],
                if (fallbackActionLabel != null && onFallback != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ChapelSecondaryButton(
                      label: fallbackActionLabel!,
                      onPressed: onFallback,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
