import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';
import '../rosary_guide_sheet.dart';
import '../rosary_prayer_library_sheet.dart';

const _structure = <(String, String)>[
  ('Abertura', 'Sinal da Cruz, Credo, um Pai Nosso, três Ave Marias e um Glória.'),
  ('Cada dezena', 'Anuncie o mistério, reze um Pai Nosso, dez Ave Marias e o Glória com a oração de Fátima.'),
  ('Encerramento', 'Salve Rainha e a oração final.'),
];

/// "Como rezar": everything that teaches the Rosary — what it is, how it is
/// structured, and the prayers themselves — kept apart from the praying tab.
class RosaryHowToPray extends StatelessWidget {
  const RosaryHowToPray({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Aprenda a rezar o Terço e leia cada oração com calma.',
          style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => showRosaryGuideSheet(context),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: Text(l10n.rosaryGuideTrigger),
          ),
        ),
        const SizedBox(height: 8),
        const ChapelEyebrow('Passo a passo'),
        const SizedBox(height: 10),
        ChapelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < _structure.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(
                        '${i + 1}.',
                        style: textTheme.titleMedium?.copyWith(color: tokens.seasonAccent),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_structure[i].$1, style: textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(_structure[i].$2, style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        const ChapelEyebrow('Orações do Rosário'),
        const SizedBox(height: 10),
        const RosaryPrayerLibrary(),
      ],
    );
  }
}
