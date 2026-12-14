import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

Future<void> showIntentionsBookSheet(BuildContext context) {
  final tokens = ChapelTokens.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: tokens.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => const _IntentionsBookSheet(),
  );
}

class _IntentionsBookSheet extends ConsumerStatefulWidget {
  const _IntentionsBookSheet();

  @override
  ConsumerState<_IntentionsBookSheet> createState() => _IntentionsBookSheetState();
}

class _IntentionsBookSheetState extends ConsumerState<_IntentionsBookSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _editEntry(BuildContext context, PersonalIntention entry) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _EditIntentionDialog(initialText: entry.text),
    );
    if (result != null && result.isNotEmpty) {
      ref.read(intentionsBookProvider.notifier).edit(entry.id, result);
    }
  }

  void _add() {
    final l10n = AppLocalizations.of(context);
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final added = ref.read(intentionsBookProvider.notifier).add(text);
    if (added) {
      _controller.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.mobileIntentionsBookFullSnack)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final book = ref.watch(intentionsBookProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.mobileIntentionsBookTitle, style: textTheme.titleLarge),
                ),
                IconButton(
                  tooltip: l10n.commonClose,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: tokens.mutedInk),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: book.intentions.isEmpty
                  ? Text(
                      l10n.mobileIntentionsBookEmptyBody,
                      style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: book.intentions.length,
                      itemBuilder: (context, i) {
                        final entry = book.intentions[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
                            decoration: BoxDecoration(
                              color: tokens.paperRaised,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: entry.isPinned ? tokens.seasonAccent : tokens.rule,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(entry.text, style: textTheme.bodyMedium),
                                const SizedBox(height: 4),
                                Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      tooltip: entry.isPinned
                                          ? l10n.mobileIntentionsBookUnpinTooltip
                                          : l10n.mobileIntentionsBookPinTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      onPressed: () {
                                        final notifier = ref.read(intentionsBookProvider.notifier);
                                        if (entry.isPinned) {
                                          notifier.unpin(entry.id);
                                        } else {
                                          notifier.pin(entry.id);
                                        }
                                      },
                                      icon: Icon(
                                        entry.isPinned
                                            ? Icons.push_pin
                                            : Icons.push_pin_outlined,
                                        size: 20,
                                        color: entry.isPinned
                                            ? tokens.seasonAccent
                                            : tokens.mutedInk,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l10n.mobileIntentionsBookEditTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      onPressed: () => _editEntry(context, entry),
                                      icon: Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: tokens.mutedInk,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: l10n.mobileIntentionsBookRemoveTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      onPressed: () => ref
                                          .read(intentionsBookProvider.notifier)
                                          .remove(entry.id),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: tokens.mutedInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              maxLength: intentionTextMaxLength,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                hintText: l10n.mobileIntentionsBookAddHint,
                filled: true,
                fillColor: tokens.paperRaised,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: tokens.rule),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: tokens.rule),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ChapelPrimaryButton(
              label: l10n.mobileIntentionsBookAddAction,
              onPressed: _add,
            ),
          ],
        ),
      ),
    );
  }
}

class _EditIntentionDialog extends StatefulWidget {
  const _EditIntentionDialog({required this.initialText});

  final String initialText;

  @override
  State<_EditIntentionDialog> createState() => _EditIntentionDialogState();
}

class _EditIntentionDialogState extends State<_EditIntentionDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.mobileIntentionsBookEditTitle),
      content: TextField(
        controller: _controller,
        maxLength: intentionTextMaxLength,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty || text.length > intentionTextMaxLength) return;
            Navigator.of(context).pop(text);
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
