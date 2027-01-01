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
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1`
/// (legacy `EVANGELIZAE_API_BASE_URL` is also accepted).
/// An empty override means "not configured": the client then reports
/// `LITURGY_API_URL_MISSING` and falls back honestly (cache → embedded).
const apiBaseUrl = bool.hasEnvironment('API_BASE_URL')
    ? String.fromEnvironment('API_BASE_URL')
    : String.fromEnvironment(
        'EVANGELIZAE_API_BASE_URL',
        defaultValue: 'https://api.evangelizae.com/api/v1',
      );

/// Normalizes a configured API base URL so bare hosts (e.g.
/// `https://api.evangelizae.com` or `http://10.0.2.2:8080`) automatically
/// resolve to `/api/v1`, while preserving an empty string (`not configured`)
/// and any explicit non-root path.
String resolveApiBaseUrl(String raw) {
  final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri != null && (uri.path.isEmpty || uri.path == '/')) {
    return '$trimmed/api/v1';
  }
  return trimmed;
}

final offlineLiturgyPackProvider = Provider<OfflineLiturgyPack>(
  (ref) => OfflineLiturgyPack(),
);

/// Coverage label of the bundled offline liturgy pack (e.g. "4 datas integradas"),
/// loaded lazily; falls back to the built-in default label when the asset
/// is unavailable.
final offlineLiturgyCoverageProvider = FutureProvider<String>((ref) async {
  final pack = ref.watch(offlineLiturgyPackProvider);
  await pack.ensureLoaded();
  return pack.coverageLabel;
});

/// Active IANA time zone reported by the device (falls back to
/// [kLiturgicalTimeZone] when unavailable or invalid).
final deviceTimeZoneProvider = FutureProvider<String>((ref) async {
  return resolveValidIanaTimeZone(
    await ref.watch(mobileUxPlatformProvider).getLocalTimeZone(),
  );
});

final liturgyClientProvider = Provider<LiturgyClient>(
  (ref) {
    final pack = ref.watch(offlineLiturgyPackProvider);
    final platform = ref.watch(mobileUxPlatformProvider);
    return LiturgyClient(
      apiBaseUrl: () => resolveApiBaseUrl(apiBaseUrl),
      store: ref.watch(storeProvider),
      now: ref.watch(clockProvider),
      offlinePackLookup: pack.lookup,
      timeZoneProvider: platform.getLocalTimeZone,
    );
  },
);

/// Status of the local 7-day rolling liturgy cache (`evangelizae-liturgy-v3-*`
/// and `evangelizae-liturgy-sync-v1`).
class LiturgySyncState {
  const LiturgySyncState({
    required this.cachedWindowDays,
    required this.windowDays,
    required this.lastSyncAt,
    required this.isSyncing,
  });

  final int cachedWindowDays;
  final int windowDays;
  final String? lastSyncAt;
  final bool isSyncing;

  LiturgySyncState copyWith({
    int? cachedWindowDays,
    int? windowDays,
    String? lastSyncAt,
    bool clearLastSyncAt = false,
    bool? isSyncing,
  }) {
    return LiturgySyncState(
      cachedWindowDays: cachedWindowDays ?? this.cachedWindowDays,
      windowDays: windowDays ?? this.windowDays,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

/// Manages 7-day rolling liturgy cache status and background/manual syncing.
/// `build()` is strictly synchronous against local storage (no network calls).
final liturgySyncProvider = NotifierProvider<LiturgySyncNotifier, LiturgySyncState>(
  LiturgySyncNotifier.new,
);

class LiturgySyncNotifier extends Notifier<LiturgySyncState> {
  @override
  LiturgySyncState build() {
    final client = ref.watch(liturgyClientProvider);
    final meta = client.readSyncMeta();
    return LiturgySyncState(
      cachedWindowDays: client.countCachedInWindow(),
      windowDays: LiturgyClient.weeklyWindowDays,
      lastSyncAt: meta.lastSyncAt,
      isSyncing: false,
    );
  }

  void refreshStatus() {
    final client = ref.read(liturgyClientProvider);
    final meta = client.readSyncMeta();
    state = LiturgySyncState(
      cachedWindowDays: client.countCachedInWindow(),
      windowDays: LiturgyClient.weeklyWindowDays,
      lastSyncAt: meta.lastSyncAt,
      isSyncing: false,
    );
  }

  Future<int> syncNow({bool onlyIfDue = false}) async {
    final client = ref.read(liturgyClientProvider);
    final store = ref.read(storeProvider);
    if (state.isSyncing || (onlyIfDue && !client.shouldSyncWeeklyWindow())) {
      return 0;
    }
    state = state.copyWith(isSyncing: true);
    client.pruneStaleCache(store);
    final written = await client.syncWeeklyWindow();
    if (!ref.mounted) return written;
    final meta = client.readSyncMeta();
    state = LiturgySyncState(
      cachedWindowDays: client.countCachedInWindow(),
      windowDays: LiturgyClient.weeklyWindowDays,
      lastSyncAt: meta.lastSyncAt,
      isSyncing: false,
    );
    if (written > 0 && !onlyIfDue) {
      ref.invalidate(dailyLiturgyProvider);
    }
    return written;
  }
}

/// Today's daily liturgy resolved via [LiturgyClient] with honest freshness
/// states (`LIVE`, `CACHED`, `EMBEDDED`) or an explicit failure. Also prunes
/// stale >7-day cache keys and silently syncs the 7-day rolling window when due.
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
    if (client.shouldSyncWeeklyWindow()) {
      Future<void>.microtask(() {
        if (ref.mounted) {
          ref.read(liturgySyncProvider.notifier).syncNow(onlyIfDue: true);
        }
      });
    }
    return result;
  }

  Future<void> refresh({bool force = true}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final client = ref.read(liturgyClientProvider);
      final result = await client.getDailyLiturgy(force: force);
      if (result.source.freshness == LiturgyFreshness.live ||
          client.shouldSyncWeeklyWindow()) {
        Future<void>.microtask(() {
          if (ref.mounted) {
            ref.read(liturgySyncProvider.notifier).syncNow(onlyIfDue: false);
          }
        });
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

  void setWidgetPalette(WidgetPalette palette) =>
      _save(state.copyWith(widgetPalette: palette));

  void dismissFocusPrompt() => _save(state.copyWith(focusPromptDismissed: true));

  void dismissPersonalizePrompt() =>
      _save(state.copyWith(personalizePromptDismissed: true));

  void markPrayerTapHintSeen() =>
      _save(state.copyWith(prayerTapHintSeen: true));

  void markFeedbackPrompted(String dateKey) =>
      _save(state.copyWith(lastFeedbackPromptDate: dateKey));

  void setPrayerDisplayMode(PrayerDisplayMode mode) =>
      _save(state.copyWith(prayerDisplayMode: mode));

  void setPrayerLanguageMode(PrayerLanguageMode mode) =>
      _save(state.copyWith(prayerLanguageMode: mode));

  void setHailMaryClausesEnabled(bool enabled) =>
      _save(state.copyWith(hailMaryClausesEnabled: enabled));

  void setIncludeClosingLitany(bool enabled) =>
      _save(state.copyWith(includeClosingLitany: enabled));

  void setMysterySilenceCueEnabled(bool enabled) =>
      _save(state.copyWith(mysterySilenceCueEnabled: enabled));

  void setAutoAdvanceEnabled(bool enabled) =>
      _save(state.copyWith(autoAdvanceEnabled: enabled));

  void setAutoAdvancePace(AutoAdvancePace pace) =>
      _save(state.copyWith(autoAdvancePace: pace));

  void setAutoAdvanceCustomSeconds(int seconds) => _save(
        state.copyWith(
          autoAdvanceCustomSeconds: clampAutoAdvanceSeconds(seconds),
        ),
      );

  void setAutoAdvanceProportional(bool proportional) =>
      _save(state.copyWith(autoAdvanceProportional: proportional));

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

  void start({DevotionType? devotion, MysteryType? mysteryType}) {
    var next = initRosary(state, devotion: devotion, mysteryType: mysteryType, now: _now);
    if (next.intentions.isEmpty) {
      final seeded = seedSessionIntentions(ref.read(intentionsBookProvider));
      for (final text in seeded) {
        next = addIntention(next, text);
      }
    }
    _commit(next);
  }

  void advance(int totalSteps) => _commit(advanceStep(state, totalSteps, now: _now));

  void back() => _commit(previousStep(state));

  void jumpTo(int index) => _commit(setStep(state, index));


  void addIntentionText(String intention) => _commit(addIntention(state, intention));

  void removeIntentionAt(int index) => _commit(removeIntention(state, index));

  void updateReflection(String reflection) => _commit(setReflection(state, reflection));

  void complete() => _commit(completeRosary(state, now: _now));

  void discard() => _commit(discardSession(state, _now));
}

/// Persistent intention book (Caderno de Intenções), hydrated synchronously
/// from the store and written back on every change.
final intentionsBookProvider =
    NotifierProvider<IntentionsBookNotifier, IntentionsBookState>(IntentionsBookNotifier.new);

class IntentionsBookNotifier extends Notifier<IntentionsBookState> {
  int _idCounter = 0;

  @override
  IntentionsBookState build() => ref.watch(persistenceProvider).loadIntentionsBook();

  DateTime get _now => ref.read(clockProvider)();

  void _commit(IntentionsBookState next) {
    if (identical(next, state)) return;
    state = next;
    ref.read(persistenceProvider).saveIntentionsBook(next);
  }

  String _newId() => 'intention-${_now.microsecondsSinceEpoch}-${_idCounter++}';

  String _nowIso() => jsIsoString(_now);

  bool add(String text) {
    final next = addPersonalIntention(state, text, id: _newId(), createdAt: _nowIso());
    if (identical(next, state)) return false;
    _commit(next);
    return true;
  }

  bool addIntention(String text) => add(text);

  bool addEntry(String text) => add(text);

  bool create(String text) => add(text);

  void edit(Object? target, String text) =>
      _commit(editPersonalIntention(state, target, text));

  void editIntention(Object? target, String text) => edit(target, text);

  void update(Object? target, String text) => edit(target, text);

  void updateIntention(Object? target, String text) => edit(target, text);

  void remove(Object? target) => _commit(removePersonalIntention(state, target));

  void removeIntention(Object? target) => remove(target);

  void delete(Object? target) => remove(target);

  void deleteIntention(Object? target) => remove(target);

  void pin(Object? target) => _commit(pinPersonalIntention(state, target));

  void pinIntention(Object? target) => pin(target);

  void unpin([Object? target]) => _commit(unpinPersonalIntention(state, target));

  void unpinIntention([Object? target]) => unpin(target);

  void commitDrafts(List<String> texts) {
    var next = state;
    for (final raw in texts) {
      final text = raw.trim();
      if (text.isEmpty) continue;
      if (next.intentions.any((i) => i.text == text)) continue;
      next = addPersonalIntention(next, text, id: _newId(), createdAt: _nowIso());
    }
    _commit(next);
  }

  void commitIntentions(List<String> texts) => commitDrafts(texts);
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
    _ref.invalidate(intentionsBookProvider);
    _ref.invalidate(dailyLiturgyProvider);
    _ref.invalidate(liturgySyncProvider);
    return restored;
  }

  /// Removes every `evangelizae-*` key, cancels any scheduled OS reminder,
  /// clears the native widget snapshot, and rehydrates the in-memory state.
  /// A failure to clear the native snapshot propagates so the caller does not
  /// report success while personal data remains on the home screen.
  Future<void> deleteAll() async {
    await _ref.read(mobileUxPlatformProvider).cancelDailyReminder();
    await _ref.read(mobileUxPlatformProvider).clearHomeWidgetSnapshot();
    _ref.read(persistenceProvider).deleteAll();
    _ref.invalidate(preferencesProvider);
    _ref.invalidate(mobileUxProvider);
    _ref.invalidate(prayerSessionProvider);
    _ref.invalidate(intentionsBookProvider);
    _ref.invalidate(dailyLiturgyProvider);
    _ref.invalidate(liturgySyncProvider);
  }
}

/// Whether `RiveNative.init()` succeeded with the native Rive renderer.
/// Defaults to `false` so headless widget tests remain deterministic and
/// gracefully render the native Flutter `WelcomePage` fallback.
final riveRuntimeReadyProvider = Provider<bool>((ref) => false);
