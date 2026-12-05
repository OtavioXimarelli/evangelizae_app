import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the structured Rosary Ring & Decade Map without losing session state.
/// Groups the sequence into Opening, Decades/Groups, and Closing, expanding
/// the active section automatically while keeping visited steps 1 tap away.
Future<void> showRosaryMapSheet({
  required BuildContext context,
  required DevotionType devotion,
  required List<RosaryStep> steps,
  required int currentStepIndex,
  required int furthestStepIndex,
  required ValueChanged<int> onJumpTo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ChapelTokens.of(context).paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _RosaryMapSheet(
      devotion: devotion,
      steps: steps,
      currentStepIndex: currentStepIndex,
      furthestStepIndex: furthestStepIndex,
      onJumpTo: onJumpTo,
    ),
  );
}

class _MapSectionData {
  const _MapSectionData({
    required this.key,
    required this.title,
    required this.shortBadge,
    required this.indices,
    this.decadeNumber,
  });

  final String key;
  final String title;
  final String shortBadge;
  final List<int> indices;
  final int? decadeNumber;

  int get firstIndex => indices.first;
  int get lastIndex => indices.last;
}

class _RosaryMapSheet extends StatefulWidget {
  const _RosaryMapSheet({
    required this.devotion,
    required this.steps,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.onJumpTo,
  });

  final DevotionType devotion;
  final List<RosaryStep> steps;
  final int currentStepIndex;
  final int furthestStepIndex;
  final ValueChanged<int> onJumpTo;

  @override
  State<_RosaryMapSheet> createState() => _RosaryMapSheetState();
}

class _RosaryMapSheetState extends State<_RosaryMapSheet> {
  late String _expandedKey;

  @override
  void initState() {
    super.initState();
    _expandedKey = _sectionKeyForStep(widget.steps[widget.currentStepIndex]);
  }

  String _sectionKeyForStep(RosaryStep step) {
    final progress = getRosaryProgress(step, widget.devotion);
    return switch (progress.phase) {
      RosaryPhase.opening => 'opening',
      RosaryPhase.decades => 'decade-${progress.decadeNumber ?? 1}',
      RosaryPhase.closing => 'closing',
    };
  }

  List<_MapSectionData> _buildSections(AppLocalizations l10n) {
    final buckets = <String, List<int>>{};
    final order = <String>[];
    final decadeNumbers = <String, int?>{};
    final mysteryNames = <String, String?>{};

    for (var i = 0; i < widget.steps.length; i++) {
      final step = widget.steps[i];
      final key = _sectionKeyForStep(step);
      if (!buckets.containsKey(key)) {
        buckets[key] = <int>[];
        order.add(key);
        final progress = getRosaryProgress(step, widget.devotion);
        decadeNumbers[key] = progress.decadeNumber;
        mysteryNames[key] = step.mystery?.namePt;
      }
      buckets[key]!.add(i);
    }

    return [
      for (final key in order)
        _MapSectionData(
          key: key,
          decadeNumber: decadeNumbers[key],
          shortBadge: key == 'opening'
              ? '✣'
              : key == 'closing'
                  ? '✦'
                  : '${decadeNumbers[key]}',
          title: key == 'opening'
              ? l10n.rosaryPhaseOpening
              : key == 'closing'
                  ? l10n.rosaryPhaseClosing
                  : widget.devotion == DevotionType.lagrimas
                      ? l10n.rosaryGroupLabel(decadeNumbers[key] ?? 1)
                      : mysteryNames[key] != null
                          ? l10n.rosaryRingDecadeLabel(
                              decadeNumbers[key] ?? 1,
                              mysteryNames[key]!,
                            )
                          : l10n.rosaryDecadeLabel(decadeNumbers[key] ?? 1),
          indices: buckets[key]!,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sections = _buildSections(l10n);

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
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
                        ChapelEyebrow(l10n.rosaryMapEyebrow, accent: true),
                        const SizedBox(height: 6),
                        Text(l10n.rosaryMapTitle, style: textTheme.titleLarge),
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
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                children: [
                  // Interactive Rosary Ring / Crown medallion overview
                  Semantics(
                    container: true,
                    label: l10n.rosaryRingLabel,
                    child: ChapelPanel(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.rosaryRingLabel.toUpperCase(),
                            style: textTheme.labelSmall?.copyWith(color: tokens.seasonAccent),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final section in sections)
                                _RingMedallion(
                                  section: section,
                                  currentStepIndex: widget.currentStepIndex,
                                  furthestStepIndex: widget.furthestStepIndex,
                                  isExpanded: _expandedKey == section.key,
                                  semanticLabel: section.key == 'opening'
                                      ? l10n.rosaryRingCrossLabel
                                      : section.title,
                                  onTap: () {
                                    setState(() => _expandedKey = section.key);
                                    if (section.key == 'opening' &&
                                        section.firstIndex <= widget.furthestStepIndex) {
                                      widget.onJumpTo(0);
                                      Navigator.of(context).pop();
                                    }
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Expandable Phase & Decade sections
                  for (final section in sections) ...[
                    _SectionAccordion(
                      section: section,
                      steps: widget.steps,
                      currentStepIndex: widget.currentStepIndex,
                      furthestStepIndex: widget.furthestStepIndex,
                      expanded: _expandedKey == section.key,
                      onToggle: () => setState(
                        () => _expandedKey = _expandedKey == section.key ? '' : section.key,
                      ),
                      onJumpTo: (index) {
                        widget.onJumpTo(index);
                        Navigator.of(context).pop();
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RingMedallion extends StatelessWidget {
  const _RingMedallion({
    required this.section,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.isExpanded,
    required this.semanticLabel,
    required this.onTap,
  });

  final _MapSectionData section;
  final int currentStepIndex;
  final int furthestStepIndex;
  final bool isExpanded;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final containsCurrent =
        currentStepIndex >= section.firstIndex && currentStepIndex <= section.lastIndex;
    final isCompleted = currentStepIndex > section.lastIndex;
    final isReachable = section.firstIndex <= furthestStepIndex;

    final fill = containsCurrent
        ? tokens.oxblood
        : isCompleted
            ? tokens.seasonAccent.withValues(alpha: 0.18)
            : tokens.paper;
    final fg = containsCurrent
        ? const Color(0xFFFFFAF0)
        : isCompleted
            ? tokens.seasonAccent
            : isReachable
                ? tokens.ink
                : tokens.mutedInk;
    final border = containsCurrent
        ? tokens.oxblood
        : isExpanded
            ? tokens.seasonAccent
            : tokens.rule;

    return Semantics(
      button: true,
      selected: containsCurrent || isExpanded,
      label: semanticLabel,
      child: Material(
        color: fill,
        shape: CircleBorder(
          side: BorderSide(color: border, width: containsCurrent || isExpanded ? 1.8 : 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: ExcludeSemantics(
                child: Text(
                  section.shortBadge,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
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

class _SectionAccordion extends StatelessWidget {
  const _SectionAccordion({
    required this.section,
    required this.steps,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.expanded,
    required this.onToggle,
    required this.onJumpTo,
  });

  final _MapSectionData section;
  final List<RosaryStep> steps;
  final int currentStepIndex;
  final int furthestStepIndex;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<int> onJumpTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final containsCurrent =
        currentStepIndex >= section.firstIndex && currentStepIndex <= section.lastIndex;
    final isCompleted = currentStepIndex > section.lastIndex;

    return ChapelPanel(
      highlighted: containsCurrent,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: containsCurrent ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          containsCurrent
                              ? l10n.rosaryMapCurrent
                              : isCompleted
                                  ? l10n.rosaryMapComplete
                                  : '${steps[section.firstIndex].stepNumber}–${steps[section.lastIndex].stepNumber}',
                          style: textTheme.bodySmall?.copyWith(
                            color: containsCurrent
                                ? tokens.oxblood
                                : isCompleted
                                    ? tokens.success
                                    : tokens.mutedInk,
                            fontWeight: containsCurrent ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: tokens.mutedInk,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            for (var pos = 0; pos < section.indices.length; pos++) ...[
              if (pos > 0) const Divider(height: 1),
              _StepRowTile(
                step: steps[section.indices[pos]],
                index: section.indices[pos],
                currentStepIndex: currentStepIndex,
                furthestStepIndex: furthestStepIndex,
                onJumpTo: onJumpTo,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _StepRowTile extends StatelessWidget {
  const _StepRowTile({
    required this.step,
    required this.index,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.onJumpTo,
  });

  final RosaryStep step;
  final int index;
  final int currentStepIndex;
  final int furthestStepIndex;
  final ValueChanged<int> onJumpTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final isCurrent = index == currentStepIndex;
    final isReachable = index <= furthestStepIndex;
    final isDone = index < currentStepIndex;

    return ListTile(
      enabled: isReachable,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: CircleAvatar(
        radius: 13,
        backgroundColor: isCurrent
            ? tokens.oxblood
            : isDone
                ? tokens.success.withValues(alpha: 0.16)
                : tokens.paperDeep,
        child: Text(
          '${step.stepNumber}',
          style: textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isCurrent
                ? const Color(0xFFFFFAF0)
                : isDone
                    ? tokens.success
                    : tokens.mutedInk,
          ),
        ),
      ),
      title: Text(
        step.titlePt,
        style: textTheme.bodyMedium?.copyWith(
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
          color: isReachable ? tokens.ink : tokens.mutedInk,
        ),
      ),
      trailing: isCurrent
          ? Text(
              l10n.rosaryMapCurrent,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.oxblood,
                fontWeight: FontWeight.w700,
              ),
            )
          : isDone
              ? Text(
                  l10n.rosaryMapComplete,
                  style: textTheme.bodySmall?.copyWith(color: tokens.success),
                )
              : null,
      onTap: isReachable ? () => onJumpTo(index) : null,
    );
  }
}
