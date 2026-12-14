import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the local intentions sheet (up to 5 intentions per session,
/// persisted on device only).
Future<void> showRosaryIntentionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: ChapelTokens.of(context).paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _RosaryIntentionsSheet(),
  );
}

class _RosaryIntentionsSheet extends ConsumerStatefulWidget {
  const _RosaryIntentionsSheet();

  @override
  ConsumerState<_RosaryIntentionsSheet> createState() => _RosaryIntentionsSheetState();
}

class _RosaryIntentionsSheetState extends ConsumerState<_RosaryIntentionsSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    ref.read(prayerSessionProvider.notifier).addIntentionText(text);
    final added = ref.read(intentionsBookProvider.notifier).add(text);
    if (!added && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileIntentionsBookFullSnack)),
      );
    } else {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final intentions = ref.watch(prayerSessionProvider.select((s) => s.intentions));
    final book = ref.watch(intentionsBookProvider);
    final canAddMore = intentions.length < 5;
    final bookSuggestions = [
      for (final entry in book.intentions)
        if (!intentions.contains(entry.text)) entry,
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(l10n.rosaryIntentionsTitle, style: textTheme.titleLarge)),
              IconButton(
                tooltip: l10n.commonClose,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, color: tokens.mutedInk),
              ),
            ],
          ),
          Text(l10n.rosaryIntentionsHint, style: textTheme.bodySmall),
          const SizedBox(height: 16),
          if (intentions.isNotEmpty) ...[
            for (var i = 0; i < intentions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: tokens.paperRaised,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.rule),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(intentions[i], style: textTheme.bodyMedium)),
                      IconButton(
                        tooltip: l10n.rosaryRemoveIntention(i + 1),
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () =>
                            ref.read(prayerSessionProvider.notifier).removeIntentionAt(i),
                        icon: Icon(Icons.close, size: 18, color: tokens.mutedInk),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
          if (canAddMore && bookSuggestions.isNotEmpty) ...[
            Text(
              l10n.mobileIntentionsBookFromBookLabel,
              style: textTheme.labelSmall?.copyWith(color: tokens.mutedInk),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in bookSuggestions.take(5))
                  ActionChip(
                    avatar: Icon(Icons.add, size: 16, color: tokens.seasonAccent),
                    label: Text(
                      entry.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: () =>
                        ref.read(prayerSessionProvider.notifier).addIntentionText(entry.text),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (canAddMore) ...[
            TextField(
              controller: _controller,
              maxLength: 140,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: l10n.rosaryIntentionPlaceholder,
                filled: true,
                fillColor: tokens.paperRaised,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: tokens.rule),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: tokens.rule),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ChapelPrimaryButton(
              label: l10n.rosaryAddIntention,
              onPressed: _submit,
            ),
          ] else
            Text(
              l10n.rosaryIntentionLimit,
              style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
            ),
        ],
      ),
    );
  }
}
