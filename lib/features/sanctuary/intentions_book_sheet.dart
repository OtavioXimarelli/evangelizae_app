import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

Future<void> showIntentionsBookSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    eyebrow: l10n.mobileIntentionsBookEyebrow,
    title: l10n.mobileIntentionsBookTitle,
    initialChildSize: 0.86,
    minChildSize: 0.55,
    scrollableBuilder: (context, controller) =>
        _IntentionsBookBody(scrollController: controller),
  );
}

class _IntentionsBookBody extends ConsumerStatefulWidget {
  const _IntentionsBookBody({required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<_IntentionsBookBody> createState() => _IntentionsBookBodyState();
}

class _IntentionsBookBodyState extends ConsumerState<_IntentionsBookBody>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _inputFocusNode = FocusNode();
  OverlayEntry? _undoOverlay;
  late final AnimationController _savedController;
  bool _justSaved = false;

  @override
  void initState() {
    super.initState();
    _savedController = AnimationController(
      vsync: this,
      duration: Duration.zero,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _justSaved = false);
        }
      });
  }

  void _clearUndoOverlay() {
    _undoOverlay?.remove();
    _undoOverlay = null;
  }

  void _showUndoToast(
    BuildContext context, {
    required String message,
    String? undoLabel,
    VoidCallback? onUndo,
  }) {
    _clearUndoOverlay();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final actionColor = isDark ? tokens.paperRaised : tokens.brassPale;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Material(
              color: tokens.ink,
              elevation: 6,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        message,
                        style: textTheme.bodyMedium?.copyWith(color: tokens.paperRaised),
                      ),
                    ),
                    if (onUndo != null && undoLabel != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: actionColor,
                          minimumSize: const Size(48, 48),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          onUndo();
                          _clearUndoOverlay();
                        },
                        child: Text(undoLabel),
                      ),
                    Semantics(
                      button: true,
                      label: 'Dispensar',
                      child: IconButton(
                        onPressed: _clearUndoOverlay,
                        icon: Icon(Icons.close, size: 18, color: tokens.paperRaised),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _undoOverlay = entry;
    overlay.insert(entry);
  }

  @override
  void dispose() {
    _clearUndoOverlay();
    _savedController.dispose();
    _controller.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _editEntry(BuildContext context, PersonalIntention entry) async {
    final l10n = AppLocalizations.of(context);
    final result = await showChapelInputDialog(
      context: context,
      title: l10n.mobileIntentionsBookEditTitle,
      initialValue: entry.text,
      cancelLabel: l10n.commonCancel,
      saveLabel: l10n.commonSave,
      maxLength: intentionTextMaxLength,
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
      if (ref.read(mobileUxProvider).hapticsEnabled) {
        ref.read(mobileUxPlatformProvider).beadTick();
      }
      final savedDuration = chapelMotion(context, 650);
      if (savedDuration == Duration.zero) {
        setState(() => _justSaved = false);
      } else {
        setState(() => _justSaved = true);
        _savedController.duration = savedDuration;
        _savedController.forward(from: 0);
      }
      final addedEntry = ref.read(intentionsBookProvider).intentions.last;
      _showUndoToast(
        context,
        message: l10n.mobileIntentionSavedSnack,
        undoLabel: l10n.commonUndo,
        onUndo: () {
          ref.read(intentionsBookProvider.notifier).remove(addedEntry.id);
        },
      );
    } else {
      _showUndoToast(
        context,
        message: l10n.mobileIntentionsBookFullSnack,
      );
    }
  }

  void _removeEntry(BuildContext context, PersonalIntention entry) {
    final l10n = AppLocalizations.of(context);
    ref.read(intentionsBookProvider.notifier).remove(entry.id);
    _showUndoToast(
      context,
      message: l10n.mobileIntentionRemovedSnack,
      undoLabel: l10n.commonUndo,
      onUndo: () {
        final notifier = ref.read(intentionsBookProvider.notifier);
        final restoredAdded = notifier.add(entry.text);
        if (restoredAdded && entry.isPinned) {
          final restored = ref.read(intentionsBookProvider).intentions.last;
          notifier.pin(restored.id);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final book = ref.watch(intentionsBookProvider);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    final scale = readerScaleFactor(readerScale);

    final content = book.intentions.isEmpty
        ? ChapelEmptyState(
            compact: true,
            title: l10n.mobileEmptyIntentionsTitle,
            body: l10n.mobileIntentionsBookEmptyBody,
            actionLabel: l10n.mobileEmptyIntentionsCta,
            onAction: () => _inputFocusNode.requestFocus(),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in book.intentions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    label: entry.text,
                    customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                      const CustomSemanticsAction(label: 'Editar'): () =>
                          _editEntry(context, entry),
                      const CustomSemanticsAction(label: 'Excluir'): () =>
                          _removeEntry(context, entry),
                    },
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
                      decoration: BoxDecoration(
                        color: tokens.paper,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: entry.isPinned
                              ? tokens.seasonAccent
                              : tokens.rule,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              entry.text,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 15 * scale,
                              ),
                            ),
                          ),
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
                                  final notifier = ref
                                      .read(intentionsBookProvider.notifier);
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
                                onPressed: () => _removeEntry(context, entry),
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
                  ),
                ),
            ],
          );

    final composer = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          focusNode: _inputFocusNode,
          maxLength: intentionTextMaxLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: l10n.mobileIntentionsBookAddHint,
            filled: true,
            fillColor: tokens.paper,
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
        Row(
          children: [
            Expanded(
              child: ChapelPrimaryButton(
                label: l10n.mobileIntentionsBookAddAction,
                onPressed: _add,
              ),
            ),
            AnimatedSwitcher(
              duration: chapelMotion(context, 220),
              child: _justSaved
                  ? Padding(
                      key: const ValueKey('saved-check'),
                      padding: const EdgeInsets.only(left: 10),
                      child: Icon(
                        Icons.check_circle_outline,
                        color: tokens.success,
                        size: 26,
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('no-check')),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 300) {
          return SingleChildScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                content,
                const SizedBox(height: 14),
                composer,
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: widget.scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: content,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: composer,
            ),
          ],
        );
      },
    );
  }
}
