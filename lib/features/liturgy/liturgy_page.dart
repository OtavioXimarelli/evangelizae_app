import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Daily liturgy screen — consumes `evangelizae-v1` via [LiturgyClient] with
/// a calm, missal-inspired focused reading view (one section at a time),
/// unified Mass-order prayers & antiphons, and hybrid offline fallback.
class LiturgyPage extends ConsumerWidget {
  const LiturgyPage({super.key, this.onOpenRosary, this.scrollController});

  /// Switches to the offline-ready Rosary tab.
  final VoidCallback? onOpenRosary;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final liturgyAsync = ref.watch(dailyLiturgyProvider);
    final timeZone = ref.watch(deviceTimeZoneProvider).asData?.value ?? kLiturgicalTimeZone;
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);
    final maxMeasure = MediaQuery.sizeOf(context).width < 700 ? 540.0 : 720.0;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxMeasure),
          child: RefreshIndicator(
            color: tokens.brass,
            backgroundColor: tokens.paperRaised,
            onRefresh: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
            child: SingleChildScrollView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 92),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: ChapelEyebrow(l10n.liturgyEyebrow)),
                      if (liturgyAsync.hasValue)
                        IconButton(
                          tooltip: l10n.liturgyRetry,
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          onPressed: () =>
                              ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
                          icon: Icon(Icons.refresh, size: 20, color: tokens.mutedInk),
                        ),
                    ],
                  ),
                  SizedBox(height: liturgyAsync.hasValue ? 2 : 10),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.liturgyTitle,
                      style: TextStyle(
                        fontFamily: 'Source Serif 4',
                        fontSize: 28,
                        fontWeight: const FontWeight(600),
                        letterSpacing: -0.5,
                        height: 1.1,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  liturgyAsync.when(
                    loading: () => ChapelSkeleton.liturgy(
                      semanticLabel: l10n.liturgyLoading,
                    ),
                    error: (error, _) {
                      final isLiturgyUnavailable =
                          error is LiturgyException && error.isLiturgyUnavailable;
                      final isInvalidRequest =
                          error is LiturgyException && error.isInvalidRequest;
                      if (isInvalidRequest) {
                        assert(() {
                          debugPrint(
                            'Liturgy INVALID_REQUEST (${error.statusCode}): '
                            '${error.message ?? error}',
                          );
                          return true;
                        }());
                      }
                      return ChapelErrorState(
                        title: l10n.liturgyUnavailableTitle,
                        body: isLiturgyUnavailable
                            ? l10n.liturgyNotYetAvailableBody
                            : l10n.mobileGenericErrorBody,
                        retryLabel: isInvalidRequest ? null : l10n.liturgyRetry,
                        onRetry: isInvalidRequest
                            ? null
                            : () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
                        fallbackEyebrow: l10n.offlineEyebrow,
                        fallbackTitle: l10n.offlineTitle,
                        fallbackBody: l10n.offlineBody,
                        fallbackActionLabel: onOpenRosary != null ? l10n.offlineRosaryAction : null,
                        onFallback: onOpenRosary,
                      );
                    },
                    data: (liturgy) => _LiturgyContent(
                      liturgy: liturgy,
                      timeZone: timeZone,
                      scale: scale,
                      scrollController: scrollController,
                      onRefresh: () => ref.read(dailyLiturgyProvider.notifier).refresh(force: true),
                      onShareGospel: (reading) {
                        final header = reading.reference != null && reading.reference!.isNotEmpty
                            ? '${l10n.liturgyGOSPEL} (${reading.reference!})'
                            : l10n.liturgyGOSPEL;
                        final cleanText = reading.text.replaceAll(RegExp(r'\s+'), ' ').trim();
                        final cut = cleanText.length > 260 ? cleanText.lastIndexOf(' ', 260) : -1;
                        final excerpt = cleanText.length > 260
                            ? '${cleanText.substring(0, cut > 0 ? cut : 260).trim()}…'
                            : cleanText;
                        showChapelShareCardSheet(
                          context: context,
                          card: ChapelShareCard.gospel(
                            eyebrow: l10n.mobileShareCardGospelEyebrow,
                            quote: excerpt,
                            reference: reading.reference,
                            celebration: liturgy.title,
                            wordmark: 'Evangelizae',
                          ),
                          filename: 'evangelizae-evangelho.png',
                          subject: header,
                          fallbackText: '$header\n\n${reading.text}\n\n— Evangelizae',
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

enum _LiturgySectionKind { reading, prayersAndAntiphons, reflection }

class _LiturgySection {
  const _LiturgySection({
    required this.kind,
    required this.tabLabel,
    this.group,
  });

  final _LiturgySectionKind kind;
  final String tabLabel;
  final LiturgyGroup? group;
}

class _LiturgyContent extends StatefulWidget {
  const _LiturgyContent({
    required this.liturgy,
    required this.timeZone,
    required this.scale,
    required this.onRefresh,
    required this.onShareGospel,
    this.scrollController,
    this.onOpenRosary,
  });

  final DailyLiturgy liturgy;
  final String timeZone;
  final double scale;
  final ScrollController? scrollController;
  final VoidCallback onRefresh;
  final ValueChanged<LiturgyReading> onShareGospel;
  final VoidCallback? onOpenRosary;

  @override
  State<_LiturgyContent> createState() => _LiturgyContentState();
}

class _LiturgyContentState extends State<_LiturgyContent> {
  int _selectedIndex = 0;

  @override
  void didUpdateWidget(covariant _LiturgyContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liturgy.date != widget.liturgy.date) {
      _selectedIndex = 0;
    }
  }

  void _selectSection(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    final controller = widget.scrollController;
    if (controller != null && controller.hasClients && controller.offset > 0) {
      final duration = chapelMotion(context, 180);
      if (duration == Duration.zero) {
        controller.jumpTo(0);
      } else {
        controller.animateTo(
          0,
          duration: duration,
          curve: AppTheme.sacredCurve,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final liturgy = widget.liturgy;
    final scale = widget.scale;

    final hasCollect = liturgy.collect != null && liturgy.collect!.trim().isNotEmpty;
    final hasOfferings = liturgy.offerings != null && liturgy.offerings!.trim().isNotEmpty;
    final hasCommunion = liturgy.communion != null && liturgy.communion!.trim().isNotEmpty;
    final hasPresidentialPrayers = hasCollect || hasOfferings || hasCommunion;

    final entranceAntiphon = liturgy.antiphons?.entrance;
    final communionAntiphon = liturgy.antiphons?.communion;
    final hasEntranceAntiphon = entranceAntiphon != null && entranceAntiphon.trim().isNotEmpty;
    final hasCommunionAntiphon = communionAntiphon != null && communionAntiphon.trim().isNotEmpty;
    final hasAntiphons = hasEntranceAntiphon || hasCommunionAntiphon;

    final preferredGospel = selectPreferredGospelFromLiturgy(liturgy);
    var gospelEmitted = false;
    final sections = <_LiturgySection>[];
    for (final group in liturgy.groups) {
      if (group.kind == ReadingKind.gospel) {
        if (!gospelEmitted && preferredGospel != null) {
          gospelEmitted = true;
          sections.add(
            _LiturgySection(
              kind: _LiturgySectionKind.reading,
              tabLabel: _tabLabel(l10n, ReadingKind.gospel),
              group: LiturgyGroup(
                kind: ReadingKind.gospel,
                items: [preferredGospel],
              ),
            ),
          );
        }
      } else {
        sections.add(
          _LiturgySection(
            kind: _LiturgySectionKind.reading,
            tabLabel: _tabLabel(l10n, group.kind),
            group: group,
          ),
        );
      }
    }
    if (hasAntiphons || hasPresidentialPrayers) {
      sections.add(
        _LiturgySection(
          kind: _LiturgySectionKind.prayersAndAntiphons,
          tabLabel: hasPresidentialPrayers
              ? l10n.liturgyTabPrayers
              : l10n.liturgyAntiphonsEyebrow,
        ),
      );
    }
    if (liturgy.reflection != null) {
      sections.add(
        _LiturgySection(
          kind: _LiturgySectionKind.reflection,
          tabLabel: l10n.liturgyTabReflection,
        ),
      );
    }

    final activeIndex = sections.isEmpty ? 0 : _selectedIndex.clamp(0, sections.length - 1);
    final activeSection = sections.isEmpty ? null : sections[activeIndex];
    final isLastSection = sections.isNotEmpty && activeIndex == sections.length - 1;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vestmentSwatch = _liturgicalSwatch(liturgy.color, tokens, isDark: isDark);

    final colophon = switch (liturgy.source.freshness) {
      LiturgyFreshness.live => l10n.liturgySourceLiveCompact(
          liturgy.source.provider,
          _formatTime(liturgy.source.fetchedAt, widget.timeZone),
        ),
      LiturgyFreshness.cached => l10n.liturgySourceCachedCompact(
          liturgy.source.provider,
          _formatTime(liturgy.source.fetchedAt, widget.timeZone),
        ),
      LiturgyFreshness.embedded => l10n.liturgySourceEmbeddedCompact(
          liturgy.source.provider,
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Lightweight celebration header directly on the paper
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: vestmentSwatch,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      liturgy.title,
                      style: TextStyle(
                        fontFamily: 'Source Serif 4',
                        fontSize: 16.5,
                        fontWeight: const FontWeight(600),
                        height: 1.3,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatCelebrationDate(liturgy.date)} · ${_liturgicalColorLabel(l10n, liturgy.color)}',
                      style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Compact recessed offline banner only for embedded fallback pack
        if (liturgy.source.freshness == LiturgyFreshness.embedded) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.paperDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.rule),
            ),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  l10n.liturgyOfflineCompactNotice(_formatIsoDate(liturgy.date)),
                  style: textTheme.bodySmall?.copyWith(color: tokens.ink),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  ),
                  onPressed: widget.onRefresh,
                  icon: const Icon(Icons.sync_rounded, size: 17),
                  label: Text(l10n.mobileLiturgySyncOnlineAction),
                ),
              ],
            ),
          ),
        ],

        // Single-row horizontal missal section tabs
        if (sections.length > 1) ...[
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < sections.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _SectionTabChip(
                    label: sections[i].tabLabel,
                    selected: i == activeIndex,
                    onTap: () => _selectSection(i),
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 20),

        // Active focused section
        if (activeSection != null)
          switch (activeSection.kind) {
            _LiturgySectionKind.reading => _ReadingGroupSection(
                group: activeSection.group!,
                scale: scale,
                onShareGospel: activeSection.group!.kind == ReadingKind.gospel
                    ? widget.onShareGospel
                    : null,
              ),
            _LiturgySectionKind.prayersAndAntiphons => _PrayersAndAntiphonsSection(
                hasPresidentialPrayers: hasPresidentialPrayers,
                entranceAntiphon: hasEntranceAntiphon ? entranceAntiphon : null,
                collect: hasCollect ? liturgy.collect : null,
                offerings: hasOfferings ? liturgy.offerings : null,
                communionAntiphon: hasCommunionAntiphon ? communionAntiphon : null,
                communion: hasCommunion ? liturgy.communion : null,
                scale: scale,
              ),
            _LiturgySectionKind.reflection => _ReflectionSection(
                reflection: liturgy.reflection!,
                scale: scale,
              ),
          },

        // Quiet step-through navigation & Rosary link
        const SizedBox(height: 12),
        const ChapelRuleOrnament(),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            if (activeIndex > 0)
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onPressed: () => _selectSection(activeIndex - 1),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(l10n.liturgyPreviousSection),
              ),
            if (activeIndex < sections.length - 1)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: tokens.rule),
                  foregroundColor: tokens.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: () => _selectSection(activeIndex + 1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.liturgyNextSection(sections[activeIndex + 1].tabLabel),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            if (isLastSection && widget.onOpenRosary != null)
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onPressed: widget.onOpenRosary,
                icon: const Icon(Icons.spa_outlined, size: 18),
                label: Text(l10n.rosaryPrayTodayAction),
              ),
          ],
        ),

        // Quiet single-line provenance colophon
        const SizedBox(height: 24),
        const Divider(height: 1),
        const SizedBox(height: 12),
        Text(
          colophon,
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

  static String _tabLabel(AppLocalizations l10n, ReadingKind kind) => switch (kind) {
        ReadingKind.firstReading => l10n.liturgyTabFirstReading,
        ReadingKind.psalm => l10n.liturgyTabPsalm,
        ReadingKind.secondReading => l10n.liturgyTabSecondReading,
        ReadingKind.gospel => l10n.liturgyTabGospel,
        ReadingKind.extra => l10n.liturgyTabExtra,
      };

  static String _liturgicalColorLabel(AppLocalizations l10n, LiturgicalColor color) =>
      switch (color) {
        LiturgicalColor.green => l10n.liturgyColorGreen,
        LiturgicalColor.white => l10n.liturgyColorWhite,
        LiturgicalColor.red => l10n.liturgyColorRed,
        LiturgicalColor.purple => l10n.liturgyColorPurple,
        LiturgicalColor.rose => l10n.liturgyColorRose,
      };

  Color _liturgicalSwatch(
    LiturgicalColor color,
    ChapelTokens tokens, {
    required bool isDark,
  }) =>
      switch (color) {
        LiturgicalColor.green => tokens.success,
        LiturgicalColor.white => tokens.brass,
        LiturgicalColor.red => tokens.oxblood,
        LiturgicalColor.purple =>
          isDark ? const Color(0xFFA99BC4) : const Color(0xFF5C4A72),
        LiturgicalColor.rose =>
          isDark ? const Color(0xFFDF858A) : const Color(0xFF9E475B),
      };

  static const _monthsPt = <String>[
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  String _formatCelebrationDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return date;
    final day = int.tryParse(parts[2]);
    final month = int.tryParse(parts[1]);
    if (day == null || month == null || month < 1 || month > 12) return date;
    return '$day de ${_monthsPt[month - 1]}';
  }

  String _formatIsoDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return date;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  String _formatTime(String iso, String timeZone) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final parts = getDatePartsInTimeZone(parsed, timeZone: timeZone);
    final hh = parts.hour.toString().padLeft(2, '0');
    final mm = parts.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _SectionTabChip extends StatelessWidget {
  const _SectionTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? tokens.oxblood : tokens.paperRaised,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? tokens.oxblood : tokens.rule,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Align(
                alignment: Alignment.center,
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: Text(
                  label,
                  style: textTheme.bodySmall?.copyWith(
                    color: selected ? tokens.onOxblood : tokens.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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

String _normalizeLabel(String raw) {
  const map = <String, String>{
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
  };
  final buffer = StringBuffer();
  for (final rune in raw.toLowerCase().trim().runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

bool _isRedundantReadingTitle(String title, ReadingKind kind, String groupLabel) {
  final normalized = _normalizeLabel(title);
  if (normalized.isEmpty) return true;
  if (normalized == _normalizeLabel(groupLabel)) return true;
  const redundantByKind = <ReadingKind, Set<String>>{
    ReadingKind.firstReading: {'primeira leitura', '1ª leitura', '1a leitura'},
    ReadingKind.psalm: {'salmo', 'salmo responsorial'},
    ReadingKind.secondReading: {'segunda leitura', '2ª leitura', '2a leitura'},
    ReadingKind.gospel: {'evangelho'},
    ReadingKind.extra: {'outros', 'outros textos'},
  };
  return redundantByKind[kind]?.contains(normalized) ?? false;
}

bool _endsWithLiturgicalAcclamation(String text) {
  final normalized = _normalizeLabel(text);
  return normalized.endsWith('palavra do senhor.') ||
      normalized.endsWith('palavra da salvacao.');
}

class _ReadingGroupSection extends StatelessWidget {
  const _ReadingGroupSection({
    required this.group,
    required this.scale,
    this.onShareGospel,
  });

  final LiturgyGroup group;
  final double scale;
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
        for (var i = 0; i < group.items.length; i++) ...[
          if (i > 0) const Divider(height: 28),
          Builder(
            builder: (context) {
              final reading = group.items[i];
              final hasCustomTitle =
                  !_isRedundantReadingTitle(reading.title, group.kind, groupLabel);
              final hasRef = reading.reference != null && reading.reference!.isNotEmpty;
              final showReadingAcclamation =
                  (group.kind == ReadingKind.firstReading ||
                      group.kind == ReadingKind.secondReading) &&
                  !_endsWithLiturgicalAcclamation(reading.text);
              final showGospelAcclamation =
                  group.kind == ReadingKind.gospel &&
                  !_endsWithLiturgicalAcclamation(reading.text);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasCustomTitle) ...[
                    if (hasRef) ...[
                      Text(
                        reading.reference!,
                        style: TextStyle(
                          fontFamily: 'Source Sans 3',
                          fontSize: 13.5 * scale,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: tokens.seasonAccent,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      reading.title,
                      style: TextStyle(
                        fontFamily: 'Source Serif 4',
                        fontSize: 15.5 * scale,
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                        color: tokens.mutedInk,
                      ),
                    ),
                  ] else if (hasRef) ...[
                    Text(
                      reading.reference!,
                      style: TextStyle(
                        fontFamily: 'Source Serif 4',
                        fontSize: 16.5 * scale,
                        fontWeight: const FontWeight(600),
                        color: tokens.seasonAccent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (group.kind == ReadingKind.psalm)
                    _PsalmBody(reading: reading, scale: scale)
                  else
                    _ProseReadingBody(
                      reading: reading,
                      kindName: readingKindNames[group.kind]!,
                      scale: scale,
                    ),
                  if (showReadingAcclamation) ...[
                    const SizedBox(height: 14),
                    Text.rich(
                      TextSpan(
                        style: textTheme.bodySmall?.copyWith(fontSize: 13.5 * scale),
                        children: [
                          TextSpan(
                            text: '— ${l10n.liturgyWordOfTheLord}  ',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: tokens.mutedInk,
                            ),
                          ),
                          TextSpan(
                            text: l10n.liturgyThanksBeToGod,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (showGospelAcclamation) ...[
                    const SizedBox(height: 14),
                    Text.rich(
                      TextSpan(
                        style: textTheme.bodySmall?.copyWith(fontSize: 13.5 * scale),
                        children: [
                          TextSpan(
                            text: '— ${l10n.liturgyWordOfSalvation}  ',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: tokens.mutedInk,
                            ),
                          ),
                          TextSpan(
                            text: l10n.liturgyGloryToYouLord,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _PrayersAndAntiphonsSection extends StatelessWidget {
  const _PrayersAndAntiphonsSection({
    required this.hasPresidentialPrayers,
    required this.scale,
    this.entranceAntiphon,
    this.collect,
    this.offerings,
    this.communionAntiphon,
    this.communion,
  });

  final bool hasPresidentialPrayers;
  final double scale;
  final String? entranceAntiphon;
  final String? collect;
  final String? offerings;
  final String? communionAntiphon;
  final String? communion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = <(String, String, bool)>[
      if (entranceAntiphon != null) (l10n.liturgyEntranceAntiphon, entranceAntiphon!, true),
      if (collect != null) (l10n.liturgyCollect, collect!, false),
      if (offerings != null) (l10n.liturgyOfferings, offerings!, false),
      if (communionAntiphon != null) (l10n.liturgyCommunionAntiphon, communionAntiphon!, true),
      if (communion != null) (l10n.liturgyCommunion, communion!, false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelEyebrow(
          hasPresidentialPrayers ? l10n.liturgyPrayersEyebrow : l10n.liturgyAntiphonsEyebrow,
        ),
        const SizedBox(height: 14),
        ChapelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const Divider(height: 28),
                _PrayerBlock(
                  label: entries[i].$1,
                  text: entries[i].$2,
                  scale: scale,
                  isAntiphon: entries[i].$3,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReflectionSection extends StatelessWidget {
  const _ReflectionSection({
    required this.reflection,
    required this.scale,
  });

  final LiturgyReflection reflection;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final paragraphs = formatLiturgyParagraphs(reflection.text, 'FIRST_READING');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelEyebrow(l10n.liturgyReflection, accent: true),
        const SizedBox(height: 14),
        ChapelPanel(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < paragraphs.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i < paragraphs.length - 1 ? 12 : 0),
                  child: Text(
                    paragraphs[i],
                    style: textTheme.bodyLarge?.copyWith(
                      fontFamily: 'Source Serif 4',
                      fontSize: 17 * scale,
                      height: 1.74,
                    ),
                  ),
                ),
              const Divider(height: 24),
              Text(
                reflection.reference != null
                    ? '${reflection.attribution} · ${reflection.reference}'
                    : reflection.attribution,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

List<String> _splitPsalmStanzaLines(String cleanStanza) {
  final primary = cleanStanza
      .split(RegExp(r'\s*/\s*|\n|\s+—\s+'))
      .map((line) => line.replaceFirst(RegExp(r'^—\s*'), '').trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (primary.length > 1) return primary;
  if (primary.isEmpty) return const [];
  final clauses = primary.first
      .split(RegExp(r'(?<=[.!?;])\s+'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  return clauses.isNotEmpty ? clauses : primary;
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

    final verseStyle = textTheme.bodyLarge!.copyWith(
      fontFamily: 'Source Serif 4',
      fontSize: 17 * scale,
      height: 1.7,
      color: tokens.ink,
    );
    final cueStyle = TextStyle(
      fontFamily: 'Source Sans 3',
      fontSize: 13 * scale,
      fontWeight: FontWeight.w700,
      color: tokens.seasonAccent,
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
                        Text.rich(
                          TextSpan(
                            style: verseStyle.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.6,
                            ),
                            children: [
                              TextSpan(
                                text: 'R. ',
                                style: TextStyle(
                                  fontFamily: 'Source Sans 3',
                                  fontWeight: FontWeight.w700,
                                  color: tokens.seasonAccent,
                                ),
                              ),
                              TextSpan(text: psalm.refrain!),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
        for (final rawStanza in psalm.stanzas) ...[
          Builder(
            builder: (context) {
              final hasCue = RegExp(r'\s*–\s*R\.$', caseSensitive: false).hasMatch(rawStanza);
              final cleanStanza = rawStanza
                  .replaceFirst(RegExp(r'\s*–\s*R\.$', caseSensitive: false), '')
                  .trim();
              final lines = _splitPsalmStanzaLines(cleanStanza);

              if (lines.isEmpty) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.only(left: 14),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: tokens.rule, width: 1.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          left: i == 0 ? 0 : 10,
                          top: i == 0 ? 0 : 2,
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: verseStyle,
                            children: [
                              TextSpan(text: lines[i]),
                              if (hasCue && i == lines.length - 1)
                                TextSpan(text: '  – R.', style: cueStyle),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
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
          height: 1.78,
          color: tokens.ink,
        );
    final cleanedText = reading.text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAllMapped(
          RegExp(r'(^|\n)[ \t]*([⁰¹²³⁴⁵⁶⁷⁸⁹]+|\d{1,3}[a-d]{0,3})[ \t]*\n[ \t]*'),
          (m) => '${m.group(1)}${m.group(2)} ',
        )
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ');
    final paragraphs = formatLiturgyParagraphs(cleanedText, kindName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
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
    final segments = tokenizeLiturgyVerseMarkers(paragraph, reference);
    final verseFontSize = (baseStyle.fontSize ?? 17.5) * 0.54;
    final verseLift = (baseStyle.fontSize ?? 17.5) * 0.36;
    var afterVerse = false;

    for (final segment in segments) {
      if (segment.type == 'verse') {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.aboveBaseline,
            baseline: TextBaseline.alphabetic,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: verseLift,
                left: spans.isEmpty ? 0 : 2.0,
                right: 2.5,
              ),
              child: Text(
                segment.value,
                style: TextStyle(
                  fontFamily: 'Source Sans 3',
                  fontSize: verseFontSize,
                  fontWeight: FontWeight.w500,
                  height: 1.0,
                  color: tokens.mutedInk,
                ),
              ),
            ),
          ),
        );
        afterVerse = true;
      } else {
        final value = afterVerse ? segment.value.replaceFirst(RegExp(r'^ '), '') : segment.value;
        afterVerse = false;
        if (value.isEmpty) continue;
        for (final q in tokenizeLiturgyQuotes(value)) {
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
    this.isAntiphon = false,
  });

  final String label;
  final String text;
  final double scale;
  final bool isAntiphon;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final paragraphs = formatLiturgyParagraphs(text, 'PRAYER');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: isAntiphon ? tokens.seasonAccent : tokens.mutedInk,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < paragraphs.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i < paragraphs.length - 1 ? 10 : 0),
            child: Text(
              paragraphs[i],
              style: textTheme.bodyLarge?.copyWith(
                fontFamily: 'Source Serif 4',
                fontSize: 16.5 * scale,
                height: 1.72,
              ),
            ),
          ),
      ],
    );
  }
}
