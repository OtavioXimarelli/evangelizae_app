import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Daily liturgy screen — consumes `evangelizae-v1` via [LiturgyClient].
/// Source, date, and freshness (`LIVE` / `CACHED` / `EMBEDDED`) are always
/// declared honestly; failures are shown as failures without fabricating
/// readings (MOBILE_PORT_GUIDE.md §3.5 & §7.7).
class LiturgyPage extends ConsumerWidget {
  const LiturgyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final liturgyAsync = ref.watch(dailyLiturgyProvider);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);

    return ChapelPageScaffold(
      eyebrow: l10n.liturgyEyebrow,
      title: l10n.liturgyTitle,
      body: liturgyAsync.when(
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
        error: (_, _) => ChapelPanel(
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
                onPressed: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
              ),
            ],
          ),
        ),
        data: (liturgy) => _LiturgyContent(
          liturgy: liturgy,
          scale: scale,
          onRefresh: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
        ),
      ),
    );
  }
}

class _LiturgyContent extends StatelessWidget {
  const _LiturgyContent({
    required this.liturgy,
    required this.scale,
    required this.onRefresh,
  });

  final DailyLiturgy liturgy;
  final double scale;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final freshnessLabel = switch (liturgy.source.freshness) {
      LiturgyFreshness.live => l10n.liturgyFreshnessLive,
      LiturgyFreshness.cached => l10n.liturgyFreshnessCached,
      LiturgyFreshness.embedded => l10n.liturgyFreshnessEmbedded,
    };

    final hasPresidentialPrayers = liturgy.collect != null ||
        liturgy.offerings != null ||
        liturgy.communion != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Celebration header
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _liturgicalSwatch(liturgy.color, tokens),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatIsoDate(liturgy.date),
              style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
            ),
            const Spacer(),
            IconButton(
              tooltip: l10n.liturgyRetry,
              onPressed: onRefresh,
              icon: Icon(Icons.refresh, size: 20, color: tokens.mutedInk),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(liturgy.title, style: textTheme.headlineMedium),

        // Honest cache / embedded notice
        if (liturgy.source.freshness != LiturgyFreshness.live) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.paperDeep,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.rule),
            ),
            child: Text(
              liturgy.source.freshness == LiturgyFreshness.cached
                  ? l10n.liturgyCachedNotice
                  : l10n.liturgyEmbeddedNotice,
              style: textTheme.bodySmall?.copyWith(color: tokens.ink),
            ),
          ),
        ],

        const SizedBox(height: 28),

        // Readings
        for (final group in liturgy.groups) ...[
          _ReadingGroupSection(group: group, scale: scale),
          const SizedBox(height: 28),
        ],

        // Presidential prayers
        if (hasPresidentialPrayers) ...[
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
          const SizedBox(height: 28),
        ],

        // Reflection (if published for today)
        if (liturgy.reflection != null) ...[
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
          const SizedBox(height: 28),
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

class _ReadingGroupSection extends StatelessWidget {
  const _ReadingGroupSection({required this.group, required this.scale});

  final LiturgyGroup group;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final groupLabel = switch (group.kind) {
      ReadingKind.firstReading => l10n.liturgyFIRSTREADING,
      ReadingKind.psalm => l10n.liturgyPSALM,
      ReadingKind.secondReading => l10n.liturgySECONDREADING,
      ReadingKind.gospel => l10n.liturgyGOSPEL,
      ReadingKind.extra => l10n.liturgyEXTRA,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelEyebrow(groupLabel, accent: group.kind == ReadingKind.gospel),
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
                fontWeight: FontWeight.w600,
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
        const Divider(),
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.paperRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.rule),
            ),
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
