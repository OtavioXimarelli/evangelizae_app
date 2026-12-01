/// Local preferences — port of the web repository's
/// `src/store/usePreferencesStore.ts`, as an immutable model with pure
/// update helpers. Defaults are identical to the web's
/// `initialPreferences`.
///
/// Divergence from the web: `completeOnboarding` also sets the
/// `evangelizae_onboarded` cookie on the web (a routing aid for the
/// server-rendered shell); an app has no cookie jar, so only
/// `onboardedAt` is recorded.
library;

import 'liturgical_date.dart';
import 'prayer_state.dart' show jsIsoString;

enum ThemePreference { system, light, dark }

enum ReaderScale { normal, large, xl }

enum PrayerWindow { morning, afternoon, evening }

class Preferences {
  const Preferences({
    required this.firstName,
    required this.prayerWindow,
    required this.reminderTime,
    required this.reminderEnabled,
    required this.theme,
    required this.readerScale,
    required this.onboardedAt,
    required this.reminderDismissedDate,
    required this.betaNoticeDismissed,
    required this.rosaryGuideSeen,
  });

  final String firstName;
  final PrayerWindow prayerWindow;
  final String reminderTime;
  final bool reminderEnabled;
  final ThemePreference theme;
  final ReaderScale readerScale;
  final String? onboardedAt;
  final String? reminderDismissedDate;
  final bool betaNoticeDismissed;
  final bool rosaryGuideSeen;

  static const initial = Preferences(
    firstName: '',
    prayerWindow: PrayerWindow.morning,
    reminderTime: '07:00',
    reminderEnabled: false,
    theme: ThemePreference.system,
    readerScale: ReaderScale.large,
    onboardedAt: null,
    reminderDismissedDate: null,
    betaNoticeDismissed: false,
    rosaryGuideSeen: false,
  );

  Preferences copyWith({
    String? firstName,
    PrayerWindow? prayerWindow,
    String? reminderTime,
    bool? reminderEnabled,
    ThemePreference? theme,
    ReaderScale? readerScale,
    String? onboardedAt,
    String? reminderDismissedDate,
    bool? betaNoticeDismissed,
    bool? rosaryGuideSeen,
  }) {
    return Preferences(
      firstName: firstName ?? this.firstName,
      prayerWindow: prayerWindow ?? this.prayerWindow,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      theme: theme ?? this.theme,
      readerScale: readerScale ?? this.readerScale,
      onboardedAt: onboardedAt ?? this.onboardedAt,
      reminderDismissedDate: reminderDismissedDate ?? this.reminderDismissedDate,
      betaNoticeDismissed: betaNoticeDismissed ?? this.betaNoticeDismissed,
      rosaryGuideSeen: rosaryGuideSeen ?? this.rosaryGuideSeen,
    );
  }
}

Preferences completeOnboarding(Preferences preferences, DateTime now) =>
    preferences.copyWith(onboardedAt: jsIsoString(now));

Preferences dismissReminderToday(Preferences preferences, DateTime now) =>
    preferences.copyWith(reminderDismissedDate: getLocalDateKey(now));

Preferences dismissBetaNotice(Preferences preferences) =>
    preferences.copyWith(betaNoticeDismissed: true);

Preferences dismissRosaryGuide(Preferences preferences) =>
    preferences.copyWith(rosaryGuideSeen: true);

/// The single opt-in reminder is due after the configured time on the
/// São Paulo clock, unless already dismissed for the date.
bool isReminderDue(String reminderTime, String? dismissedDate, DateTime now) {
  if (dismissedDate == getLocalDateKey(now)) return false;
  final parts = getDatePartsInTimeZone(now);
  final segments = reminderTime.split(':');
  final hours = int.tryParse(segments[0]) ?? 0;
  final minutes = segments.length > 1 ? int.tryParse(segments[1]) ?? 0 : 0;
  return parts.hour * 60 + parts.minute >= hours * 60 + minutes;
}
