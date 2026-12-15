import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the "O que é o Rosário?" reading sheet without losing prayer state.
Future<void> showRosaryGuideSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    eyebrow: l10n.rosaryGuideEyebrow,
    title: l10n.rosaryGuideTitle,
    initialChildSize: 0.90,
    minChildSize: 0.50,
    scrollableBuilder: (context, controller) => _RosaryGuideBody(controller: controller),
  );
}

class _RosaryGuideBody extends StatelessWidget {
  const _RosaryGuideBody({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        Text(
          l10n.rosaryGuideSubtitle,
          style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
        ),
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
        color: tokens.paper,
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
