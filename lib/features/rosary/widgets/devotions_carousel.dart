import 'package:material_ui/material_ui.dart';

import '../../shared/chapel_page_scaffold.dart';

class DevotionCardData {
  const DevotionCardData({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onStart,
    this.highlighted = false,
  });

  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onStart;
  final bool highlighted;
}

/// Horizontally scrolling devotion cards; equal height at any text scale.
class DevotionsCarousel extends StatelessWidget {
  const DevotionsCarousel({super.key, required this.devotions});

  final List<DevotionCardData> devotions;

  @override
  Widget build(BuildContext context) {
    final cardWidth = (MediaQuery.sizeOf(context).width * 0.78).clamp(240.0, 320.0);
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < devotions.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              SizedBox(
                width: cardWidth,
                child: ChapelPanel(
                  highlighted: devotions[i].highlighted,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(devotions[i].title, style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Text(devotions[i].description, style: textTheme.bodySmall),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ChapelSecondaryButton(
                          label: devotions[i].actionLabel,
                          onPressed: devotions[i].onStart,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
