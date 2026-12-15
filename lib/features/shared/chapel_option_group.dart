import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';

class ChapelOption<T> {
  const ChapelOption({required this.value, required this.label, this.subtitle});

  final T value;
  final String label;
  final String? subtitle;
}

/// Responsive "modern chapel" option selector replacing Material's
/// `SegmentedButton`. Renders an equal-width row when the viewport and text
/// scale comfortably fit, and automatically stacks full-width pills on narrow
/// (`320px`) screens or enlarged OS font scales so labels never clip (`§8`).
class ChapelOptionGroup<T> extends StatelessWidget {
  const ChapelOptionGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.semanticLabel,
  });

  final List<ChapelOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final group = LayoutBuilder(
      builder: (context, constraints) {
        final longestLabel = options.fold<int>(
          0,
          (max, item) => item.label.length > max ? item.label.length : max,
        );
        final estimatedMinRowWidth = options.length * (longestLabel * 9.0 * textScale + 44);
        final useColumn = constraints.maxWidth < estimatedMinRowWidth ||
            options.any((option) => option.subtitle != null);

        if (useColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _OptionPill<T>(
                  option: options[i],
                  isSelected: options[i].value == selected,
                  onTap: () => onSelected(options[i].value),
                  alignStart: true,
                ),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _OptionPill<T>(
                  option: options[i],
                  isSelected: options[i].value == selected,
                  onTap: () => onSelected(options[i].value),
                  alignStart: false,
                ),
              ),
            ],
          ],
        );
      },
    );
    if (semanticLabel != null) {
      return Semantics(
        container: true,
        label: semanticLabel,
        child: group,
      );
    }
    return group;
  }
}

class _OptionPill<T> extends StatelessWidget {
  const _OptionPill({
    required this.option,
    required this.isSelected,
    required this.onTap,
    required this.alignStart,
  });

  final ChapelOption<T> option;
  final bool isSelected;
  final VoidCallback onTap;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? tokens.paperDeep : tokens.paper,
        shape: StadiumBorder(
          side: BorderSide(
            color: isSelected ? tokens.oxblood : tokens.rule,
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment:
                    alignStart ? MainAxisAlignment.start : MainAxisAlignment.center,
                children: [
                  if (isSelected) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.oxblood,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: alignStart
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        Text(
                          option.label,
                          textAlign: alignStart ? TextAlign.start : TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? tokens.ink : tokens.mutedInk,
                            height: 1.25,
                          ),
                        ),
                        if (option.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            option.subtitle!,
                            style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                          ),
                        ],
                      ],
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
