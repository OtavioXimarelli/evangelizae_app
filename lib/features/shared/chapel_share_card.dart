import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import 'chapel_button.dart';
import 'chapel_sheet.dart';
import 'paper_grain.dart';
import 'sacred_ornament.dart';

/// Brand-styled opt-in shareable card (`RepaintBoundary` -> PNG) for either a
/// daily Gospel verse or a completed rosary/devotion summary. Never displays
/// personal intentions.
class ChapelShareCard extends StatelessWidget {
  const ChapelShareCard._gospel({
    required this._eyebrow,
    required String quote,
    this._reference,
    this._celebration,
    required this._wordmark,
  })  : _isGospel = true,
        _primaryText = quote,
        _mysteryNames = const [];

  const ChapelShareCard._rosary({
    required this._eyebrow,
    required String headline,
    required String mysteriesTitle,
    required this._mysteryNames,
    required this._wordmark,
  })  : _isGospel = false,
        _primaryText = headline,
        _reference = mysteriesTitle,
        _celebration = null;

  factory ChapelShareCard.gospel({
    required String eyebrow,
    required String quote,
    String? reference,
    String? celebration,
    required String wordmark,
  }) =>
      ChapelShareCard._gospel(
        eyebrow: eyebrow,
        quote: quote,
        reference: reference,
        celebration: celebration,
        wordmark: wordmark,
      );

  factory ChapelShareCard.rosaryCompleted({
    required String eyebrow,
    required String headline,
    required String mysteriesTitle,
    required List<String> mysteryNames,
    required String wordmark,
  }) =>
      ChapelShareCard._rosary(
        eyebrow: eyebrow,
        headline: headline,
        mysteriesTitle: mysteriesTitle,
        mysteryNames: mysteryNames,
        wordmark: wordmark,
      );

  final bool _isGospel;
  final String _eyebrow;
  final String _primaryText;
  final String? _reference;
  final String? _celebration;
  final List<String> _mysteryNames;
  final String _wordmark;

  static const _ivory = Color(0xFFF6EFE2);
  static const _ivoryMuted = Color(0xFFD6CEC0);
  static const _brassPale = Color(0xFFE7D4A7);

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final bg = _isGospel ? tokens.paper : tokens.chapel;
    final fg = _isGospel ? tokens.ink : _ivory;
    final muted = _isGospel ? tokens.mutedInk : _ivoryMuted;
    final accent = _isGospel ? tokens.seasonAccent : _brassPale;
    final borderColor =
        _isGospel ? tokens.rule : _brassPale.withValues(alpha: 0.34);
    final reference = _reference?.trim();
    final celebration = _celebration?.trim();

    return SizedBox(
      width: 360,
      height: 450,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: PaperGrainOverlay(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 18,
                      height: 1.5,
                      color: accent.withValues(alpha: 0.78),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Source Sans 3',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_isGospel) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '«$_primaryText»',
                          maxLines: 8,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Source Serif 4',
                            fontStyle: FontStyle.italic,
                            fontSize: 19,
                            height: 1.48,
                            color: fg,
                          ),
                        ),
                        if (reference != null && reference.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            reference,
                            style: TextStyle(
                              fontFamily: 'Source Sans 3',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                        if (celebration != null && celebration.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            celebration,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Source Sans 3',
                              fontSize: 12.5,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  Text(
                    _primaryText,
                    style: TextStyle(
                      fontFamily: 'Source Serif 4',
                      fontSize: 27,
                      fontWeight: const FontWeight(600),
                      height: 1.15,
                      letterSpacing: -0.4,
                      color: fg,
                    ),
                  ),
                  if (reference != null && reference.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      reference,
                      style: TextStyle(
                        fontFamily: 'Source Sans 3',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _brassPale,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _mysteryNames.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i < _mysteryNames.length - 1 ? 6 : 0,
                            ),
                            child: Text(
                              '${i + 1}. ${_mysteryNames[i]}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Source Sans 3',
                                fontSize: 13,
                                height: 1.32,
                                color: muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                ExcludeSemantics(
                  child: Divider(
                    height: 1,
                    color: borderColor,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Theme(
                      data: Theme.of(context).copyWith(
                        extensions: [
                          tokens.copyWith(ink: fg, seasonAccent: accent),
                        ],
                      ),
                      child: const EvangelizaeMark(
                        size: 26,
                        withBadgeBackground: false,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _wordmark,
                      style: TextStyle(
                        fontFamily: 'Source Serif 4',
                        fontSize: 15,
                        fontWeight: const FontWeight(600),
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a preview sheet over [ChapelShareCard] and renders it to PNG bytes
/// via [RepaintBoundary] for native OS image sharing (`ACTION_SEND`).
Future<void> showChapelShareCardSheet({
  required BuildContext context,
  required Widget card,
  required String filename,
  required String fallbackText,
  required String subject,
}) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    eyebrow: l10n.mobileShareCardEyebrow,
    title: l10n.mobileShareCardTitle,
    initialChildSize: 0.88,
    minChildSize: 0.55,
    scrollableBuilder: (context, scrollController) => _ShareCardSheetBody(
      scrollController: scrollController,
      card: card,
      filename: filename,
      fallbackText: fallbackText,
      subject: subject,
    ),
  );
}

class _ShareCardSheetBody extends ConsumerStatefulWidget {
  const _ShareCardSheetBody({
    required this.scrollController,
    required this.card,
    required this.filename,
    required this.fallbackText,
    required this.subject,
  });

  final ScrollController scrollController;
  final Widget card;
  final String filename;
  final String fallbackText;
  final String subject;

  @override
  ConsumerState<_ShareCardSheetBody> createState() => _ShareCardSheetBodyState();
}

class _ShareCardSheetBodyState extends ConsumerState<_ShareCardSheetBody> {
  final _boundaryKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareAsImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final platform = ref.read(mobileUxPlatformProvider);
      final boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          await platform.shareImage(
            filename: widget.filename,
            pngBytes: pngBytes,
            text: widget.fallbackText,
            subject: widget.subject,
          );
          return;
        }
      }
      await platform.shareText(text: widget.fallbackText, subject: widget.subject);
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  Future<void> _shareAsText() async {
    await ref.read(mobileUxPlatformProvider).shareText(
          text: widget.fallbackText,
          subject: widget.subject,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final preview = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300, maxHeight: 340),
            child: FittedBox(
              fit: BoxFit.contain,
              child: RepaintBoundary(
                key: _boundaryKey,
                child: widget.card,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l10n.mobileShareCardPrivacyNote,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
        ),
      ],
    );

    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChapelPrimaryButton(
          label: l10n.mobileShareCardImageAction,
          icon: Icons.ios_share_outlined,
          onPressed: _sharing ? null : _shareAsImage,
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _shareAsText,
            child: Text(l10n.mobileShareCardTextAction),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 300) {
          return SingleChildScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                preview,
                const SizedBox(height: 14),
                actions,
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: preview,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: actions,
            ),
          ],
        );
      },
    );
  }
}
