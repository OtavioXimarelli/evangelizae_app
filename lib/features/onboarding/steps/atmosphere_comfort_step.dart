import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Stage 4 — Live appearance (light/dark/system), dual-specimen reading scale
/// studio (Prayer vs Gospel), and Quiet Territory / DND status check.
class AtmosphereComfortStep extends ConsumerStatefulWidget {
  const AtmosphereComfortStep({super.key});

  @override
  ConsumerState<AtmosphereComfortStep> createState() => _AtmosphereComfortStepState();
}

class _AtmosphereComfortStepState extends ConsumerState<AtmosphereComfortStep> {
  int _specimenTab = 0; // 0 = Prayer, 1 = Gospel
  bool _canOfferDnd = false;
  bool _dndActive = false;

  @override
  void initState() {
    super.initState();
    _checkDndStatus();
  }

  Future<void> _checkDndStatus() async {
    final platform = ref.read(mobileUxPlatformProvider);
    final canOpen = await platform.canOpenDndSettings();
    final active = canOpen ? await platform.isDndActive() : false;
    if (!mounted) return;
    setState(() {
      _canOfferDnd = canOpen;
      _dndActive = active;
    });
  }

  Future<void> _openDndSettings() async {
    final platform = ref.read(mobileUxPlatformProvider);
    await platform.openDndSettings();
    await _checkDndStatus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final scale = readerScaleFactor(preferences.readerScale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Theme & Reading Comfort Studio
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.onboardingThemeLabel, style: textTheme.titleMedium),
              const SizedBox(height: 12),
              ChapelOptionGroup<ThemePreference>(
                options: [
                  ChapelOption(
                    value: ThemePreference.system,
                    label: l10n.onboardingThemeSystem,
                  ),
                  ChapelOption(
                    value: ThemePreference.light,
                    label: l10n.onboardingThemeLight,
                  ),
                  ChapelOption(
                    value: ThemePreference.dark,
                    label: l10n.onboardingThemeDark,
                  ),
                ],
                selected: preferences.theme,
                onSelected: notifier.setTheme,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: ChapelRuleOrnament(),
              ),
              Text(l10n.onboardingReaderLabel, style: textTheme.titleMedium),
              const SizedBox(height: 12),
              ChapelOptionGroup<ReaderScale>(
                options: [
                  ChapelOption(
                    value: ReaderScale.normal,
                    label: l10n.onboardingReaderNormal,
                  ),
                  ChapelOption(
                    value: ReaderScale.large,
                    label: l10n.onboardingReaderLarge,
                  ),
                  ChapelOption(
                    value: ReaderScale.xl,
                    label: l10n.onboardingReaderXl,
                  ),
                ],
                selected: preferences.readerScale,
                onSelected: notifier.setReaderScale,
              ),
              const SizedBox(height: 14),
              ChapelOptionGroup<int>(
                options: [
                  ChapelOption(
                    value: 0,
                    label: l10n.mobileOnboardingSpecimenPrayerTab,
                  ),
                  ChapelOption(
                    value: 1,
                    label: l10n.mobileOnboardingSpecimenGospelTab,
                  ),
                ],
                selected: _specimenTab,
                onSelected: (tab) => setState(() => _specimenTab = tab),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tokens.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.rule),
                ),
                child: Text(
                  _specimenTab == 0
                      ? RosaryPrayers.hailMaryPt
                      : l10n.mobileOnboardingSpecimenGospelQuote,
                  style: textTheme.bodyLarge?.copyWith(
                    fontFamily: 'Source Serif 4',
                    fontStyle: _specimenTab == 1 ? FontStyle.italic : FontStyle.normal,
                    fontSize: 18 * scale,
                    height: 1.68,
                    color: tokens.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Sacred Territory & Quiet Mode (DND) Card
        ChapelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChapelEyebrow(l10n.mobileOnboardingSilenceTitle, accent: true),
              const SizedBox(height: 8),
              Text(
                l10n.mobileOnboardingSilenceBody,
                style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
              ),
              if (_canOfferDnd) ...[
                const SizedBox(height: 14),
                if (_dndActive)
                  Row(
                    children: [
                      Icon(Icons.notifications_paused_outlined, size: 18, color: tokens.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.mobileFocusActiveBadge,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  ChapelSecondaryButton(
                    label: l10n.mobileFocusOpenSettings,
                    icon: Icons.do_not_disturb_on_outlined,
                    onPressed: _openDndSettings,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
