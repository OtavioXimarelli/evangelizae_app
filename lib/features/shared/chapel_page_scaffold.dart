import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';

/// Shared quiet scaffold for Phase-0 tab pages: eyebrow with its short
/// rule, serif title, generous space. No dashboard styling, no noise.
class ChapelPageScaffold extends StatelessWidget {
  const ChapelPageScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    this.footer,
  });

  final String eyebrow;
  final String title;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 96),
        children: [
          Row(
            children: [
              // Eyebrow rule: 1.25rem × 1px at 62% opacity (§6.2).
              Container(width: 20, height: 1, color: tokens.mutedInk.withValues(alpha: 0.62)),
              const SizedBox(width: 8),
              Text(eyebrow, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 24),
          body,
          if (footer != null) ...[const SizedBox(height: 32), footer!],
        ],
      ),
    );
  }
}
