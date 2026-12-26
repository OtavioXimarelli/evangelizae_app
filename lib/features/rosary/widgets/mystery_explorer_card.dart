import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/chapel_tokens.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Lets the user browse the four mysteries (defaulting to today's) and
/// expand each decade to read its scripture and fruit before praying.
class MysteryExplorerCard extends StatefulWidget {
  const MysteryExplorerCard({
    super.key,
    required this.todayMystery,
    required this.hasInProgress,
    required this.onPray,
  });

  final MysteryType todayMystery;
  final bool hasInProgress;
  final void Function(MysteryType mystery) onPray;

  @override
  State<MysteryExplorerCard> createState() => _MysteryExplorerCardState();
}

class _MysteryExplorerCardState extends State<MysteryExplorerCard> {
  late MysteryType _selected = widget.todayMystery;
  int? _expandedDecade;

  @override
  void didUpdateWidget(MysteryExplorerCard old) {
    super.didUpdateWidget(old);
    if (old.todayMystery != widget.todayMystery) {
      _selected = widget.todayMystery;
      _expandedDecade = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final group = rosaryMysteries[_selected]!;
    final isToday = _selected == widget.todayMystery;

    return ChapelPanel(
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChapelEyebrow(isToday ? l10n.rosaryTodayBadge : l10n.rosaryGateOtherTitle,
              accent: isToday),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in MysteryType.values)
                ChoiceChip(
                  label: Text(
                    m == widget.todayMystery
                        ? '${mysteryLabel(l10n, m)} · ${l10n.rosaryTodayBadge}'
                        : mysteryLabel(l10n, m),
                  ),
                  labelStyle: TextStyle(
                    color: m == _selected ? const Color(0xFFFFFAF0) : tokens.ink,
                    fontSize: 13,
                    fontWeight: m == _selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                  selected: m == _selected,
                  onSelected: (_) => setState(() {
                    _selected = m;
                    _expandedDecade = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(mysteryLabel(l10n, _selected), style: textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(group.daysPt, style: textTheme.bodySmall),
          const SizedBox(height: 16),
          for (final decade in group.decades)
            _DecadeTile(
              decade: decade,
              expanded: _expandedDecade == decade.decadeNumber,
              onToggle: () => setState(() {
                _expandedDecade =
                    _expandedDecade == decade.decadeNumber ? null : decade.decadeNumber;
              }),
            ),
          const SizedBox(height: 16),
          if (widget.hasInProgress)
            ChapelSecondaryButton(
              label: isToday ? l10n.rosaryPrayTodayAction : 'Rezar este mistério',
              onPressed: () => widget.onPray(_selected),
            )
          else
            ChapelPrimaryButton(
              label: isToday ? l10n.rosaryPrayTodayAction : 'Rezar este mistério',
              onPressed: () => widget.onPray(_selected),
            ),
        ],
      ),
    );
  }
}

class _DecadeTile extends StatelessWidget {
  const _DecadeTile({
    required this.decade,
    required this.expanded,
    required this.onToggle,
  });

  final DecadeMystery decade;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tokens.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.rule),
      ),
      child: Semantics(
        button: true,
        expanded: expanded,
        label: '${decade.decadeNumber}. ${decade.namePt}',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '${decade.decadeNumber}.',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.seasonAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        decade.namePt,
                        style: textTheme.bodyMedium?.copyWith(color: tokens.ink),
                      ),
                    ),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: tokens.mutedInk,
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: expanded
                      ? Padding(
                          padding: const EdgeInsets.only(left: 22, top: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                decade.scripturePt,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontFamily: 'Source Serif 4',
                                  fontStyle: FontStyle.italic,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Fruto do mistério',
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.seasonAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(decade.fruitPt, style: textTheme.bodyMedium),
                              if (decade.meditationPt != null &&
                                  decade.meditationPt!.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Meditação',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: tokens.seasonAccent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(decade.meditationPt!, style: textTheme.bodyMedium),
                              ],
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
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
