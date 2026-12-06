import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
import '../rosary/rosary_prayer_screen.dart';
import '../settings/info_pages.dart';
import '../shared/chapel_page_scaffold.dart';
import 'onboarding_page.dart';

/// Mobile-first threshold screen (`MOBILE_PORT_GUIDE.md` §3.1, §6, §7.1).
/// Replaces the long web-style marketing scroll with a viewport-fitted native
/// mobile experience:
/// - Sculpted Chapel Portal hero with live liturgical season & tappable Today's
///   Mysteries bottom sheet
/// - Swipeable 3-card contemplative pager (Presence, Daily Companion, Trust)
/// - Anchored one-handed thumb-zone dock ("Preparar meu espaço" & "Rezar agora")
class WelcomePage extends ConsumerStatefulWidget {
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

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  final PageController _pageController = PageController();
  int _currentSlide = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openOnboarding(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => OnboardingPage(
          onStartPrayerAfterFinish: widget.isPreviewFromSettings
              ? null
              : widget.onStartDirectRosaryFromRoot,
          onFinished: () {
            if (Navigator.of(routeContext).canPop()) {
              Navigator.of(routeContext).pop();
            }
          },
        ),
      ),
    );
  }

  void _prayNow(BuildContext context, {MysteryType? mysteryType}) {
    final isOnboarded = ref.read(preferencesProvider).onboardedAt != null;
    if (!isOnboarded) {
      ref.read(preferencesProvider.notifier).finishOnboarding();
    }
    ref.read(prayerSessionProvider.notifier).start(mysteryType: mysteryType);
    if (widget.isPreviewFromSettings) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
      );
      return;
    }
    widget.onStartDirectRosaryFromRoot?.call();
  }

  void _goToSlide(int index, {required bool reduceMotion}) {
    final target = index.clamp(0, 2);
    if (!_pageController.hasClients) return;
    if (reduceMotion) {
      _pageController.jumpToPage(target);
    } else {
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 200),
        curve: AppTheme.sacredCurve,
      );
    }
  }

  Future<void> _showTodayMysteriesSheet(
    BuildContext context, {
    required DayContext dayContext,
    required String seasonName,
    required String mysteryName,
  }) {
    final tokens = ChapelTokens.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: tokens.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        final textTheme = Theme.of(sheetContext).textTheme;
        final mysteryGroup = rosaryMysteries[dayContext.mystery]!;

        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.48,
          maxChildSize: 0.92,
          expand: false,
          builder: (sheetContext, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.rule,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ChapelEyebrow(
                              '$seasonName · ${mysteryGroup.daysPt}',
                              accent: true,
                            ),
                            const SizedBox(height: 6),
                            Text(mysteryName, style: textTheme.headlineMedium),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonClose,
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: Icon(Icons.close, color: tokens.mutedInk),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    children: [
                      for (final decade in mysteryGroup.decades)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ChapelPanel(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: tokens.paperDeep,
                                    border: Border.all(color: tokens.rule),
                                  ),
                                  child: Text(
                                    '${decade.decadeNumber}',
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
                                      Text(decade.namePt, style: textTheme.titleMedium),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${l10n.rosaryFruit}: ${decade.fruitPt}',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: tokens.seasonAccent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    border: Border(top: BorderSide(color: tokens.rule)),
                  ),
                  child: ChapelPrimaryButton(
                    label: l10n.rosaryPrayTodayAction,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _prayNow(context, mysteryType: dayContext.mystery);
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final isOnboarded = ref.watch(preferencesProvider.select((p) => p.onboardedAt != null));

    final mysteryName = mysteryLabel(l10n, dayContext.mystery);
    final seasonName = seasonLabel(l10n, dayContext.season);

    return Scaffold(
      backgroundColor: tokens.paper,
      appBar: widget.isPreviewFromSettings
          ? AppBar(
              leading: IconButton(
                tooltip: l10n.commonBack,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              title: const Text('Evangelizae'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final isCompactHeight = constraints.maxHeight < 650 || textScale > 1.3;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Upper Sculpted Chapel Portal Niche
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        widget.isPreviewFromSettings ? 4 : (isCompactHeight ? 8 : 16),
                        20,
                        0,
                      ),
                      child: _ChapelPortalCard(
                        compact: isCompactHeight,
                        brandAriaLabel: l10n.brandAriaLabel,
                        tagline: l10n.brandTagline,
                        seasonName: seasonName,
                        mysteryName: mysteryName,
                        peekTooltip: l10n.mobileWelcomePeekMysteries,
                        onTapTodayPill: () => _showTodayMysteriesSheet(
                          context,
                          dayContext: dayContext,
                          seasonName: seasonName,
                          mysteryName: mysteryName,
                        ),
                      ),
                    ),

                    // 2. Swipeable 3-Card Contemplative Pager
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (index) => setState(() => _currentSlide = index),
                        children: [
                          _SlideScrollGuard(
                            child: _PresenceSlide(
                              eyebrow: l10n.homeEyebrow,
                              title: l10n.homeTitle,
                              subtitle: l10n.homeSubtitle,
                              compact: isCompactHeight,
                            ),
                          ),
                          _SlideScrollGuard(
                            child: _CompanionSlide(
                              rosaryTitle: l10n.homeRosaryTitle,
                              rosaryBody: l10n.homeRosaryBody,
                              liturgyTitle: l10n.homeLiturgyTitle,
                              liturgyBody: l10n.homeLiturgyBody,
                              personalTitle: l10n.homePersonalTitle,
                              personalBody: l10n.homePersonalBody,
                              quote: l10n.homeQuote,
                              quoteSource: l10n.homeQuoteSource,
                            ),
                          ),
                          _SlideScrollGuard(
                            child: _CommitmentsSlide(
                              eyebrow: l10n.homeCommitmentsEyebrow,
                              commitFree: l10n.homeCommitFree,
                              commitAds: l10n.homeCommitAds,
                              commitData: l10n.homeCommitData,
                              commitRank: l10n.homeCommitRank,
                              missionLabel: l10n.homeSecondaryAction,
                              onOpenMission: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => const AboutPage(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3. Anchored One-Handed Thumb-Zone Dock
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        isCompactHeight ? 6 : 10,
                        20,
                        isCompactHeight ? 12 : 18,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.paper,
                        border: Border(
                          top: BorderSide(color: tokens.rule.withValues(alpha: 0.7)),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Pager Dots + Quick Mission Link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _SlideDotsControl(
                                currentSlide: _currentSlide,
                                reduceMotion: reduceMotion,
                                onSelectSlide: (i) =>
                                    _goToSlide(i, reduceMotion: reduceMotion),
                              ),
                              Flexible(
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(64, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (context) => const AboutPage(),
                                    ),
                                  ),
                                  child: Text(
                                    l10n.homeSecondaryAction,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isCompactHeight ? 4 : 8),
                          if (isOnboarded && widget.isPreviewFromSettings)
                            ChapelPrimaryButton(
                              label: l10n.homeSanctuaryAction,
                              onPressed: () => Navigator.of(context).pop(),
                            )
                          else
                            ChapelPrimaryButton(
                              label: l10n.homePrimaryAction,
                              onPressed: () => _openOnboarding(context),
                            ),
                          SizedBox(height: isCompactHeight ? 8 : 10),
                          ChapelSecondaryButton(
                            label: l10n.homeDirectRosary,
                            onPressed: () => _prayNow(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Sculpted deep-chapel architectural card anchoring the top of the mobile
/// welcome screen with a custom sanctuary arch backdrop and live liturgical pill.
class _ChapelPortalCard extends StatelessWidget {
  const _ChapelPortalCard({
    required this.compact,
    required this.brandAriaLabel,
    required this.tagline,
    required this.seasonName,
    required this.mysteryName,
    required this.peekTooltip,
    required this.onTapTodayPill,
  });

  final bool compact;
  final String brandAriaLabel;
  final String tagline;
  final String seasonName;
  final String mysteryName;
  final String peekTooltip;
  final VoidCallback onTapTodayPill;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const ivory = Color(0xFFF6EFE2);
    const warmBrass = Color(0xFFD5B16E);
    final cardSurface = isDark ? const Color(0xFF1F2724) : const Color(0xFF162925);

    if (compact) {
      return Container(
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: warmBrass.withValues(alpha: 0.28)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EvangelizaeMark(
                  size: 34,
                  withBadgeBackground: false,
                  semanticLabel: brandAriaLabel,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Evangelizae',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Source Serif 4',
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: ivory,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _TodayLiturgicalPill(
              seasonName: seasonName,
              mysteryName: mysteryName,
              semanticHint: peekTooltip,
              onTap: onTapTodayPill,
            ),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.12),
            offset: const Offset(0, 14),
            blurRadius: 34,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: CustomPaint(
          foregroundPainter: _PortalArchFramePainter(
            archColor: warmBrass.withValues(alpha: 0.22),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.25),
                radius: 1.05,
                colors: [
                  const Color(0xFF243B35),
                  cardSurface,
                ],
              ),
              border: Border.all(color: tokens.seasonAccent.withValues(alpha: 0.35)),
              borderRadius: BorderRadius.circular(28),
            ),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EvangelizaeMark(
                  size: 58,
                  withBadgeBackground: false,
                  semanticLabel: brandAriaLabel,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Evangelizae',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Source Serif 4',
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    height: 1.05,
                    color: ivory,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Source Sans 3',
                    fontSize: 13,
                    letterSpacing: 0.3,
                    color: ivory.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 14),
                _TodayLiturgicalPill(
                  seasonName: seasonName,
                  mysteryName: mysteryName,
                  semanticHint: peekTooltip,
                  onTap: onTapTodayPill,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayLiturgicalPill extends StatelessWidget {
  const _TodayLiturgicalPill({
    required this.seasonName,
    required this.mysteryName,
    required this.semanticHint,
    required this.onTap,
  });

  final String seasonName;
  final String mysteryName;
  final String semanticHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ivory = Color(0xFFF6EFE2);
    const warmBrass = Color(0xFFD5B16E);

    return Semantics(
      button: true,
      label: '$seasonName · $mysteryName. $semanticHint',
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        shape: StadiumBorder(
          side: BorderSide(color: warmBrass.withValues(alpha: 0.38)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: warmBrass,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(
                        '$seasonName · $mysteryName',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Source Sans 3',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ivory,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.unfold_more_rounded,
                      size: 17,
                      color: ivory.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortalArchFramePainter extends CustomPainter {
  const _PortalArchFramePainter({required this.archColor});

  final Color archColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = archColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final cx = size.width / 2;
    final archWidth = (size.width * 0.64).clamp(140.0, 290.0);
    final left = cx - archWidth / 2;
    final right = cx + archWidth / 2;

    final path = Path()
      ..moveTo(left, size.height)
      ..lineTo(left, size.height * 0.46)
      ..cubicTo(left, size.height * 0.2, cx - archWidth * 0.18, 14, cx, 8)
      ..cubicTo(cx + archWidth * 0.18, 14, right, size.height * 0.2, right, size.height * 0.46)
      ..lineTo(right, size.height);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PortalArchFramePainter oldDelegate) =>
      oldDelegate.archColor != archColor;
}

/// Ensures each pager card fits cleanly without overflow even under 1.6x OS
/// font scaling or 320x568 viewports while avoiding nested Scrollables when
/// content comfortably fits.
class _SlideScrollGuard extends StatelessWidget {
  const _SlideScrollGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 30).clamp(0.0, double.infinity),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _PresenceSlide extends StatelessWidget {
  const _PresenceSlide({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.compact,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChapelEyebrow(eyebrow, accent: true),
        SizedBox(height: compact ? 8 : 12),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Source Serif 4',
            fontSize: compact ? 24 : 30,
            fontWeight: const FontWeight(600),
            letterSpacing: -0.5,
            height: 1.12,
            color: tokens.ink,
          ),
        ),
        SizedBox(height: compact ? 8 : 12),
        Text(
          subtitle,
          style: textTheme.bodyLarge?.copyWith(
            fontSize: compact ? 15 : 16,
            height: 1.55,
            color: tokens.mutedInk,
          ),
        ),
      ],
    );
  }
}

class _CompanionSlide extends StatelessWidget {
  const _CompanionSlide({
    required this.rosaryTitle,
    required this.rosaryBody,
    required this.liturgyTitle,
    required this.liturgyBody,
    required this.personalTitle,
    required this.personalBody,
    required this.quote,
    required this.quoteSource,
  });

  final String rosaryTitle;
  final String rosaryBody;
  final String liturgyTitle;
  final String liturgyBody;
  final String personalTitle;
  final String personalBody;
  final String quote;
  final String quoteSource;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CompactPillarRow(
          icon: Icons.spa_outlined,
          title: rosaryTitle,
          body: rosaryBody,
        ),
        const SizedBox(height: 10),
        _CompactPillarRow(
          icon: Icons.menu_book_outlined,
          title: liturgyTitle,
          body: liturgyBody,
        ),
        const SizedBox(height: 10),
        _CompactPillarRow(
          icon: Icons.nightlight_outlined,
          title: personalTitle,
          body: personalBody,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: tokens.paperRaised,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.rule),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '“$quote”',
                style: textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Source Serif 4',
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                quoteSource,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactPillarRow extends StatelessWidget {
  const _CompactPillarRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tokens.paperDeep,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: tokens.rule),
          ),
          child: Icon(icon, size: 18, color: tokens.oxblood),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommitmentsSlide extends StatelessWidget {
  const _CommitmentsSlide({
    required this.eyebrow,
    required this.commitFree,
    required this.commitAds,
    required this.commitData,
    required this.commitRank,
    required this.missionLabel,
    required this.onOpenMission,
  });

  final String eyebrow;
  final String commitFree;
  final String commitAds;
  final String commitData;
  final String commitRank;
  final String missionLabel;
  final VoidCallback onOpenMission;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelEyebrow(eyebrow, accent: true),
        const SizedBox(height: 12),
        ChapelPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CommitmentLine(text: commitFree, accent: tokens.seasonAccent),
              const SizedBox(height: 10),
              _CommitmentLine(text: commitAds, accent: tokens.seasonAccent),
              const SizedBox(height: 10),
              _CommitmentLine(text: commitData, accent: tokens.seasonAccent),
              const SizedBox(height: 10),
              _CommitmentLine(text: commitRank, accent: tokens.seasonAccent),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommitmentLine extends StatelessWidget {
  const _CommitmentLine({required this.text, required this.accent});

  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(Icons.check_circle_outline, size: 17, color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.35),
          ),
        ),
      ],
    );
  }
}

/// Accessible 3-slide indicator control where tapping cycles through the 3
/// intro cards (single 48dp hit target so it meets mobile tap-target guidelines
/// without crowding narrow 320px screens).
class _SlideDotsControl extends StatelessWidget {
  const _SlideDotsControl({
    required this.currentSlide,
    required this.reduceMotion,
    required this.onSelectSlide,
  });

  final int currentSlide;
  final bool reduceMotion;
  final ValueChanged<int> onSelectSlide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);

    return Semantics(
      button: true,
      label: l10n.onboardingStepOf(currentSlide + 1, 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onSelectSlide((currentSlide + 1) % 3),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  AnimatedContainer(
                    duration:
                        reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                    curve: AppTheme.sacredCurve,
                    width: currentSlide == i ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: currentSlide == i ? tokens.oxblood : tokens.rule,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
