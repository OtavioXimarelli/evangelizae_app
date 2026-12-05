import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the "O que é o Rosário?" reading sheet without losing prayer state.
Future<void> showRosaryGuideSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ChapelTokens.of(context).paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _RosaryGuideSheet(),
  );
}

class _RosaryGuideSheet extends StatelessWidget {
  const _RosaryGuideSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) {
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            Row(
              children: [
                Expanded(child: ChapelEyebrow(l10n.rosaryGuideEyebrow, accent: true)),
                IconButton(
                  tooltip: l10n.commonClose,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: tokens.mutedInk),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l10n.rosaryGuideTitle, style: textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(l10n.rosaryGuideSubtitle, style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk)),
            const SizedBox(height: 24),
            Text(l10n.rosaryGuideWhatTitle, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.rosaryGuideWhatBody, style: textTheme.bodyLarge),
            const SizedBox(height: 20),
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '“${l10n.rosaryGuideQuote}”',
                    style: textTheme.bodyLarge?.copyWith(
                      fontFamily: 'Source Serif 4',
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.rosaryGuideQuoteSource,
                    style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.rosaryGuideWhyTitle, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.rosaryGuideWhyBody, style: textTheme.bodyLarge),
            const SizedBox(height: 24),
            Text(l10n.rosaryGuideHowTitle, style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _GuideStepTile(title: l10n.rosaryGuideStep1Title, body: l10n.rosaryGuideStep1Body),
            const SizedBox(height: 12),
            _GuideStepTile(title: l10n.rosaryGuideStep2Title, body: l10n.rosaryGuideStep2Body),
            const SizedBox(height: 12),
            _GuideStepTile(title: l10n.rosaryGuideStep3Title, body: l10n.rosaryGuideStep3Body),
            const SizedBox(height: 24),
            ChapelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.rosaryGuideWelcomeTitle, style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(l10n.rosaryGuideWelcomeBody, style: textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: 28),
            ChapelPrimaryButton(
              label: l10n.rosaryGuideCloseAction,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}

class _GuideStepTile extends StatelessWidget {
  const _GuideStepTile({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.paperRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
