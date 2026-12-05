import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Base URL of the `evangelizae-v1` API. Defaults to production; override
/// at build time for staging/local backends:
/// `flutter run --dart-define=EVANGELIZAE_API_BASE_URL=http://10.0.2.2:8080`.
/// An empty override means "not configured": the client then reports
/// `LITURGY_API_URL_MISSING` and falls back honestly (cache → embedded).
const apiBaseUrl = String.fromEnvironment(
  'EVANGELIZAE_API_BASE_URL',
  defaultValue: 'https://api.evangelizae.com',
);

final liturgyClientProvider = Provider<LiturgyClient>(
  (ref) => LiturgyClient(
    apiBaseUrl: () => apiBaseUrl,
    store: ref.watch(storeProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Today's daily liturgy resolved via [LiturgyClient] with honest freshness
/// states (`LIVE`, `CACHED`, `EMBEDDED`) or an explicit failure.
final dailyLiturgyProvider = AsyncNotifierProvider<DailyLiturgyNotifier, DailyLiturgy>(
  DailyLiturgyNotifier.new,
);

class DailyLiturgyNotifier extends AsyncNotifier<DailyLiturgy> {
  @override
  Future<DailyLiturgy> build() => ref.watch(liturgyClientProvider).getDailyLiturgy();

  Future<void> refresh({bool force = true}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(liturgyClientProvider).getDailyLiturgy(force: force),
    );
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

  /// Removes every `evangelizae-*` key and rehydrates the in-memory state
  /// from the now-empty store, so no stale data survives on screen.
  void deleteAll() {
    _ref.read(persistenceProvider).deleteAll();
    _ref.invalidate(preferencesProvider);
    _ref.invalidate(prayerSessionProvider);
    _ref.invalidate(dailyLiturgyProvider);
  }
}
