import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Private prayer history (`MOBILE_PORT_GUIDE.md` §3.6): a quiet, local-only
/// list of completed prayers with the intentions offered and any personal
/// reflection written. Nothing here leaves the device.
Future<void> showPrayerHistorySheet({
  required BuildContext context,
  required List<PrayerCompletion> completions,
  VoidCallback? onStartPrayer,
}) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    eyebrow: l10n.sanctuaryLastLabel,
    title: l10n.sanctuaryStatsTitle,
    initialChildSize: 0.80,
    minChildSize: 0.48,
    scrollableBuilder: (sheetContext, controller) => _PrayerHistoryList(
      completions: completions,
      controller: controller,
      onStartPrayer: onStartPrayer == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              onStartPrayer();
            },
    ),
  );
}

class _PrayerHistoryList extends StatelessWidget {
  const _PrayerHistoryList({
    required this.completions,
    required this.controller,
    this.onStartPrayer,
  });

  final List<PrayerCompletion> completions;
  final ScrollController controller;
  final VoidCallback? onStartPrayer;

  static String formatDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final newestFirst = completions.reversed.toList();

    if (newestFirst.isEmpty) {
      return ListView(
        controller: controller,
        padding: const EdgeInsets.all(24),
        children: [
          ChapelEmptyState(
            title: l10n.sanctuaryEmptyTitle,
            body: l10n.sanctuaryEmptyBody,
            actionLabel: onStartPrayer != null ? l10n.mobileEmptyHistoryCta : null,
            onAction: onStartPrayer,
          ),
        ],
      );
    }

    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      itemCount: newestFirst.length,
      separatorBuilder: (context, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _CompletionCard(completion: newestFirst[index]),
    );
  }
}

class _CompletionCard extends ConsumerWidget {
  const _CompletionCard({required this.completion});

  final PrayerCompletion completion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);

    final title = completion.devotion == DevotionType.rosario && completion.mysteryType != null
        ? mysteryLabel(l10n, completion.mysteryType!)
        : devotionLabel(l10n, completion.devotion);
    final intentions = completion.intentions ?? const <String>[];
    final reflection = completion.reflection?.trim() ?? '';

    return MergeSemantics(
      child: ChapelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _PrayerHistoryList.formatDate(completion.localDate),
              style: textTheme.bodySmall?.copyWith(
                color: tokens.seasonAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: textTheme.titleMedium),
            if (intentions.isNotEmpty) ...[
              const SizedBox(height: 12),
              ChapelEyebrow(l10n.rosaryIntentionsTitle),
              const SizedBox(height: 8),
              for (final intention in intentions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: textTheme.bodyMedium?.copyWith(color: tokens.seasonAccent)),
                      Expanded(
                        child: Text(
                          intention,
                          style: textTheme.bodyMedium?.copyWith(fontSize: 15 * scale),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (reflection.isNotEmpty) ...[
              const SizedBox(height: 12),
              ChapelEyebrow(l10n.liturgyReflection),
              const SizedBox(height: 8),
              Text(
                reflection,
                style: textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Source Serif 4',
                  fontStyle: FontStyle.italic,
                  fontSize: 15.5 * scale,
                  height: 1.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
