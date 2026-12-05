import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../rosary/rosary_prayer_screen.dart';
import '../settings/info_pages.dart';
import '../shared/chapel_page_scaffold.dart';
import 'onboarding_page.dart';

/// Public introduction & mission screen (`MOBILE_PORT_GUIDE.md` §3.1).
/// Shown on fresh install before onboarding, and reachable anytime from
/// Settings ("Ver a página inicial pública"). Presents what Evangelizae is,
/// who it serves, and what it deliberately refuses to be.
class WelcomePage extends ConsumerWidget {
  const WelcomePage({
    super.key,
    this.isPreviewFromSettings = false,
    this.onStartDirectRosaryFromRoot,
  });

  /// True when pushed as a secondary route from Settings by an already-onboarded user.
  final bool isPreviewFromSettings;

  /// Callback used by root `EvangelizaeApp` when an un-onboarded user taps
  /// "Rezar agora" so `AppShell` mounts underneath the pushed prayer screen.
  final VoidCallback? onStartDirectRosaryFromRoot;

  void _openOnboarding(BuildContext context) {
    Navigator.of(context).push(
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
  }

  void _prayNow(BuildContext context, WidgetRef ref) {
    final isOnboarded = ref.read(preferencesProvider).onboardedAt != null;
    if (!isOnboarded) {
      ref.read(preferencesProvider.notifier).finishOnboarding();
    }
    ref.read(prayerSessionProvider.notifier).start();
    if (isPreviewFromSettings) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
      );
      return;
    }
    onStartDirectRosaryFromRoot?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final isOnboarded = ref.watch(preferencesProvider.select((p) => p.onboardedAt != null));

    final mysteryName = mysteryLabel(l10n, dayContext.mystery);
    final seasonName = seasonLabel(l10n, dayContext.season);

    return Scaffold(
      backgroundColor: tokens.paper,
      appBar: isPreviewFromSettings
          ? AppBar(
              leading: IconButton(
                tooltip: l10n.commonBack,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              title: const Text('Evangelizae'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
              children: [
                // Brand header
                Row(
                  children: [
                    EvangelizaeMark(size: 48, semanticLabel: l10n.brandAriaLabel),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Evangelizae',
                            style: textTheme.titleLarge?.copyWith(height: 1.1),
                          ),
                          Text(
                            l10n.brandTagline,
                            style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Hero
                ChapelEyebrow(l10n.homeEyebrow, accent: true),
                const SizedBox(height: 14),
                Text(l10n.homeTitle, style: textTheme.displayMedium),
                const SizedBox(height: 16),
                Text(
                  l10n.homeSubtitle,
                  style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 28),

                // Primary & direct CTAs
                if (isOnboarded && isPreviewFromSettings)
                  ChapelPrimaryButton(
                    label: l10n.homeSanctuaryAction,
                    onPressed: () => Navigator.of(context).pop(),
                  )
                else
                  ChapelPrimaryButton(
                    label: l10n.homePrimaryAction,
                    onPressed: () => _openOnboarding(context),
                  ),
                const SizedBox(height: 12),
                ChapelSecondaryButton(
                  label: l10n.homeDirectRosary,
                  onPressed: () => _prayNow(context, ref),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (context) => const AboutPage()),
                    ),
                    child: Text(l10n.homeSecondaryAction),
                  ),
                ),

                const SizedBox(height: 24),

                // Today's liturgical context strip
                ChapelPanel(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.homeTodaySeasonLabel, style: textTheme.bodySmall),
                            const SizedBox(height: 2),
                            Text(seasonName, style: textTheme.titleMedium),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 34, color: tokens.rule),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.homeTodayMysteryLabel, style: textTheme.bodySmall),
                            const SizedBox(height: 2),
                            Text(mysteryName, style: textTheme.titleMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // St. John Damascene / Catechism §2559 quote
                ChapelPanel(
                  highlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '“${l10n.homeQuote}”',
                        style: textTheme.bodyLarge?.copyWith(
                          fontFamily: 'Source Serif 4',
                          fontStyle: FontStyle.italic,
                          fontSize: 18,
                          height: 1.65,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.homeQuoteSource,
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                    ],
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: ChapelRuleOrnament(),
                ),

                // Essential pillars
                ChapelEyebrow(l10n.homeSectionEyebrow),
                const SizedBox(height: 10),
                Text(l10n.homeSectionTitle, style: textTheme.headlineMedium),
                const SizedBox(height: 10),
                Text(
                  l10n.homeSectionBody,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 20),
                _PillarCard(title: l10n.homeRosaryTitle, body: l10n.homeRosaryBody),
                const SizedBox(height: 12),
                _PillarCard(title: l10n.homeLiturgyTitle, body: l10n.homeLiturgyBody),
                const SizedBox(height: 12),
                _PillarCard(title: l10n.homePersonalTitle, body: l10n.homePersonalBody),
                const SizedBox(height: 12),
                _PillarCard(title: l10n.homeFreeTitle, body: l10n.homeFreeBody),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: ChapelRuleOrnament(),
                ),

                // Three gestures
                ChapelEyebrow(l10n.homeHowEyebrow),
                const SizedBox(height: 10),
                Text(l10n.homeHowTitle, style: textTheme.headlineMedium),
                const SizedBox(height: 16),
                _StepRow(number: '1', title: l10n.homeStep1Title, body: l10n.homeStep1Body),
                const SizedBox(height: 12),
                _StepRow(number: '2', title: l10n.homeStep2Title, body: l10n.homeStep2Body),
                const SizedBox(height: 12),
                _StepRow(number: '3', title: l10n.homeStep3Title, body: l10n.homeStep3Body),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: ChapelRuleOrnament(),
                ),

                // Non-negotiable commitments
                ChapelEyebrow(l10n.homeCommitmentsEyebrow, accent: true),
                const SizedBox(height: 14),
                ChapelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CommitmentLine(text: l10n.homeCommitFree),
                      const SizedBox(height: 10),
                      _CommitmentLine(text: l10n.homeCommitAds),
                      const SizedBox(height: 10),
                      _CommitmentLine(text: l10n.homeCommitData),
                      const SizedBox(height: 10),
                      _CommitmentLine(text: l10n.homeCommitRank),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                Text(l10n.homeFinalTitle, style: textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  l10n.homeFinalBody,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 20),
                if (!isOnboarded)
                  ChapelPrimaryButton(
                    label: l10n.homePrimaryAction,
                    onPressed: () => _openOnboarding(context),
                  ),
                const SizedBox(height: 20),
                Text(
                  l10n.navigationFooterMission,
                  style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = ChapelTokens.of(context);
    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(body, style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk)),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.title, required this.body});

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.paperDeep,
            border: Border.all(color: tokens.rule),
          ),
          child: Text(
            number,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.seasonAccent,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(body, style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk)),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommitmentLine extends StatelessWidget {
  const _CommitmentLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(Icons.check, size: 16, color: tokens.seasonAccent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
