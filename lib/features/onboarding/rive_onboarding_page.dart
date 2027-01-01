import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart';

import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import 'welcome_page.dart';

/// Asset path of the published interactive 5-step Rive onboarding scene.
const String kRiveOnboardingAsset =
    'assets/animations/evangelizae_first_time_onboarding.riv';

/// Bounds of `NameFieldBg` inside the `390 × 844` `FirstTimeOnboarding` artboard
/// (center `(195, 456)`, size `334 × 56`).
const Rect kRiveNameFieldSlot = Rect.fromLTWH(28, 428, 334, 56);

/// Maps the Rive intention pill indices (1..3) to Portuguese intention strings.
const Map<int, String> kRiveOnboardingPresetIntentions = {
  1: 'Pela minha família',
  2: 'Pela Santa Igreja',
  3: 'Paz e gratidão',
};

/// Computes the destination [Rect] for a `Fit.contain` artboard centered
/// inside [viewport].
Rect fitContainArtboardRect(
  Size viewport, {
  double artboardWidth = 390,
  double artboardHeight = 844,
}) {
  if (viewport.width <= 0 || viewport.height <= 0) {
    return Rect.fromLTWH(0, 0, artboardWidth, artboardHeight);
  }
  final scale = math.min(
    viewport.width / artboardWidth,
    viewport.height / artboardHeight,
  );
  final width = artboardWidth * scale;
  final height = artboardHeight * scale;
  final left = (viewport.width - width) / 2;
  final top = (viewport.height - height) / 2;
  return Rect.fromLTWH(left, top, width, height);
}

/// Maps a slot rectangle authored in `390 × 844` artboard coordinates onto
/// the screen space covered by [artboardDest].
Rect artboardSlotToViewportRect(
  Rect artboardDest,
  Rect slotInArtboard, {
  double artboardWidth = 390,
  double artboardHeight = 844,
}) {
  final scaleX = artboardDest.width / artboardWidth;
  final scaleY = artboardDest.height / artboardHeight;
  return Rect.fromLTWH(
    artboardDest.left + slotInArtboard.left * scaleX,
    artboardDest.top + slotInArtboard.top * scaleY,
    slotInArtboard.width * scaleX,
    slotInArtboard.height * scaleY,
  );
}

/// Persists first-run onboarding data and enters the Sanctuary unconditionally.
/// When [isPreviewFromSettings] is `true`, saved preferences and intentions are
/// left untouched.
void commitRiveOnboardingSelection(
  WidgetRef ref, {
  required String rawName,
  required int intentionIndex,
  required bool isPreviewFromSettings,
}) {
  if (isPreviewFromSettings) return;

  final trimmed = rawName.trim();
  ref.read(preferencesProvider.notifier).setFirstName(trimmed);

  final preset = kRiveOnboardingPresetIntentions[intentionIndex];
  if (preset != null) {
    ref.read(intentionsBookProvider.notifier).commitIntentions([preset]);
  }

  // Always complete onboarding regardless of whether the user entered a name.
  ref.read(preferencesProvider.notifier).finishOnboarding();
}

/// Interactive 5-step Rive first-time onboarding (`FirstTimeOnboarding` /
/// `FirstTimeOnboardingSM`) with a native Flutter `TextField` overlaid on Step 5
/// (`stepIndex == 4`) so users can type their optional name with the OS
/// keyboard, or leave it blank and enter the Sanctuary directly.
///
/// Falls back cleanly to the native Flutter [WelcomePage] when the Rive
/// runtime is unavailable (e.g., headless tests or init failure), when asset
/// loading fails, or when system Reduce Motion (`disableAnimationsOf`) is on.
class RiveOnboardingPage extends ConsumerStatefulWidget {
  const RiveOnboardingPage({
    super.key,
    this.isPreviewFromSettings = false,
    this.onStartDirectRosaryFromRoot,
  });

  /// True when opened from Settings as a non-destructive preview.
  final bool isPreviewFromSettings;

  /// Passed through to the [WelcomePage] fallback so root un-onboarded users
  /// keep the direct "Rezar agora" path.
  final VoidCallback? onStartDirectRosaryFromRoot;

  @override
  ConsumerState<RiveOnboardingPage> createState() => _RiveOnboardingPageState();
}

class _RiveOnboardingPageState extends ConsumerState<RiveOnboardingPage> {
  static const Color _paperOuter = Color(0xFFF3ECDF);
  static const Color _fieldFill = Color(0xFFFFFAF0);
  static const Color _borderDefault = Color(0xFFD8CCB8);
  static const Color _borderActive = Color(0xFF812638);
  static const Color _inkPrimary = Color(0xFF1C1A17);
  static const Color _inkPlaceholder = Color(0xFF8C8272);
  static const Color _clearFill = Color(0xFFEDE3D2);
  static const Color _clearIcon = Color(0xFF6E582B);

  FileLoader? _fileLoader;
  RiveWidgetController? _boundController;
  ViewModelInstanceNumber? _stepIndexProp;
  ViewModelInstanceNumber? _beadStepProp;
  ViewModelInstanceNumber? _seasonIndexProp;
  ViewModelInstanceNumber? _intentionIndexProp;
  ViewModelInstanceBoolean? _portalLitProp;
  ViewModelInstanceString? _userNameProp;
  ViewModelInstanceBoolean? _onboardingCompletedProp;

  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();

  int _currentStep = 0;
  int _lastIntentionIndex = 0;
  bool _completed = false;
  bool _seededPreviewName = false;

  @override
  void initState() {
    super.initState();
    _nameFocusNode.addListener(_onFocusChanged);
    if (widget.isPreviewFromSettings) {
      final savedName = ref.read(preferencesProvider).firstName;
      if (savedName.isNotEmpty) {
        _nameController.text = savedName;
      }
    }
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  FileLoader _ensureFileLoader() {
    return _fileLoader ??= FileLoader.fromAsset(
      kRiveOnboardingAsset,
      riveFactory: Factory.rive,
    );
  }

  void _triggerHapticTick() {
    if (!mounted) return;
    if (ref.read(mobileUxProvider).hapticsEnabled) {
      ref.read(mobileUxPlatformProvider).beadTick();
    }
  }

  void _bindController(RiveWidgetController controller) {
    if (identical(_boundController, controller)) return;
    _detachListeners();
    _boundController = controller;

    final vm = controller.viewModelInstance;
    if (vm == null) return;

    _stepIndexProp = vm.number('stepIndex');
    _beadStepProp = vm.number('beadStep');
    _seasonIndexProp = vm.number('seasonIndex');
    _intentionIndexProp = vm.number('intentionIndex');
    _portalLitProp = vm.boolean('portalLit');
    _userNameProp = vm.string('userName');
    _onboardingCompletedProp = vm.boolean('onboardingCompleted');

    _currentStep = _stepIndexProp?.value.round() ?? 0;
    _lastIntentionIndex = _intentionIndexProp?.value.round() ?? 0;

    if (widget.isPreviewFromSettings && !_seededPreviewName) {
      _seededPreviewName = true;
      final saved = _nameController.text.trim();
      if (saved.isNotEmpty) {
        _userNameProp?.value = saved;
      }
    }

    _stepIndexProp?.addListener(_onStepIndexChanged);
    _beadStepProp?.addListener(_onInteractiveNumberChanged);
    _seasonIndexProp?.addListener(_onInteractiveNumberChanged);
    _intentionIndexProp?.addListener(_onIntentionChanged);
    _portalLitProp?.addListener(_onInteractiveBoolChanged);
    _onboardingCompletedProp?.addListener(_onCompletedChanged);
  }

  void _detachListeners() {
    _stepIndexProp?.removeListener(_onStepIndexChanged);
    _beadStepProp?.removeListener(_onInteractiveNumberChanged);
    _seasonIndexProp?.removeListener(_onInteractiveNumberChanged);
    _intentionIndexProp?.removeListener(_onIntentionChanged);
    _portalLitProp?.removeListener(_onInteractiveBoolChanged);
    _onboardingCompletedProp?.removeListener(_onCompletedChanged);
    _stepIndexProp = null;
    _beadStepProp = null;
    _seasonIndexProp = null;
    _intentionIndexProp = null;
    _portalLitProp = null;
    _userNameProp = null;
    _onboardingCompletedProp = null;
    _boundController = null;
  }

  void _onStepIndexChanged(double value) {
    final nextStep = value.round();
    if (nextStep == _currentStep) return;
    _triggerHapticTick();
    if (nextStep != 4 && _nameFocusNode.hasFocus) {
      _nameFocusNode.unfocus();
    }
    if (mounted) {
      setState(() => _currentStep = nextStep);
    } else {
      _currentStep = nextStep;
    }
  }

  void _onInteractiveNumberChanged(double _) {
    _triggerHapticTick();
  }

  void _onIntentionChanged(double value) {
    _lastIntentionIndex = value.round();
    _triggerHapticTick();
  }

  void _onInteractiveBoolChanged(bool _) {
    _triggerHapticTick();
  }

  void _onCompletedChanged(bool completed) {
    if (!completed || _completed) return;
    _completed = true;
    _nameFocusNode.unfocus();
    _triggerHapticTick();

    final rawName = _nameController.text;
    final intentionIndex = _intentionIndexProp?.value.round() ?? _lastIntentionIndex;
    commitRiveOnboardingSelection(
      ref,
      rawName: rawName,
      intentionIndex: intentionIndex,
      isPreviewFromSettings: widget.isPreviewFromSettings,
    );

    if (widget.isPreviewFromSettings && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _onNameChanged(String value) {
    _userNameProp?.value = value.trim();
    if (mounted) setState(() {});
  }

  void _clearName() {
    _nameController.clear();
    _userNameProp?.value = '';
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _detachListeners();
    _nameFocusNode.removeListener(_onFocusChanged);
    _nameFocusNode.dispose();
    _nameController.dispose();
    _fileLoader?.dispose();
    super.dispose();
  }

  Widget _buildFallback() {
    return WelcomePage(
      isPreviewFromSettings: widget.isPreviewFromSettings,
      onStartDirectRosaryFromRoot: widget.onStartDirectRosaryFromRoot,
    );
  }

  @override
  Widget build(BuildContext context) {
    final riveReady = ref.watch(riveRuntimeReadyProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!riveReady || reduceMotion) {
      return _buildFallback();
    }

    final l10n = AppLocalizations.of(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: _currentStep == 0 || widget.isPreviewFromSettings,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep > 0 && _currentStep <= 4) {
          _stepIndexProp?.value = (_currentStep - 1).toDouble();
        }
      },
      child: Scaffold(
        backgroundColor: _paperOuter,
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (_nameFocusNode.hasFocus) {
              _nameFocusNode.unfocus();
            }
          },
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final artboardRect = fitContainArtboardRect(constraints.biggest);
                final scale = artboardRect.width / 390;
                final fieldRect = artboardSlotToViewportRect(
                  artboardRect,
                  kRiveNameFieldSlot,
                );
                final desiredBottom = constraints.maxHeight - keyboardInset - 20;
                final lift = (_currentStep == 4 && keyboardInset > 0)
                    ? math.max(0.0, fieldRect.bottom - desiredBottom)
                    : 0.0;
                final showNameField = _currentStep == 4;
                final isFieldActive =
                    _nameFocusNode.hasFocus || _nameController.text.trim().isNotEmpty;

                return Stack(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      transform: Matrix4.translationValues(0, -lift, 0),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: RiveWidgetBuilder(
                              fileLoader: _ensureFileLoader(),
                              artboardSelector:
                                  ArtboardSelector.byName('FirstTimeOnboarding'),
                              stateMachineSelector:
                                  StateMachineSelector.byName('FirstTimeOnboardingSM'),
                              onLoaded: (state) {
                                _bindController(state.controller);
                              },
                              builder: (context, state) {
                                return switch (state) {
                                  RiveLoading() => const ColoredBox(
                                      color: _paperOuter,
                                    ),
                                  RiveFailed() => _buildFallback(),
                                  RiveLoaded(:final controller) => RiveWidget(
                                      controller: controller,
                                      fit: Fit.contain,
                                      alignment: Alignment.center,
                                    ),
                                };
                              },
                            ),
                          ),
                          if (showNameField)
                            Positioned.fromRect(
                              rect: fieldRect,
                              child: Semantics(
                                label: l10n.onboardingNameLabel,
                                textField: true,
                                child: TextField(
                                  controller: _nameController,
                                  focusNode: _nameFocusNode,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  maxLength: 32,
                                  buildCounter: (
                                    _, {
                                    required currentLength,
                                    required isFocused,
                                    required maxLength,
                                  }) =>
                                      null,
                                  onChanged: _onNameChanged,
                                  onSubmitted: (_) => _nameFocusNode.unfocus(),
                                  style: TextStyle(
                                    fontFamily: 'Source Sans 3',
                                    fontSize: 15 * scale,
                                    fontWeight: FontWeight.w600,
                                    color: _inkPrimary,
                                  ),
                                  cursorColor: _borderActive,
                                  decoration: InputDecoration(
                                    hintText: l10n.onboardingNamePlaceholder,
                                    hintStyle: TextStyle(
                                      fontFamily: 'Source Sans 3',
                                      fontSize: 15 * scale,
                                      fontWeight: FontWeight.w400,
                                      color: _inkPlaceholder,
                                    ),
                                    filled: true,
                                    fillColor: _fieldFill,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16 * scale,
                                      vertical: 14 * scale,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(14 * scale),
                                      borderSide: BorderSide(
                                        color: isFieldActive
                                            ? _borderActive
                                            : _borderDefault,
                                        width: 1.3,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(14 * scale),
                                      borderSide: BorderSide(
                                        color: isFieldActive
                                            ? _borderActive
                                            : _borderDefault,
                                        width: 1.3,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(14 * scale),
                                      borderSide: const BorderSide(
                                        color: _borderActive,
                                        width: 1.6,
                                      ),
                                    ),
                                    suffixIcon: _nameController.text.isNotEmpty
                                        ? Padding(
                                            padding: EdgeInsets.only(
                                              right: 8 * scale,
                                            ),
                                            child: IconButton(
                                              tooltip: 'Limpar nome',
                                              constraints: BoxConstraints(
                                                minWidth: 32 * scale,
                                                minHeight: 32 * scale,
                                              ),
                                              padding: EdgeInsets.zero,
                                              onPressed: _clearName,
                                              icon: Container(
                                                width: 26 * scale,
                                                height: 26 * scale,
                                                alignment: Alignment.center,
                                                decoration: const BoxDecoration(
                                                  color: _clearFill,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: 16 * scale,
                                                  color: _clearIcon,
                                                ),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.isPreviewFromSettings)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: IconButton(
                          tooltip: l10n.commonBack,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _inkPrimary,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
