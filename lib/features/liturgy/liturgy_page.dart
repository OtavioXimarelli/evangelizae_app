import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Daily liturgy screen — consumes `evangelizae-v1` via [LiturgyClient] with
/// hybrid 100% offline pack fallback (`LIVE` / `CACHED` / `EMBEDDED`).
/// Zero external browser redirects: unavailable states route directly to
/// retry or offline Rosary, and Gospel sharing uses the native OS Share Sheet.
class LiturgyPage extends ConsumerWidget {
  const LiturgyPage({super.key, this.onOpenRosary});

  /// Switches to the offline-ready Rosary tab.
  final VoidCallback? onOpenRosary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final liturgyAsync = ref.watch(dailyLiturgyProvider);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);
    final maxMeasure = MediaQuery.sizeOf(context).width < 700 ? 540.0 : 720.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxMeasure),
          child: RefreshIndicator(
            color: tokens.oxblood,
            backgroundColor: tokens.paperRaised,
            onRefresh: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 92),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChapelEyebrow(l10n.liturgyEyebrow),
                  const SizedBox(height: 10),
                  Text(
                    l10n.liturgyTitle,
                    style: TextStyle(
                      fontFamily: 'Source Serif 4',
                      fontSize: 30,
                      fontWeight: const FontWeight(600),
                      letterSpacing: -0.5,
                      height: 1.1,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.liturgySubtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 15.5,
                      color: tokens.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 22),
                  liturgyAsync.when(
                    loading: () => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          const LinearProgressIndicator(minHeight: 2),
                          const SizedBox(height: 20),
                          Text(
                            l10n.liturgyLoading,
                            style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
                          ),
                        ],
                      ),
                    ),
                    error: (_, _) => _LiturgyUnavailableState(
                      onRetry: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
                      onOpenRosary: onOpenRosary,
                    ),
                    data: (liturgy) => _LiturgyContent(
                      liturgy: liturgy,
                      scale: scale,
                      onRefresh: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
                      onShareGospel: (reading) {
                        final header = reading.reference != null && reading.reference!.isNotEmpty
                            ? '${l10n.liturgyGOSPEL} (${reading.reference!})'
                            : l10n.liturgyGOSPEL;
                        ref.read(mobileUxPlatformProvider).shareText(
                              subject: header,
                              text: '$header\n\n${reading.text}\n\n— Evangelizae',
                            );
                      },
                      onOpenRosary: onOpenRosary,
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

class _LiturgyUnavailableState extends StatelessWidget {
  const _LiturgyUnavailableState({
    required this.onRetry,
    this.onOpenRosary,
  });

  final VoidCallback onRetry;
  final VoidCallback? onOpenRosary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelPanel(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.liturgyUnavailableTitle, style: textTheme.titleLarge),
              const SizedBox(height: 10),
              Text(
                l10n.liturgyUnavailableBody,
                style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: 20),
              ChapelPrimaryButton(
                label: l10n.liturgyRetry,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ChapelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChapelEyebrow(l10n.offlineEyebrow, accent: true),
              const SizedBox(height: 10),
              Text(l10n.offlineTitle, style: textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l10n.offlineBody,
                style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
              ),
              if (onOpenRosary != null) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ChapelSecondaryButton(
                    label: l10n.offlineRosaryAction,
                    onPressed: onOpenRosary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _JumpTarget {
  const _JumpTarget({
    required this.label,
    required this.key,
    this.highlighted = false,
  });

  final String label;
  final GlobalKey key;
  final bool highlighted;
}

class _LiturgyContent extends StatefulWidget {
  const _LiturgyContent({
    required this.liturgy,
    required this.scale,
    required this.onRefresh,
    required this.onShareGospel,
    this.onOpenRosary,
  });

  final DailyLiturgy liturgy;
  final double scale;
  final VoidCallback onRefresh;
  final ValueChanged<LiturgyReading> onShareGospel;
  final VoidCallback? onOpenRosary;

  @override
  State<_LiturgyContent> createState() => _LiturgyContentState();
}

class _LiturgyContentState extends State<_LiturgyContent> {
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};

  GlobalKey _keyFor(String id) => _sectionKeys.putIfAbsent(id, GlobalKey.new);

  Future<void> _scrollToKey(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Scrollable.ensureVisible(
      target,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
      curve: AppTheme.sacredCurve,
      alignment: 0.03,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final liturgy = widget.liturgy;
    final scale = widget.scale;

    final freshnessLabel = switch (liturgy.source.freshness) {
      LiturgyFreshness.live => l10n.liturgyFreshnessLive,
      LiturgyFreshness.cached => l10n.liturgyFreshnessCached,
      LiturgyFreshness.embedded => l10n.liturgyFreshnessEmbedded,
    };

    final hasPresidentialPrayers = liturgy.collect != null ||
        liturgy.offerings != null ||
        liturgy.communion != null;

    final jumpTargets = <_JumpTarget>[
      for (var i = 0; i < liturgy.groups.length; i++)
        _JumpTarget(
          label: _groupLabel(l10n, liturgy.groups[i].kind),
          key: _keyFor('group-$i-${liturgy.groups[i].kind.name}'),
        ),
      if (hasPresidentialPrayers)
        _JumpTarget(
          label: l10n.liturgyPrayersEyebrow,
          key: _keyFor('prayers'),
        ),
      if (liturgy.reflection != null)
        _JumpTarget(
          label: l10n.liturgyReflectionLink,
          key: _keyFor('reflection'),
          highlighted: true,
        ),
    ];

    final vestmentSwatch = _liturgicalSwatch(liturgy.color, tokens);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Editorial celebration header with liturgical vestment accent bar
        ChapelPanel(
          elevated: true,
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: vestmentSwatch,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _formatIsoDate(liturgy.date),
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.mutedInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.liturgyRetry,
                            onPressed: widget.onRefresh,
                            icon: Icon(Icons.refresh, size: 20, color: tokens.mutedInk),
                          ),
                        ],
                      ),
                      Text(liturgy.title, style: textTheme.headlineMedium),
                      if (liturgy.source.freshness != LiturgyFreshness.live) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.paperDeep,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: tokens.rule),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                liturgy.source.freshness == LiturgyFreshness.cached
                                    ? l10n.liturgyCachedNotice
                                    : l10n.mobileLiturgyOfflinePackNotice(_formatIsoDate(liturgy.date)),
                                style: textTheme.bodySmall?.copyWith(color: tokens.ink),
                              ),
                              if (liturgy.source.freshness == LiturgyFreshness.embedded) ...[
                                const SizedBox(height: 6),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(64, 48),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                  ),
                                  onPressed: widget.onRefresh,
                                  icon: const Icon(Icons.sync_rounded, size: 17),
                                  label: Text(l10n.mobileLiturgySyncOnlineAction),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // In-app section jump pills ("Seções da celebração")
        if (jumpTargets.length > 1) ...[
          const SizedBox(height: 20),
          Text(
            l10n.mobileLiturgySectionsLabel.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(color: tokens.mutedInk),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final target in jumpTargets)
                _SectionJumpPill(
                  label: target.label,
                  highlighted: target.highlighted,
                  onTap: () => _scrollToKey(target.key),
                ),
            ],
          ),
        ],

        const SizedBox(height: 28),

        // Readings
        for (var i = 0; i < liturgy.groups.length; i++) ...[
          Container(
            key: _keyFor('group-$i-${liturgy.groups[i].kind.name}'),
            child: _ReadingGroupSection(
              group: liturgy.groups[i],
              scale: scale,
              onShareGospel: liturgy.groups[i].kind == ReadingKind.gospel
                  ? widget.onShareGospel
                  : null,
              showBottomOrnament:
                  i < liturgy.groups.length - 1 || hasPresidentialPrayers || liturgy.reflection != null,
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Presidential prayers
        if (hasPresidentialPrayers) ...[
          Container(
            key: _keyFor('prayers'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChapelEyebrow(l10n.liturgyPrayersEyebrow),
                const SizedBox(height: 14),
                ChapelPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (liturgy.collect != null)
                        _PrayerBlock(label: l10n.liturgyCollect, text: liturgy.collect!, scale: scale),
                      if (liturgy.offerings != null) ...[
                        if (liturgy.collect != null) const Divider(height: 28),
                        _PrayerBlock(label: l10n.liturgyOfferings, text: liturgy.offerings!, scale: scale),
                      ],
                      if (liturgy.communion != null) ...[
                        if (liturgy.collect != null || liturgy.offerings != null)
                          const Divider(height: 28),
                        _PrayerBlock(label: l10n.liturgyCommunion, text: liturgy.communion!, scale: scale),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],

        // Reflection (if published for today)
        if (liturgy.reflection != null) ...[
          Container(
            key: _keyFor('reflection'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChapelEyebrow(l10n.liturgyReflection, accent: true),
                const SizedBox(height: 14),
                ChapelPanel(
                  highlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        liturgy.reflection!.text,
                        style: textTheme.bodyLarge?.copyWith(
                          fontFamily: 'Source Serif 4',
                          fontSize: 17 * scale,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        liturgy.reflection!.reference != null
                            ? '${liturgy.reflection!.attribution} · ${liturgy.reflection!.reference}'
                            : liturgy.reflection!.attribution,
                        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],

        // Liturgy → Rosary Contemplation Bridge
        if (widget.onOpenRosary != null) ...[
          ChapelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChapelEyebrow(l10n.mobileLiturgyPrayBridgeEyebrow, accent: true),
                const SizedBox(height: 8),
                Text(l10n.mobileLiturgyPrayBridgeTitle, style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  l10n.mobileLiturgyPrayBridgeBody,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
                const SizedBox(height: 16),
                ChapelSecondaryButton(
                  label: l10n.rosaryPrayTodayAction,
                  icon: Icons.spa_outlined,
                  onPressed: widget.onOpenRosary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Honest source attribution footer
        const Divider(),
        const SizedBox(height: 14),
        Text(
          l10n.liturgySource(
            liturgy.source.provider,
            _formatIsoDate(liturgy.date),
            _formatTime(liturgy.source.fetchedAt),
            kLiturgicalTimeZone,
            freshnessLabel,
          ),
          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
        ),
      ],
    );
  }

  static String _groupLabel(AppLocalizations l10n, ReadingKind kind) => switch (kind) {
        ReadingKind.firstReading => l10n.liturgyFIRSTREADING,
        ReadingKind.psalm => l10n.liturgyPSALM,
        ReadingKind.secondReading => l10n.liturgySECONDREADING,
        ReadingKind.gospel => l10n.liturgyGOSPEL,
        ReadingKind.extra => l10n.liturgyEXTRA,
      };

  Color _liturgicalSwatch(LiturgicalColor color, ChapelTokens tokens) => switch (color) {
        LiturgicalColor.green => tokens.success,
        LiturgicalColor.white => tokens.brass,
        LiturgicalColor.red => tokens.oxblood,
        LiturgicalColor.purple => const Color(0xFF5C4A72),
        LiturgicalColor.rose => const Color(0xFFB56B7A),
      };

  String _formatIsoDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return date;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _formatTime(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final parts = getDatePartsInTimeZone(parsed);
    final hh = parts.hour.toString().padLeft(2, '0');
    final mm = parts.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _SectionJumpPill extends StatelessWidget {
  const _SectionJumpPill({
    required this.label,
    required this.highlighted,
    required this.onTap,
  });

  final String label;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      child: Material(
        color: highlighted ? tokens.paperDeep : tokens.paperRaised,
        shape: StadiumBorder(
          side: BorderSide(
            color: highlighted ? tokens.seasonAccent : tokens.rule,
            width: highlighted ? 1.4 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Center(
                child: Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: highlighted ? tokens.seasonAccent : tokens.ink,
                    fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadingGroupSection extends StatelessWidget {
  const _ReadingGroupSection({
    required this.group,
    required this.scale,
    required this.showBottomOrnament,
    this.onShareGospel,
  });

  final LiturgyGroup group;
  final double scale;
  final bool showBottomOrnament;
  final ValueChanged<LiturgyReading>? onShareGospel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final groupLabel = _LiturgyContentState._groupLabel(l10n, group.kind);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ChapelEyebrow(groupLabel, accent: group.kind == ReadingKind.gospel),
            ),
            if (onShareGospel != null && group.items.isNotEmpty)
              IconButton(
                tooltip: l10n.mobileLiturgyShareGospel,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => onShareGospel!(group.items.first),
                icon: Icon(Icons.ios_share_outlined, size: 19, color: tokens.mutedInk),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final reading in group.items) ...[
          if (reading.title.isNotEmpty)
            Text(
              reading.title,
              style: textTheme.titleLarge?.copyWith(fontSize: 20 * scale),
            ),
          if (reading.reference != null && reading.reference!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reading.reference!,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.seasonAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (group.kind == ReadingKind.psalm)
            _PsalmBody(reading: reading, scale: scale)
          else
            _ProseReadingBody(
              reading: reading,
              kindName: readingKindNames[group.kind]!,
              scale: scale,
            ),
          if (group.kind == ReadingKind.firstReading || group.kind == ReadingKind.secondReading) ...[
            const SizedBox(height: 12),
            Text(
              '— ${l10n.liturgyWordOfTheLord}  ${l10n.liturgyThanksBeToGod}',
              style: textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: tokens.mutedInk,
              ),
            ),
          ] else if (group.kind == ReadingKind.gospel) ...[
            const SizedBox(height: 12),
            Text(
              '— ${l10n.liturgyWordOfSalvation}  ${l10n.liturgyGloryToYouLord}',
              style: textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: tokens.mutedInk,
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
        if (showBottomOrnament) const ChapelRuleOrnament(),
      ],
    );
  }
}

class _PsalmBody extends StatelessWidget {
  const _PsalmBody({required this.reading, required this.scale});

  final LiturgyReading reading;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final psalm = formatResponsorialPsalm(
      reading.text,
      reading.reference ?? '',
      reading.refrain,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (psalm.refrain != null) ...[
          ChapelPanel(
            padding: const EdgeInsets.all(14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: tokens.seasonAccent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.liturgyRefrainLabel.toUpperCase(),
                          style: textTheme.labelSmall?.copyWith(color: tokens.seasonAccent),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'R. ${psalm.refrain!}',
                          style: textTheme.bodyLarge?.copyWith(
                            fontFamily: 'Source Serif 4',
                            fontWeight: FontWeight.w600,
                            fontSize: 17 * scale,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        for (final stanza in psalm.stanzas)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              stanza,
              style: textTheme.bodyLarge?.copyWith(
                fontFamily: 'Source Serif 4',
                fontSize: 17 * scale,
                height: 1.7,
              ),
            ),
          ),
      ],
    );
  }
}

class _ProseReadingBody extends StatelessWidget {
  const _ProseReadingBody({
    required this.reading,
    required this.kindName,
    required this.scale,
  });

  final LiturgyReading reading;
  final String kindName;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final baseStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontFamily: 'Source Serif 4',
          fontSize: 17.5 * scale,
          height: 1.72,
          color: tokens.ink,
        );
    final paragraphs = formatLiturgyParagraphs(reading.text, kindName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text.rich(
              TextSpan(
                style: baseStyle,
                children: _buildSpans(paragraph, reading.reference, tokens, baseStyle),
              ),
            ),
          ),
      ],
    );
  }

  List<InlineSpan> _buildSpans(
    String paragraph,
    String? reference,
    ChapelTokens tokens,
    TextStyle baseStyle,
  ) {
    final spans = <InlineSpan>[];
    for (final segment in tokenizeLiturgyVerseMarkers(paragraph, reference)) {
      if (segment.type == 'verse') {
        spans.add(
          TextSpan(
            text: '${segment.value} ',
            style: baseStyle.copyWith(
              fontFamily: 'Source Sans 3',
              fontSize: (baseStyle.fontSize ?? 17) * 0.68,
              fontWeight: FontWeight.w700,
              color: tokens.mutedInk,
            ),
          ),
        );
      } else {
        for (final q in tokenizeLiturgyQuotes(segment.value)) {
          spans.add(
            TextSpan(
              text: q.value,
              style: q.type == 'quote' ? baseStyle.copyWith(fontStyle: FontStyle.italic) : null,
            ),
          );
        }
      }
    }
    return spans;
  }
}

class _PrayerBlock extends StatelessWidget {
  const _PrayerBlock({
    required this.label,
    required this.text,
    required this.scale,
  });

  final String label;
  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          text,
          style: textTheme.bodyLarge?.copyWith(
            fontFamily: 'Source Serif 4',
            fontSize: 16.5 * scale,
            height: 1.65,
          ),
        ),
      ],
    );
  }
}
