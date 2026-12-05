import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the in-progress Rosary map without losing session state.
/// Tapping any already-visited step (`index <= furthestStepIndex`) jumps
/// to it cleanly.
Future<void> showRosaryMapSheet({
  required BuildContext context,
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
      steps: steps,
      currentStepIndex: currentStepIndex,
      furthestStepIndex: furthestStepIndex,
      onJumpTo: onJumpTo,
    ),
  );
}

class _RosaryMapSheet extends StatelessWidget {
  const _RosaryMapSheet({
    required this.steps,
    required this.currentStepIndex,
    required this.furthestStepIndex,
    required this.onJumpTo,
  });

  final List<RosaryStep> steps;
  final int currentStepIndex;
  final int furthestStepIndex;
  final ValueChanged<int> onJumpTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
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
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                itemCount: steps.length,
                separatorBuilder: (context, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final step = steps[index];
                  final isCurrent = index == currentStepIndex;
                  final isReachable = index <= furthestStepIndex;
                  final isDone = index < currentStepIndex;

                  return ListTile(
                    enabled: isReachable,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: isCurrent
                          ? tokens.oxblood
                          : isDone
                              ? tokens.success.withValues(alpha: 0.16)
                              : tokens.paperDeep,
                      child: Text(
                        '${step.stepNumber}',
                        style: textTheme.bodySmall?.copyWith(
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
                    onTap: isReachable
                        ? () {
                            onJumpTo(index);
                            Navigator.of(context).pop();
                          }
                        : null,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
