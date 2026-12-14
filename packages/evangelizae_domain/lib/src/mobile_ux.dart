/// Mobile-specific UX preferences and pure behavioral rules (MOBILE_PORT_GUIDE
/// §6.5, §7.5, §7.6). Kept separate from [Preferences] so the web-shared
/// `evangelizae-preferences` v4 payload never drifts silently, while still
/// living under an `evangelizae-*` key so export and total deletion cover it.
library;

import 'rosary_engine.dart';

/// How familiar the person is with praying the Rosary, selected optionally
/// during local onboarding to tailor guidance without creating an account.
enum PrayerFamiliarity { unset, beginner, returning, regular }

/// Widget color palette selectable in Settings.
enum WidgetPalette { chapelGreen, warmPaper, systemAuto }

const widgetPaletteNames = {
  WidgetPalette.chapelGreen: 'chapelGreen',
  WidgetPalette.warmPaper: 'warmPaper',
  WidgetPalette.systemAuto: 'systemAuto',
};

const prayerFamiliarityNames = {
  PrayerFamiliarity.unset: 'unset',
  PrayerFamiliarity.beginner: 'beginner',
  PrayerFamiliarity.returning: 'returning',
  PrayerFamiliarity.regular: 'regular',
};

class MobileUxPreferences {
  const MobileUxPreferences({
    required this.hapticsEnabled,
    required this.osReminderEnabled,
    required this.focusPromptDismissed,
    this.familiarity = PrayerFamiliarity.unset,
    this.preferredDevotion = DevotionType.rosario,
    this.widgetPalette = WidgetPalette.chapelGreen,
  });

  /// Feather-light tick on mystery/completion boundaries. Off by default (§6.5).
  final bool hapticsEnabled;

  /// Single daily OS-level local reminder at `preferences.reminderTime`.
  /// Opt-in only, plain text, no badges (§7.6).
  final bool osReminderEnabled;

  /// Whether the user dismissed the gentle Focus/DND invitation inside prayer.
  final bool focusPromptDismissed;

  /// Self-selected familiarity path from local onboarding (`v2`).
  final PrayerFamiliarity familiarity;

  /// Preferred starting devotion highlighted during onboarding (`v2`).
  final DevotionType preferredDevotion;

  /// Widget color palette (`v3`).
  final WidgetPalette widgetPalette;

  static const initial = MobileUxPreferences(
    hapticsEnabled: false,
    osReminderEnabled: false,
    focusPromptDismissed: false,
    familiarity: PrayerFamiliarity.unset,
    preferredDevotion: DevotionType.rosario,
    widgetPalette: WidgetPalette.chapelGreen,
  );

  MobileUxPreferences copyWith({
    bool? hapticsEnabled,
    bool? osReminderEnabled,
    bool? focusPromptDismissed,
    PrayerFamiliarity? familiarity,
    DevotionType? preferredDevotion,
    WidgetPalette? widgetPalette,
  }) {
    return MobileUxPreferences(
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      osReminderEnabled: osReminderEnabled ?? this.osReminderEnabled,
      focusPromptDismissed: focusPromptDismissed ?? this.focusPromptDismissed,
      familiarity: familiarity ?? this.familiarity,
      preferredDevotion: preferredDevotion ?? this.preferredDevotion,
      widgetPalette: widgetPalette ?? this.widgetPalette,
    );
  }
}

/// Decides whether advancing *onto* [nextStep] may emit a feather-light
/// haptic tick when haptics are enabled (`MOBILE_PORT_GUIDE.md` §6.5):
///
/// > "at most a feather-light tick on step completion — never on every
/// > bead, never as feedback noise."
///
/// Returns `true` only on major structural transitions (entering a mystery
/// or group contemplation, or reaching the closing prayer), and **never**
/// on individual Hail Mary or small-bead repetitions.
bool shouldTriggerStepHaptic(RosaryStep nextStep) {
  switch (nextStep.type) {
    case PrayerStepType.mysteryIntro:
    case PrayerStepType.salveRegina:
      return true;
    case PrayerStepType.signOfCross:
    case PrayerStepType.creed:
    case PrayerStepType.ourFatherPope:
    case PrayerStepType.threeHailMarys:
    case PrayerStepType.gloryBeFatima:
    case PrayerStepType.decadeOurFather:
    case PrayerStepType.decadeHailMary:
    case PrayerStepType.decadeGloryFatima:
      return false;
  }
}
