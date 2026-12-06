import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/mobile_ux_platform.dart';
import '../storage/offline_liturgy_pack.dart';

/// The single clock every stateful action reads — overridable in tests so
/// the liturgical day and timestamps are deterministic.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The device store. `main()` overrides it with the opened Isar store;
/// tests override it with a [MemoryStore].
final storeProvider = Provider<EnumerableStore>(
  (ref) => throw UnimplementedError('storeProvider must be overridden (see main.dart).'),
);

final persistenceProvider = Provider<PersistenceService>(
  (ref) => PersistenceService(store: ref.watch(storeProvider), now: ref.watch(clockProvider)),
);

/// Platform channel facade for Focus/DND, daily OS notifications, sacred
/// prayer chrome, and feather-light haptics. Overridable in tests.
final mobileUxPlatformProvider = Provider<MobileUxPlatform>(
  (ref) => const MethodChannelMobileUxPlatform(),
);

/// Base URL of the `evangelizae-v1` API. Defaults to production; override
/// at build time for staging/local backends:
/// `flutter run --dart-define=EVANGELIZAE_API_BASE_URL=http://10.0.2.2:8080`.
/// An empty override means "not configured": the client then reports
/// `LITURGY_API_URL_MISSING` and falls back honestly (cache → embedded).
const apiBaseUrl = String.fromEnvironment(
  'EVANGELIZAE_API_BASE_URL',
  defaultValue: 'https://api.evangelizae.com',
);

final offlineLiturgyPackProvider = Provider<OfflineLiturgyPack>(
  (ref) => OfflineLiturgyPack(),
);

/// Coverage label of the bundled offline liturgy pack (e.g. "2026–2027"),
/// loaded lazily; falls back to the built-in default label when the asset
/// is unavailable.
final offlineLiturgyCoverageProvider = FutureProvider<String>((ref) async {
  final pack = ref.watch(offlineLiturgyPackProvider);
  await pack.ensureLoaded();
  return pack.coverageLabel;
});

final liturgyClientProvider = Provider<LiturgyClient>(
  (ref) {
    final pack = ref.watch(offlineLiturgyPackProvider);
    return LiturgyClient(
      apiBaseUrl: () => apiBaseUrl,
      store: ref.watch(storeProvider),
      now: ref.watch(clockProvider),
      offlinePackLookup: pack.lookup,
    );
  },
);

/// Today's daily liturgy resolved via [LiturgyClient] with honest freshness
/// states (`LIVE`, `CACHED`, `EMBEDDED`) or an explicit failure. Also prunes
/// stale >30-day cache keys and silently prefetches upcoming days when online.
final dailyLiturgyProvider = AsyncNotifierProvider<DailyLiturgyNotifier, DailyLiturgy>(
  DailyLiturgyNotifier.new,
);

class DailyLiturgyNotifier extends AsyncNotifier<DailyLiturgy> {
  @override
  Future<DailyLiturgy> build() async {
    final client = ref.watch(liturgyClientProvider);
    final store = ref.watch(storeProvider);
    client.pruneStaleCache(store);
    final result = await client.getDailyLiturgy();
    if (result.source.freshness == LiturgyFreshness.live) {
      client.prefetchUpcomingDays().ignore();
    }
    return result;
  }

  Future<void> refresh({bool force = true}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final client = ref.read(liturgyClientProvider);
      final result = await client.getDailyLiturgy(force: force);
      if (result.source.freshness == LiturgyFreshness.live) {
        client.prefetchUpcomingDays().ignore();
      }
      return result;
    });
  }
}

/// Local preferences, hydrated synchronously from the store and written
/// back on every change.
final preferencesProvider = NotifierProvider<PreferencesNotifier, Preferences>(PreferencesNotifier.new);

class PreferencesNotifier extends Notifier<Preferences> {
  @override
  Preferences build() => ref.watch(persistenceProvider).loadPreferences();

  void change(Preferences Function(Preferences current) transform) {
    state = transform(state);
    ref.read(persistenceProvider).savePreferences(state);
  }

  void finishOnboarding() => change((current) => completeOnboarding(current, ref.read(clockProvider)()));

  void setTheme(ThemePreference theme) => change((current) => current.copyWith(theme: theme));

  void setReaderScale(ReaderScale scale) => change((current) => current.copyWith(readerScale: scale));

  void setPrayerWindow(PrayerWindow window) => change((current) => current.copyWith(prayerWindow: window));

  void setFirstName(String name) => change((current) => current.copyWith(firstName: name.trim()));

  void setReminderEnabled(bool enabled) => change((current) => current.copyWith(reminderEnabled: enabled));

  void setReminderTime(String time) => change((current) => current.copyWith(reminderTime: time));

  void dismissReminderForToday() =>
      change((current) => dismissReminderToday(current, ref.read(clockProvider)()));

  void markRosaryGuideSeen() => change(dismissRosaryGuide);

  void setRosaryGuideSeen(bool seen) =>
      change((current) => current.copyWith(rosaryGuideSeen: seen));

  void dismissBeta() => change(dismissBetaNotice);
}

/// Mobile-specific UX settings (`evangelizae-mobile-ux` v1): haptics (off by
/// default), opt-in OS daily reminder, and Focus/DND invitation dismissal.
final mobileUxProvider = NotifierProvider<MobileUxNotifier, MobileUxPreferences>(MobileUxNotifier.new);

class MobileUxNotifier extends Notifier<MobileUxPreferences> {
  @override
  MobileUxPreferences build() => ref.watch(persistenceProvider).loadMobileUx();

  void _save(MobileUxPreferences next) {
    state = next;
    ref.read(persistenceProvider).saveMobileUx(next);
  }

  void setHapticsEnabled(bool enabled) => _save(state.copyWith(hapticsEnabled: enabled));

  void setFamiliarity(PrayerFamiliarity familiarity) =>
      _save(state.copyWith(familiarity: familiarity));

  void setPreferredDevotion(DevotionType devotion) =>
      _save(state.copyWith(preferredDevotion: devotion));

  void dismissFocusPrompt() => _save(state.copyWith(focusPromptDismissed: true));

  /// Enables or disables the single daily OS notification reminder.
  /// Requests runtime permission when turning on; cancels immediately when
  /// turning off. Returns whether the reminder ended up enabled.
  Future<bool> toggleOsReminder({
    required bool enabled,
    required String reminderTime,
    required String title,
    required String body,
  }) async {
    final platform = ref.read(mobileUxPlatformProvider);
    if (!enabled) {
      await platform.cancelDailyReminder();
      _save(state.copyWith(osReminderEnabled: false));
      return false;
    }

    final granted = await platform.requestNotificationPermission();
    if (!granted) {
      _save(state.copyWith(osReminderEnabled: false));
      return false;
    }

    final (hour, minute) = _parseTime(reminderTime);
    await platform.scheduleDailyReminder(
      hour: hour,
      minute: minute,
      title: title,
      body: body,
    );
    _save(state.copyWith(osReminderEnabled: true));
    return true;
  }

  /// Reschedules the OS reminder when the user changes `reminderTime`.
  Future<void> rescheduleIfEnabled({
    required String reminderTime,
    required String title,
    required String body,
  }) async {
    if (!state.osReminderEnabled) return;
    final (hour, minute) = _parseTime(reminderTime);
    await ref.read(mobileUxPlatformProvider).scheduleDailyReminder(
          hour: hour,
          minute: minute,
          title: title,
          body: body,
        );
  }

  (int, int) _parseTime(String reminderTime) {
    final parts = reminderTime.split(':');
    final hour = int.tryParse(parts[0]) ?? 7;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return (hour.clamp(0, 23), minute.clamp(0, 59));
  }
}

/// The prayer session (active devotion, step, intentions, history).
/// Persisted after every transition, so a killed app resumes exactly
/// where the person stopped (MOBILE_PORT_GUIDE.md §4).
final prayerSessionProvider =
    NotifierProvider<PrayerSessionNotifier, PrayerSessionState>(PrayerSessionNotifier.new);

class PrayerSessionNotifier extends Notifier<PrayerSessionState> {
  @override
  PrayerSessionState build() => ref.watch(persistenceProvider).loadPrayerSession();

  DateTime get _now => ref.read(clockProvider)();

  void _commit(PrayerSessionState next) {
    if (identical(next, state)) return;
    state = next;
    ref.read(persistenceProvider).savePrayerSession(next);
  }

  void start({DevotionType? devotion, MysteryType? mysteryType}) =>
      _commit(initRosary(state, devotion: devotion, mysteryType: mysteryType, now: _now));

  void advance(int totalSteps) => _commit(advanceStep(state, totalSteps, now: _now));

  void back() => _commit(previousStep(state));

  void jumpTo(int index) => _commit(setStep(state, index));

  void addIntentionText(String intention) => _commit(addIntention(state, intention));

  void removeIntentionAt(int index) => _commit(removeIntention(state, index));

  void updateReflection(String reflection) => _commit(setReflection(state, reflection));

  void complete() => _commit(completeRosary(state, now: _now));

  void discard() => _commit(discardSession(state, _now));
}

/// Data ownership actions (Settings): JSON export and complete deletion.
final dataOwnershipProvider = Provider<DataOwnership>(DataOwnership.new);

class DataOwnership {
  DataOwnership(this._ref);

  final Ref _ref;

  String exportJson() => _ref.read(persistenceProvider).exportJson();

  /// Restores a schema-validated Evangelizae backup ([exportJson] output)
  /// into the local store and rehydrates the in-memory state from it.
  /// Returns how many entries were restored; throws [FormatException] when
  /// the payload is not a genuine Evangelizae export.
  int restoreFromJson(String raw) {
    final restored = _ref.read(persistenceProvider).importJson(raw);
    _ref.invalidate(preferencesProvider);
    _ref.invalidate(mobileUxProvider);
    _ref.invalidate(prayerSessionProvider);
    _ref.invalidate(dailyLiturgyProvider);
    return restored;
  }

  /// Removes every `evangelizae-*` key, cancels any scheduled OS reminder,
  /// and rehydrates the in-memory state from the now-empty store.
  Future<void> deleteAll() async {
    await _ref.read(mobileUxPlatformProvider).cancelDailyReminder();
    _ref.read(persistenceProvider).deleteAll();
    _ref.invalidate(preferencesProvider);
    _ref.invalidate(mobileUxProvider);
    _ref.invalidate(prayerSessionProvider);
    _ref.invalidate(dailyLiturgyProvider);
  }
}
