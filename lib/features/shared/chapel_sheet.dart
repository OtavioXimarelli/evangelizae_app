import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/chapel_tokens.dart';
import 'chapel_page_scaffold.dart';

/// Shared bottom sheet wrapper for all Evangelizae modal sheets:
/// drag handle, 21.6dp top radius, `paperRaised` background, safe area,
/// 90% max height, keyboard-aware insets, and consistent header + close button.
Future<T?> showChapelSheet<T>({
  required BuildContext context,
  required String title,
  String? eyebrow,
  bool eyebrowAccent = true,
  String? subtitle,
  WidgetBuilder? builder,
  Widget Function(BuildContext context, ScrollController scrollController)?
      scrollableBuilder,
  WidgetBuilder? footerBuilder,
  double maxHeightFraction = 0.90,
  double initialChildSize = 0.80,
  double minChildSize = 0.48,
  bool showHeaderDivider = true,
  bool keyboardAware = true,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
}) {
  assert(
    (builder == null) != (scrollableBuilder == null),
    'Provide either builder or scrollableBuilder, not both.',
  );

  final tokens = ChapelTokens.of(context);
  final maxHeight = MediaQuery.sizeOf(context).height * maxHeightFraction;

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: tokens.paperRaised,
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 640),
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(21.6)),
      side: BorderSide(color: tokens.rule),
    ),
    builder: (sheetContext) {
      final sheetTokens = ChapelTokens.of(sheetContext);
      final bottomInset =
          keyboardAware ? MediaQuery.viewInsetsOf(sheetContext).bottom : 0.0;

      Widget buildChrome({
        required Widget body,
        Widget? footer,
      }) {
        return Column(
          mainAxisSize:
              scrollableBuilder != null ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetTokens.rule,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            _ChapelSheetHeader(
              eyebrow: eyebrow,
              eyebrowAccent: eyebrowAccent,
              title: title,
              subtitle: subtitle,
            ),
            if (showHeaderDivider) const Divider(height: 1),
            body,
            ?footer,
          ],
        );
      }

      if (scrollableBuilder != null) {
        final normalizedInitial =
            (initialChildSize / maxHeightFraction).clamp(0.35, 1.0);
        final normalizedMin =
            (minChildSize / maxHeightFraction).clamp(0.25, normalizedInitial);
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: DraggableScrollableSheet(
            initialChildSize: normalizedInitial,
            minChildSize: normalizedMin,
            maxChildSize: 1.0,
            expand: false,
            builder: (innerContext, scrollController) => buildChrome(
              body: Expanded(
                child: scrollableBuilder(innerContext, scrollController),
              ),
              footer: footerBuilder?.call(innerContext),
            ),
          ),
        );
      }

      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: buildChrome(
          body: Flexible(
            child: SingleChildScrollView(
              padding: contentPadding,
              child: builder!(sheetContext),
            ),
          ),
          footer: footerBuilder?.call(sheetContext),
        ),
      );
    },
  );
}

class _ChapelSheetHeader extends StatelessWidget {
  const _ChapelSheetHeader({
    required this.eyebrow,
    required this.eyebrowAccent,
    required this.title,
    required this.subtitle,
  });

  final String? eyebrow;
  final bool eyebrowAccent;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                  ChapelEyebrow(eyebrow!, accent: eyebrowAccent),
                  const SizedBox(height: 6),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: textTheme.titleLarge?.copyWith(
                      fontFamily: 'Source Serif 4',
                      color: tokens.ink,
                    ),
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.commonClose,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, color: tokens.mutedInk),
          ),
        ],
      ),
    );
  }
}

/// Option descriptor for [showChapelChoiceDialog].
class ChapelDialogAction<T> {
  const ChapelDialogAction({required this.label, required this.value});

  final String label;
  final T value;
}

/// Shared multi-option dialog following Evangelizae action conventions:
/// - Destructive action is always first (left), `danger` colored, never filled.
/// - Safe action is always last (right) and uses `FilledButton`.
Future<T?> showChapelChoiceDialog<T>({
  required BuildContext context,
  required String title,
  required String body,
  required ChapelDialogAction<T> safeAction,
  ChapelDialogAction<T>? destructiveAction,
  ChapelDialogAction<T>? neutralAction,
}) {
  return showDialog<T>(
    context: context,
    builder: (dialogContext) {
      final tokens = ChapelTokens.of(dialogContext);
      return AlertDialog(
        title: Semantics(
          header: true,
          child: Text(title),
        ),
        content: Text(body),
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actionsOverflowButtonSpacing: 8,
        actions: [
          if (destructiveAction != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: tokens.danger,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(destructiveAction.value),
              child: Text(destructiveAction.label),
            ),
          if (neutralAction != null)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(neutralAction.value),
              child: Text(neutralAction.label),
            ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(safeAction.value),
            child: Text(safeAction.label),
          ),
        ],
      );
    },
  );
}

/// Shared two-button confirmation dialog.
/// When [isDestructive] is true, [confirmLabel] is placed on the left as a
/// `danger` text button and [cancelLabel] becomes the filled safe button.
Future<bool?> showChapelConfirm({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  bool isDestructive = false,
}) {
  if (isDestructive) {
    return showChapelChoiceDialog<bool>(
      context: context,
      title: title,
      body: body,
      destructiveAction: ChapelDialogAction(label: confirmLabel, value: true),
      safeAction: ChapelDialogAction(label: cancelLabel, value: false),
    );
  }
  return showChapelChoiceDialog<bool>(
    context: context,
    title: title,
    body: body,
    neutralAction: ChapelDialogAction(label: cancelLabel, value: false),
    safeAction: ChapelDialogAction(label: confirmLabel, value: true),
  );
}

/// Shared single-line text input dialog (used for editing saved intentions).
Future<String?> showChapelInputDialog({
  required BuildContext context,
  required String title,
  required String initialValue,
  required String cancelLabel,
  required String saveLabel,
  int? maxLength,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _ChapelInputDialog(
      title: title,
      initialValue: initialValue,
      cancelLabel: cancelLabel,
      saveLabel: saveLabel,
      maxLength: maxLength,
    ),
  );
}

class _ChapelInputDialog extends StatefulWidget {
  const _ChapelInputDialog({
    required this.title,
    required this.initialValue,
    required this.cancelLabel,
    required this.saveLabel,
    this.maxLength,
  });

  final String title;
  final String initialValue;
  final String cancelLabel;
  final String saveLabel;
  final int? maxLength;

  @override
  State<_ChapelInputDialog> createState() => _ChapelInputDialogState();
}

class _ChapelInputDialogState extends State<_ChapelInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (widget.maxLength != null && text.length > widget.maxLength!) return;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Semantics(
        header: true,
        child: Text(widget.title),
      ),
      content: TextField(
        controller: _controller,
        maxLength: widget.maxLength,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _submit,
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}

/// Pre-prompt explanation sheet shown before requesting OS notification
/// permission (Android 13+, ux_polish_plan 16.1). Returns `true` only if the
/// user explicitly taps "Permitir lembrete".
Future<bool> showNotificationPrePromptSheet(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final textTheme = Theme.of(context).textTheme;
  final result = await showChapelSheet<bool>(
    context: context,
    title: l10n.mobileNotificationPrePromptTitle,
    keyboardAware: false,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.mobileNotificationPrePromptBody,
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        ChapelPrimaryButton(
          label: l10n.mobileNotificationPrePromptAllow,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
        const SizedBox(height: 10),
        ChapelSecondaryButton(
          label: l10n.mobileNotificationPrePromptLater,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
      ],
    ),
  );
  return result == true;
}
