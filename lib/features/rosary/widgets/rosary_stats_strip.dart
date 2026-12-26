import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

const _weekdayLetters = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

/// Quiet private journey summary: streak, total rosaries and the last 7 days.
/// Tapping it opens the private history.
class RosaryStatsStrip extends StatelessWidget {
  const RosaryStatsStrip({
    super.key,
    required this.completions,
    required this.now,
    required this.onOpenHistory,
  });

  final List<PrayerCompletion> completions;
  final DateTime now;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final stats = getPrayerStats(completions, now);
    final prayedDates = completions.map((c) => c.localDate).toSet();

    final days = <({String key, int weekday})>[
      for (var i = 6; i >= 0; i--)
        () {
          final key = getLocalDateKey(now.subtract(Duration(days: i)));
          return (key: key, weekday: DateTime.parse(key).weekday);
        }(),
    ];

    return Semantics(
      button: true,
      label:
          'Sua jornada: ${stats.consecutiveDays} dias seguidos, ${stats.totalRosariesPrayed} rosários rezados. Abrir histórico.',
      child: ChapelPressable(
        padding: const EdgeInsets.all(20),
        onTap: onOpenHistory,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ChapelEyebrow('Sua jornada'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Stat(value: '${stats.consecutiveDays}', label: 'dias seguidos'),
                  ),
                  Expanded(
                    child: _Stat(
                      value: '${stats.totalRosariesPrayed}',
                      label: 'rosários rezados',
                    ),
                  ),
                  Icon(Icons.chevron_right, color: tokens.mutedInk),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final d in days)
                    Column(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: prayedDates.contains(d.key)
                                ? tokens.seasonAccent
                                : Colors.transparent,
                            border: Border.all(
                              color: prayedDates.contains(d.key)
                                  ? tokens.seasonAccent
                                  : tokens.rule,
                              width: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _weekdayLetters[d.weekday - 1],
                          style: textTheme.labelSmall?.copyWith(color: tokens.mutedInk),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: textTheme.headlineMedium),
        Text(label, style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk)),
      ],
    );
  }
}
