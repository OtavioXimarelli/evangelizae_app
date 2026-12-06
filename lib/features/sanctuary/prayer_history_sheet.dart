import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Private prayer history (`MOBILE_PORT_GUIDE.md` §3.6): a quiet, local-only
/// list of completed prayers with the intentions offered and any personal
/// reflection written. Nothing here leaves the device.
Future<void> showPrayerHistorySheet({
  required BuildContext context,
  required List<PrayerCompletion> completions,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ChapelTokens.of(context).paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _PrayerHistorySheet(completions: completions),
  );
}

class _PrayerHistorySheet extends StatelessWidget {
  const _PrayerHistorySheet({required this.completions});

  final List<PrayerCompletion> completions;

  static String formatDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final newestFirst = completions.reversed.toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, controller) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ChapelEyebrow(l10n.sanctuaryLastLabel, accent: true),
                        const SizedBox(height: 6),
                        Text(l10n.sanctuaryStatsTitle, style: textTheme.titleLarge),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: tokens.mutedInk),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: newestFirst.isEmpty
                  ? ListView(
                      controller: controller,
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(l10n.sanctuaryEmptyTitle, style: textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(
                          l10n.sanctuaryEmptyBody,
                          style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                      itemCount: newestFirst.length,
                      separatorBuilder: (context, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _CompletionCard(completion: newestFirst[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({required this.completion});

  final PrayerCompletion completion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final title = completion.devotion == DevotionType.rosario && completion.mysteryType != null
        ? mysteryLabel(l10n, completion.mysteryType!)
        : devotionLabel(l10n, completion.devotion);
    final intentions = completion.intentions ?? const <String>[];
    final reflection = completion.reflection?.trim() ?? '';

    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _PrayerHistorySheet.formatDate(completion.localDate),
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
                    Expanded(child: Text(intention, style: textTheme.bodyMedium)),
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
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
