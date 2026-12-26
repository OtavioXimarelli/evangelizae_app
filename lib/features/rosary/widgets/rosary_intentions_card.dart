import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../state/providers.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';
import '../rosary_intentions_sheet.dart';

/// Shows the intentions that will be offered in the next rosary and opens the
/// intentions sheet to add more.
class RosaryIntentionsCard extends ConsumerWidget {
  const RosaryIntentionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sessionIntentions = ref.watch(prayerSessionProvider.select((s) => s.intentions));
    final book = ref.watch(intentionsBookProvider);
    final shown = sessionIntentions.isNotEmpty
        ? sessionIntentions
        : [for (final i in book.intentions.take(3)) i.text];

    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ChapelEyebrow('Suas intenções'),
          const SizedBox(height: 10),
          if (shown.isEmpty)
            Text(
              'Ofereça este Rosário por alguém ou por algo no seu coração.',
              style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final text in shown)
                  Chip(
                    label: Text(text, overflow: TextOverflow.ellipsis),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => showRosaryIntentionsSheet(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(shown.isEmpty ? 'Adicionar intenção' : 'Gerenciar intenções'),
            ),
          ),
        ],
      ),
    );
  }
}
