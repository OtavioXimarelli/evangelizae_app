/// Mobile-specific UX preferences and pure behavioral rules (MOBILE_PORT_GUIDE
/// §6.5, §7.5, §7.6). Kept separate from [Preferences] so the web-shared
/// `evangelizae-preferences` v4 payload never drifts silently, while still
/// living under an `evangelizae-*` key so export and total deletion cover it.
library;

import 'liturgical_date.dart';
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

/// How prayer text is framed during the Rosary.
enum PrayerDisplayMode { guided, contemplative }

const prayerDisplayModeNames = {
  PrayerDisplayMode.guided: 'guided',
  PrayerDisplayMode.contemplative: 'contemplative',
};

/// Language displayed inside the prayer folio card.
enum PrayerLanguageMode { pt, la, both }

const prayerLanguageModeNames = {
  PrayerLanguageMode.pt: 'pt',
  PrayerLanguageMode.la: 'la',
  PrayerLanguageMode.both: 'both',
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
    this.personalizePromptDismissed = false,
    this.prayerTapHintSeen = false,
    this.lastFeedbackPromptDate,
    this.prayerDisplayMode = PrayerDisplayMode.guided,
    this.prayerLanguageMode = PrayerLanguageMode.pt,
    this.hailMaryClausesEnabled = false,
    this.includeClosingLitany = false,
    this.mysterySilenceCueEnabled = false,
  });

  /// Light prayer haptics (bead, decade boundary, completion).
  /// On by default for new installs; existing users keep their saved value.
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

  /// One-time post-first-prayer Sanctuary personalization card dismissal (`v4`).
  final bool personalizePromptDismissed;

  /// One-time "Toque para avançar" hint seen on prayer screen (`v4`).
  final bool prayerTapHintSeen;

  /// Civil date key (`yyyy-MM-dd` in São Paulo) of the last time the user
  /// opened the post-prayer feedback link (`v6`), used to cap frequency to
  /// at most once a week.
  final String? lastFeedbackPromptDate;

  /// Guided full-text view vs. contemplative minimal view (`v7`).
  final PrayerDisplayMode prayerDisplayMode;

  /// Prayer text language inside the prayer folio (`v7`).
  final PrayerLanguageMode prayerLanguageMode;

  /// Opt-in traditional contemplative Mystery clauses inside Hail Marys (`v7`).
  final bool hailMaryClausesEnabled;

  /// Opt-in traditional closing prayers: Oremus, Sub Tuum & Litany (`v7`).
  final bool includeClosingLitany;

  /// Opt-in quiet 5-second breathing silence cue on Mystery intros (`v7`).
  final bool mysterySilenceCueEnabled;

  static const initial = MobileUxPreferences(
    hapticsEnabled: true,
    osReminderEnabled: false,
    focusPromptDismissed: false,
    familiarity: PrayerFamiliarity.unset,
    preferredDevotion: DevotionType.rosario,
    widgetPalette: WidgetPalette.chapelGreen,
    personalizePromptDismissed: false,
    prayerTapHintSeen: false,
    lastFeedbackPromptDate: null,
    prayerDisplayMode: PrayerDisplayMode.guided,
    prayerLanguageMode: PrayerLanguageMode.pt,
    hailMaryClausesEnabled: false,
    includeClosingLitany: false,
    mysterySilenceCueEnabled: false,
  );

  MobileUxPreferences copyWith({
    bool? hapticsEnabled,
    bool? osReminderEnabled,
    bool? focusPromptDismissed,
    PrayerFamiliarity? familiarity,
    DevotionType? preferredDevotion,
    WidgetPalette? widgetPalette,
    bool? personalizePromptDismissed,
    bool? prayerTapHintSeen,
    String? lastFeedbackPromptDate,
    PrayerDisplayMode? prayerDisplayMode,
    PrayerLanguageMode? prayerLanguageMode,
    bool? hailMaryClausesEnabled,
    bool? includeClosingLitany,
    bool? mysterySilenceCueEnabled,
  }) {
    return MobileUxPreferences(
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      osReminderEnabled: osReminderEnabled ?? this.osReminderEnabled,
      focusPromptDismissed: focusPromptDismissed ?? this.focusPromptDismissed,
      familiarity: familiarity ?? this.familiarity,
      preferredDevotion: preferredDevotion ?? this.preferredDevotion,
      widgetPalette: widgetPalette ?? this.widgetPalette,
      personalizePromptDismissed:
          personalizePromptDismissed ?? this.personalizePromptDismissed,
      prayerTapHintSeen: prayerTapHintSeen ?? this.prayerTapHintSeen,
      lastFeedbackPromptDate:
          lastFeedbackPromptDate ?? this.lastFeedbackPromptDate,
      prayerDisplayMode: prayerDisplayMode ?? this.prayerDisplayMode,
      prayerLanguageMode: prayerLanguageMode ?? this.prayerLanguageMode,
      hailMaryClausesEnabled:
          hailMaryClausesEnabled ?? this.hailMaryClausesEnabled,
      includeClosingLitany:
          includeClosingLitany ?? this.includeClosingLitany,
      mysterySilenceCueEnabled:
          mysterySilenceCueEnabled ?? this.mysterySilenceCueEnabled,
    );
  }
}

/// Returns true if the subtle post-prayer feedback link ("Como foi?")
/// may be shown: at most once every 7 days in São Paulo civil dates.
bool shouldShowCompletionFeedbackPrompt(
  String? lastPromptDateKey,
  DateTime now,
) {
  if (lastPromptDateKey == null || lastPromptDateKey.isEmpty) return true;
  final last = DateTime.tryParse('${lastPromptDateKey}T00:00:00Z');
  if (last == null) return true;
  final todayKey = getDateKeyInTimeZone(now);
  final today = DateTime.parse('${todayKey}T00:00:00Z');
  return today.difference(last).inDays >= 7;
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

/// Three-tier haptic intensity classifier for prayer step transitions.
enum PrayerHapticKind { none, beadLight, boundaryMedium, completion }

PrayerHapticKind hapticKindForStep(RosaryStep nextStep) {
  if (shouldTriggerStepHaptic(nextStep)) {
    return PrayerHapticKind.boundaryMedium;
  }
  switch (nextStep.type) {
    case PrayerStepType.threeHailMarys:
    case PrayerStepType.decadeHailMary:
    case PrayerStepType.decadeOurFather:
    case PrayerStepType.decadeGloryFatima:
    case PrayerStepType.ourFatherPope:
    case PrayerStepType.creed:
    case PrayerStepType.signOfCross:
    case PrayerStepType.gloryBeFatima:
      return PrayerHapticKind.beadLight;
    case PrayerStepType.mysteryIntro:
    case PrayerStepType.salveRegina:
      return PrayerHapticKind.boundaryMedium;
  }
}
