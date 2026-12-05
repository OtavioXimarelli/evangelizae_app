import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../onboarding/onboarding_page.dart';
import '../shared/chapel_page_scaffold.dart';

/// Mission / institutional page ("A missão"), verbatim from `app_pt.arb`.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isOnboarded = ref.watch(preferencesProvider.select((p) => p.onboardedAt != null));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationAbout)),
      body: ChapelPageScaffold(
        eyebrow: l10n.aboutEyebrow,
        title: l10n.aboutTitle,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: EvangelizaeMark(
                size: 56,
                semanticLabel: l10n.brandAriaLabel,
              ),
            ),
            const SizedBox(height: 20),
            Text(l10n.aboutIntro, style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk)),
            const SizedBox(height: 16),
            Text(
              '${l10n.aboutMottoTruth} · ${l10n.aboutMottoCommunion} · ${l10n.aboutMottoMission}',
              style: textTheme.labelSmall?.copyWith(color: tokens.seasonAccent),
            ),
            const SizedBox(height: 24),
            _InfoSection(title: l10n.aboutTruthTitle, body: l10n.aboutTruthBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutSilenceTitle, body: l10n.aboutSilenceBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutCommunionTitle, body: l10n.aboutCommunionBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutGiftTitle, body: l10n.aboutGiftBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.aboutRoadmapTitle, body: l10n.aboutRoadmapBody),
            if (!isOnboarded) ...[
              const SizedBox(height: 28),
              ChapelPrimaryButton(
                label: l10n.aboutAction,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (routeContext) => OnboardingPage(
                        onFinished: () {
                          if (Navigator.of(routeContext).canPop()) {
                            Navigator.of(routeContext).pop();
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Privacy posture page ("Privacidade"), verbatim from `app_pt.arb`.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationPrivacy)),
      body: ChapelPageScaffold(
        eyebrow: l10n.privacyEyebrow,
        title: l10n.privacyTitle,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.privacyIntro, style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk)),
            const SizedBox(height: 24),
            _InfoSection(title: l10n.privacyLocalTitle, body: l10n.privacyLocalBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.privacyLiturgyTitle, body: l10n.privacyLiturgyBody),
            const SizedBox(height: 12),
            _InfoSection(title: l10n.privacyTelemetryTitle, body: l10n.privacyTelemetryBody),
          ],
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(body, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
