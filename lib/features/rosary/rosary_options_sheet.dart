import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

/// Opens the prayer options sheet (`rosaryOptionsTitle`): prayer mode
/// (guided/contemplative), language (PT/Latin/Both), reading comfort size,
/// traditional Rosary enrichments, immersive bars, chrome dimming, optional
/// Do Not Disturb shortcut, haptics toggle, and guide link.
Future<void> showRosaryOptionsSheet({
  required BuildContext context,
  required bool immersiveChrome,
  required ValueChanged<bool> onImmersiveChanged,
  bool isRosary = true,
  bool dimChromeDuringPrayer = true,
  ValueChanged<bool>? onDimChromeChanged,
  VoidCallback? onOpenGuide,
}) {
  final l10n = AppLocalizations.of(context);
  return showChapelSheet<void>(
    context: context,
    title: l10n.rosaryOptionsTitle,
    initialChildSize: 0.85,
    minChildSize: 0.48,
    keyboardAware: true,
    scrollableBuilder: (sheetContext, controller) => _RosaryOptionsSheet(
      controller: controller,
      isRosary: isRosary,
      initialImmersive: immersiveChrome,
      onImmersiveChanged: onImmersiveChanged,
      initialDimChrome: dimChromeDuringPrayer,
      onDimChromeChanged: onDimChromeChanged,
      onOpenGuide: onOpenGuide == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              onOpenGuide();
            },
    ),
  );
}

class _RosaryOptionsSheet extends ConsumerStatefulWidget {
  const _RosaryOptionsSheet({
    required this.controller,
    required this.isRosary,
    required this.initialImmersive,
    required this.onImmersiveChanged,
    required this.initialDimChrome,
    this.onDimChromeChanged,
    this.onOpenGuide,
  });

  final ScrollController controller;
  final bool isRosary;
  final bool initialImmersive;
  final ValueChanged<bool> onImmersiveChanged;
  final bool initialDimChrome;
  final ValueChanged<bool>? onDimChromeChanged;
  final VoidCallback? onOpenGuide;

  @override
  ConsumerState<_RosaryOptionsSheet> createState() => _RosaryOptionsSheetState();
}

class _RosaryOptionsSheetState extends ConsumerState<_RosaryOptionsSheet> {
  static const _quickSecondsPresets = [10, 15, 20, 30, 45, 60];
  static const _sampleHailMary = RosaryStep(
    id: 'preview-hail-mary',
    stepNumber: 11,
    totalSteps: 75,
    type: PrayerStepType.decadeHailMary,
    titlePt: 'Ave Maria',
    titleEn: 'Hail Mary',
    prayerTextPt: '',
    prayerTextEn: '',
  );
  static const _sampleOurFather = RosaryStep(
    id: 'preview-our-father',
    stepNumber: 10,
    totalSteps: 75,
    type: PrayerStepType.decadeOurFather,
    titlePt: 'Pai Nosso',
    titleEn: 'Our Father',
    prayerTextPt: '',
    prayerTextEn: '',
  );
  static const _sampleCreed = RosaryStep(
    id: 'preview-creed',
    stepNumber: 3,
    totalSteps: 75,
    type: PrayerStepType.creed,
    titlePt: 'Credo',
    titleEn: 'Creed',
    prayerTextPt: '',
    prayerTextEn: '',
  );

  late bool _immersive = widget.initialImmersive;
  late bool _dimChrome = widget.initialDimChrome;
  bool _canOpenDnd = false;
  bool _dndActive = false;
  late final TextEditingController _customSecondsController;
  late final FocusNode _customSecondsFocus;

  @override
  void initState() {
    super.initState();
    final initialSeconds = ref.read(mobileUxProvider).autoAdvanceCustomSeconds;
    _customSecondsController = TextEditingController(text: '$initialSeconds');
    _customSecondsFocus = FocusNode()..addListener(_handleCustomSecondsFocus);
    _loadDndState();
  }

  @override
  void dispose() {
    _customSecondsFocus
      ..removeListener(_handleCustomSecondsFocus)
      ..dispose();
    _customSecondsController.dispose();
    super.dispose();
  }

  void _handleCustomSecondsFocus() {
    if (!_customSecondsFocus.hasFocus) {
      _commitCustomSecondsText(_customSecondsController.text);
    }
  }

  void _syncCustomSecondsText(int seconds) {
    final text = '$seconds';
    if (_customSecondsController.text == text) return;
    _customSecondsController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _applyCustomSeconds(int seconds) {
    final clamped = clampAutoAdvanceSeconds(seconds);
    ref.read(mobileUxProvider.notifier).setAutoAdvanceCustomSeconds(clamped);
    _syncCustomSecondsText(clamped);
  }

  void _commitCustomSecondsText(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) {
      _syncCustomSecondsText(
        ref.read(mobileUxProvider).autoAdvanceCustomSeconds,
      );
      return;
    }
    _applyCustomSeconds(parsed);
  }

  Future<void> _loadDndState() async {
    final platform = ref.read(mobileUxPlatformProvider);
    final canOpen = await platform.canOpenDndSettings();
    final active = canOpen ? await platform.isDndActive() : false;
    if (!mounted) return;
    setState(() {
      _canOpenDnd = canOpen;
      _dndActive = active;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mobileUx = ref.watch(mobileUxProvider);
    final uxNotifier = ref.read(mobileUxProvider.notifier);
    final readerScale = ref.watch(preferencesProvider.select((p) => p.readerScale));
    if (!_customSecondsFocus.hasFocus) {
      _syncCustomSecondsText(mobileUx.autoAdvanceCustomSeconds);
    }

    final previewAve = computeAutoAdvanceDuration(
      step: _sampleHailMary,
      pace: mobileUx.autoAdvancePace,
      customSeconds: mobileUx.autoAdvanceCustomSeconds,
      proportional: mobileUx.autoAdvanceProportional,
      languageMode: mobileUx.prayerLanguageMode,
      hailMaryClausesEnabled: mobileUx.hailMaryClausesEnabled,
      mysterySilenceCueEnabled: mobileUx.mysterySilenceCueEnabled,
    ).inSeconds;
    final previewPater = computeAutoAdvanceDuration(
      step: _sampleOurFather,
      pace: mobileUx.autoAdvancePace,
      customSeconds: mobileUx.autoAdvanceCustomSeconds,
      proportional: mobileUx.autoAdvanceProportional,
      languageMode: mobileUx.prayerLanguageMode,
      hailMaryClausesEnabled: mobileUx.hailMaryClausesEnabled,
      mysterySilenceCueEnabled: mobileUx.mysterySilenceCueEnabled,
    ).inSeconds;
    final previewCreed = computeAutoAdvanceDuration(
      step: _sampleCreed,
      pace: mobileUx.autoAdvancePace,
      customSeconds: mobileUx.autoAdvanceCustomSeconds,
      proportional: mobileUx.autoAdvanceProportional,
      languageMode: mobileUx.prayerLanguageMode,
      hailMaryClausesEnabled: mobileUx.hailMaryClausesEnabled,
      mysterySilenceCueEnabled: mobileUx.mysterySilenceCueEnabled,
    ).inSeconds;

    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text('Modo da oração', style: textTheme.titleMedium),
        const SizedBox(height: 10),
        ChapelOptionGroup<PrayerDisplayMode>(
          semanticLabel: 'Modo da oração',
          options: const [
            ChapelOption(
              value: PrayerDisplayMode.guided,
              label: 'Guiado',
              subtitle: 'Exibe o texto completo de cada oração.',
            ),
            ChapelOption(
              value: PrayerDisplayMode.contemplative,
              label: 'Contemplativo',
              subtitle: 'Foca no mistério durante as Ave Marias.',
            ),
          ],
          selected: mobileUx.prayerDisplayMode,
          onSelected: uxNotifier.setPrayerDisplayMode,
        ),
        const SizedBox(height: 18),
        Text('Idioma das orações', style: textTheme.titleMedium),
        const SizedBox(height: 10),
        ChapelOptionGroup<PrayerLanguageMode>(
          semanticLabel: 'Idioma das orações',
          options: const [
            ChapelOption(value: PrayerLanguageMode.pt, label: 'Português'),
            ChapelOption(value: PrayerLanguageMode.la, label: 'Latim'),
            ChapelOption(value: PrayerLanguageMode.both, label: 'Ambos'),
          ],
          selected: mobileUx.prayerLanguageMode,
          onSelected: uxNotifier.setPrayerLanguageMode,
        ),
        const SizedBox(height: 18),
        Text(l10n.settingsReaderLabel, style: textTheme.titleMedium),
        const SizedBox(height: 10),
        ChapelOptionGroup<ReaderScale>(
          semanticLabel: l10n.settingsReaderLabel,
          options: [
            ChapelOption(value: ReaderScale.normal, label: l10n.settingsReaderNormal),
            ChapelOption(value: ReaderScale.large, label: l10n.settingsReaderLarge),
            ChapelOption(value: ReaderScale.xl, label: l10n.settingsReaderXl),
          ],
          selected: readerScale,
          onSelected: ref.read(preferencesProvider.notifier).setReaderScale,
        ),
        if (widget.isRosary) ...[
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 12),
          const ChapelEyebrow('Enriquecimento do Rosário', accent: true),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Cláusulas contemplativas na Ave Maria',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Insere uma frase do mistério após o nome de Jesus.',
              style: textTheme.bodySmall,
            ),
            value: mobileUx.hailMaryClausesEnabled,
            onChanged: uxNotifier.setHailMaryClausesEnabled,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Incluir Oração Final, Sub Tuum e Ladainha',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Acrescenta as orações tradicionais após a Salve Rainha.',
              style: textTheme.bodySmall,
            ),
            value: mobileUx.includeClosingLitany,
            onChanged: uxNotifier.setIncludeClosingLitany,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Pausa silenciosa ao anunciar cada mistério',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Exibe um breve ritmo visual de contemplação.',
              style: textTheme.bodySmall,
            ),
            value: mobileUx.mysterySilenceCueEnabled,
            onChanged: uxNotifier.setMysterySilenceCueEnabled,
          ),
        ],
        const Divider(height: 16),
        const ChapelEyebrow('Ritmo automático (mãos livres)', accent: true),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Avançar orações automaticamente',
            style: textTheme.titleMedium,
          ),
          subtitle: Text(
            'Optativo. Pausa ao navegar manualmente e nunca conclui a oração sozinho.',
            style: textTheme.bodySmall,
          ),
          value: mobileUx.autoAdvanceEnabled,
          onChanged: uxNotifier.setAutoAdvanceEnabled,
        ),
        if (mobileUx.autoAdvanceEnabled) ...[
          const SizedBox(height: 10),
          ChapelOptionGroup<AutoAdvancePace>(
            semanticLabel: 'Velocidade do ritmo automático',
            options: [
              const ChapelOption(
                value: AutoAdvancePace.slow,
                label: 'Lento',
                subtitle: '${kAutoAdvanceSlowBaseSeconds}s base · ritmo contemplativo',
              ),
              const ChapelOption(
                value: AutoAdvancePace.moderate,
                label: 'Moderado',
                subtitle: '${kAutoAdvanceModerateBaseSeconds}s base · ritmo equilibrado',
              ),
              const ChapelOption(
                value: AutoAdvancePace.brisk,
                label: 'Ágil',
                subtitle: '${kAutoAdvanceBriskBaseSeconds}s base · ritmo contínuo',
              ),
              ChapelOption(
                value: AutoAdvancePace.custom,
                label: 'Personalizado',
                subtitle:
                    '${mobileUx.autoAdvanceCustomSeconds}s · escolha o tempo em segundos',
              ),
            ],
            selected: mobileUx.autoAdvancePace,
            onSelected: uxNotifier.setAutoAdvancePace,
          ),
          if (mobileUx.autoAdvancePace == AutoAdvancePace.custom) ...[
            const SizedBox(height: 12),
            ChapelPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tempo personalizado (${kAutoAdvanceMinSeconds}s a ${kAutoAdvanceMaxSeconds}s)',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 84,
                        child: Semantics(
                          label: 'Segundos por oração',
                          child: TextField(
                            controller: _customSecondsController,
                            focusNode: _customSecondsFocus,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            textAlign: TextAlign.center,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            decoration: InputDecoration(
                              isDense: true,
                              suffixText: 's',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              filled: true,
                              fillColor: tokens.paper,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: tokens.rule),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: tokens.rule),
                              ),
                            ),
                            onSubmitted: _commitCustomSecondsText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Diminuir 1 segundo',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: mobileUx.autoAdvanceCustomSeconds <=
                                kAutoAdvanceMinSeconds
                            ? null
                            : () => _applyCustomSeconds(
                                  mobileUx.autoAdvanceCustomSeconds - 1,
                                ),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Expanded(
                        child: Slider(
                          min: kAutoAdvanceMinSeconds.toDouble(),
                          max: kAutoAdvanceMaxSeconds.toDouble(),
                          divisions:
                              kAutoAdvanceMaxSeconds - kAutoAdvanceMinSeconds,
                          value: mobileUx.autoAdvanceCustomSeconds.toDouble(),
                          label: '${mobileUx.autoAdvanceCustomSeconds}s',
                          onChanged: (value) =>
                              _applyCustomSeconds(value.round()),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Aumentar 1 segundo',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: mobileUx.autoAdvanceCustomSeconds >=
                                kAutoAdvanceMaxSeconds
                            ? null
                            : () => _applyCustomSeconds(
                                  mobileUx.autoAdvanceCustomSeconds + 1,
                                ),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final preset in _quickSecondsPresets)
                        ChoiceChip(
                          label: Text('${preset}s'),
                          materialTapTargetSize:
                              MaterialTapTargetSize.padded,
                          selected:
                              mobileUx.autoAdvanceCustomSeconds == preset,
                          onSelected: (_) => _applyCustomSeconds(preset),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Ajustar tempo ao tamanho da oração',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Orações mais longas (Credo, Mistério e Salve Rainha) recebem mais tempo proporcionalmente.',
              style: textTheme.bodySmall,
            ),
            value: mobileUx.autoAdvanceProportional,
            onChanged: uxNotifier.setAutoAdvanceProportional,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Previsão: Ave Maria ${previewAve}s · Pai Nosso ${previewPater}s · Credo ${previewCreed}s',
              style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
            ),
          ),
        ],
        const Divider(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.mobileImmersiveLabel, style: textTheme.titleMedium),
          value: _immersive,
          onChanged: (value) {
            setState(() => _immersive = value);
            widget.onImmersiveChanged(value);
          },
        ),
        if (widget.onDimChromeChanged != null) ...[
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Suavizar barra superior durante a oração',
              style: textTheme.titleMedium,
            ),
            subtitle: Text(
              'Mantém o foco no texto; toque no topo para revelar.',
              style: textTheme.bodySmall,
            ),
            value: _dimChrome,
            onChanged: (value) {
              setState(() => _dimChrome = value);
              widget.onDimChromeChanged!(value);
            },
          ),
        ],
        const Divider(height: 1),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.mobileHapticsLabel, style: textTheme.titleMedium),
          subtitle: Text(l10n.mobileHapticsHint, style: textTheme.bodySmall),
          value: mobileUx.hapticsEnabled,
          onChanged: uxNotifier.setHapticsEnabled,
        ),
        if (_canOpenDnd) ...[
          const Divider(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _dndActive
                ? Row(
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 18, color: tokens.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.mobileFocusActiveBadge,
                          style: textTheme.bodyMedium?.copyWith(color: tokens.success),
                        ),
                      ),
                    ],
                  )
                : OutlinedButton(
                    onPressed: () async {
                      await ref.read(mobileUxPlatformProvider).openDndSettings();
                      await _loadDndState();
                    },
                    child: Text(l10n.mobileFocusOpenSettings),
                  ),
          ),
        ],
        if (widget.onOpenGuide != null) ...[
          const Divider(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onOpenGuide,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: Text(l10n.rosaryGuideTrigger),
            ),
          ),
        ],
      ],
    );
  }
}
