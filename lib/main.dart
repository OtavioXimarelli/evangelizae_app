import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'navigation/deep_link_coordinator.dart';
import 'state/home_widget_sync.dart';
import 'state/home_widget_snapshot_adapter.dart';
import 'state/providers.dart';
import 'package:isar_community/isar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rive/rive.dart' show RiveNative, RiveNativeReady;

import 'features/liturgy/liturgy_page.dart';
import 'features/onboarding/rive_onboarding_page.dart';
import 'features/rosary/rosary_page.dart';
import 'features/rosary/prayer_launcher.dart';
import 'features/rosary/rosary_prayer_screen.dart';
import 'features/sanctuary/intentions_book_sheet.dart';
import 'features/sanctuary/sanctuary_page.dart';
import 'features/settings/settings_page.dart';
import 'features/shared/chapel_icons.dart';
import 'features/shared/paper_grain.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_localizations_pt.dart';
import 'storage/isar_store.dart';
import 'storage/store_entry.dart';
import 'theme/app_theme.dart';
import 'theme/chapel_tokens.dart';

Future<bool> _initRiveRuntime() async {
  try {
    final init = await RiveNative.init();
    return init is RiveNativeReady;
  } catch (_) {
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // The liturgical day follows America/Sao_Paulo semantics (AGENTS.md);
  // the domain needs the bundled IANA database before first use.
  initTimeZoneDatabase();

  // Initialize Rive native runtime gracefully; failures fall back to WelcomePage.
  final riveReady = await _initRiveRuntime();

  // Local-first store: app-private support directory (not user-visible
  // documents), opened once before the first frame so persisted state is
  // read synchronously and the first screen is already the real one.
  final directory = await getApplicationSupportDirectory();
  final isar = await Isar.open(
    [StoreEntrySchema],
    directory: directory.path,
    name: 'evangelizae',
  );
  final store = IsarStore(isar);

  runApp(
    ProviderScope(
      overrides: [
        storeProvider.overrideWithValue(store),
        riveRuntimeReadyProvider.overrideWithValue(riveReady),
      ],
      child: const EvangelizaeApp(),
    ),
  );
}

class EvangelizaeApp extends ConsumerStatefulWidget {
  const EvangelizaeApp({super.key});

  @override
  ConsumerState<EvangelizaeApp> createState() => _EvangelizaeAppState();
}

class _EvangelizaeAppState extends ConsumerState<EvangelizaeApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _deepLinkCoordinator = DeepLinkCoordinator();
  final _shellTabIndex = ValueNotifier<int>(0);
  bool _pendingDeepLinkScheduled = false;
  HomeWidgetSyncCoordinator? _widgetCoordinator;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final platform = ref.read(mobileUxPlatformProvider);
    platform.getInitialDeepLink().then(_handleDeepLink);
    _deepLinkSubscription = platform.deepLinkStream().listen(
      _handleDeepLink,
      onError: (_) {},
    );
    _widgetCoordinator = HomeWidgetSyncCoordinator(
      ref,
      () async => jsonEncode((await buildHomeWidgetSnapshotFromRef(ref)).toJson()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _widgetCoordinator?.requestSync(immediate: true);
      if (!mounted) return;
      ref
          .read(mobileUxPlatformProvider)
          .configureBackgroundLiturgySync(apiBaseUrl: resolveApiBaseUrl(apiBaseUrl))
          .ignore();
      unawaited(_ingestBackgroundLiturgyCache());
      if (ref.read(mobileUxProvider).osReminderEnabled) {
        final prefs = ref.read(preferencesProvider);
        final l10n = AppLocalizationsPt();
        ref
            .read(mobileUxProvider.notifier)
            .rescheduleIfEnabled(
              reminderTime: prefs.reminderTime,
              title: l10n.sanctuaryReminderTitle,
              body: l10n.sanctuaryReminderBody,
            )
            .ignore();
      }
    });
  }

  StreamSubscription<String?>? _deepLinkSubscription;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _deepLinkSubscription?.cancel();
    _widgetCoordinator?.dispose();
    super.dispose();
  }

  Future<void> _ingestBackgroundLiturgyCache() async {
    try {
      final rawMap =
          await ref.read(mobileUxPlatformProvider).consumeBackgroundLiturgyCache();
      if (rawMap.isEmpty || !mounted) return;
      final client = ref.read(liturgyClientProvider);
      final timeZone = await client.resolveTimeZone();
      if (!mounted) return;
      final ingested = client.ingestCachedPayloads(rawMap);
      if (ingested > 0 && mounted) {
        ref.read(liturgySyncProvider.notifier).refreshStatus();
        final current = ref.read(dailyLiturgyProvider).asData?.value;
        final todayKey = getDateKeyInTimeZone(
          ref.read(clockProvider)(),
          timeZone: timeZone,
        );
        if (current == null || current.date != todayKey) {
          ref.invalidate(dailyLiturgyProvider);
        }
        _widgetCoordinator?.requestSync(immediate: true);
      }
    } catch (_) {
      // best-effort
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_ingestBackgroundLiturgyCache());
    final liturgyState = ref.read(dailyLiturgyProvider);
    final current = liturgyState.asData?.value;
    final hasError = liturgyState.hasError;
    if (!hasError && current == null) return;
    final client = ref.read(liturgyClientProvider);
    final now = ref.read(clockProvider)();
    unawaited(() async {
      final timeZone = await client.resolveTimeZone();
      if (!mounted) return;
      final todayKey = getDateKeyInTimeZone(now, timeZone: timeZone);
      if (hasError || (current != null && current.date != todayKey)) {
        ref.invalidate(dailyLiturgyProvider);
        ref.read(liturgySyncProvider.notifier).refreshStatus();
        _widgetCoordinator?.requestSync(immediate: true);
      }
    }());
  }

  void _handleDeepLink(String? raw) {
    final route = DeepLinkCoordinator.normalize(raw);
    if (route == null) return;
    final isOnboarded = ref.read(preferencesProvider).onboardedAt != null;
    if (!isOnboarded) {
      _deepLinkCoordinator.hold(route);
      return;
    }
    _routeDeepLink(route);
  }

  void _routeDeepLink(String route) {
    void dispatch() {
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;

      switch (route) {
        case 'pray':
          final ctx = navigator.overlay?.context;
          if (ctx != null) PrayerLauncher.launch(ctx);
          break;
        case 'sanctuary':
          navigator.popUntil((r) => r.isFirst);
          _shellTabIndex.value = 0;
          break;
        case 'liturgy':
          navigator.popUntil((r) => r.isFirst);
          _shellTabIndex.value = 2;
          break;
        case 'intentions':
          navigator.popUntil((r) => r.isFirst);
          _shellTabIndex.value = 0;
          final c = navigator.overlay?.context;
          if (c != null) showIntentionsBookSheet(c);
          break;
      }
    }

    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle &&
        _navigatorKey.currentState != null) {
      dispatch();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => dispatch());
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }



  void _openDirectRosaryAfterOnboarding() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PrayerSessionState>(prayerSessionProvider, (prev, next) {
      final immediate = prev == null ||
          prev.sessionStartedAt != next.sessionStartedAt ||
          prev.isCompleted != next.isCompleted ||
          prev.activeDevotion != next.activeDevotion ||
          prev.activeMysteryType != next.activeMysteryType;
      _widgetCoordinator?.requestSync(immediate: immediate);
    });
    ref.listen<MobileUxPreferences>(mobileUxProvider, (_, _) => _widgetCoordinator?.requestSync(immediate: true));
    ref.listen<Preferences>(preferencesProvider, (_, _) => _widgetCoordinator?.requestSync(immediate: true));
    ref.listen<IntentionsBookState>(intentionsBookProvider, (_, _) => _widgetCoordinator?.requestSync(immediate: true));
    ref.listen<AsyncValue<DailyLiturgy>>(dailyLiturgyProvider, (_, _) => _widgetCoordinator?.requestSync(immediate: true));
    ref.listen<LiturgySyncState>(liturgySyncProvider, (prev, next) {
      if (prev != null && prev.isSyncing && !next.isSyncing) {
        _widgetCoordinator?.requestSync(immediate: true);
      }
    });

    // Season accent overrides brass on accents and ornament only (§6.4).
    final season = getDayContext(ref.watch(clockProvider)()).season;
    final theme = ref.watch(preferencesProvider.select((preferences) => preferences.theme));
    final isOnboarded = ref.watch(preferencesProvider.select((preferences) => preferences.onboardedAt != null));

    if (isOnboarded && _deepLinkCoordinator.pending != null && !_pendingDeepLinkScheduled) {
      _pendingDeepLinkScheduled = true;
      final route = _deepLinkCoordinator.consume()!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _routeDeepLink(route);
        _pendingDeepLinkScheduled = false;
      });
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      onGenerateTitle: (context) => 'Evangelizae',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(season),
      darkTheme: AppTheme.dark(season),
      themeMode: switch (theme) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      },
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
          systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: PaperGrainOverlay(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        AppLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      // Beta ships pt-BR only (ux_polish_plan 17.1-17.2); keep explicit pt locale
      // until app_en.arb / app_es.arb are complete.
      locale: const Locale('pt'),
      home: isOnboarded
          ? AppShell(
              tabIndex: _shellTabIndex,
              onOpenBook: () {
                final ctx = _navigatorKey.currentState?.overlay?.context;
                if (ctx != null) showIntentionsBookSheet(ctx);
              },
            )
          : RiveOnboardingPage(
              onStartDirectRosaryFromRoot: _openDirectRosaryAfterOnboarding,
            ),
    );
  }
}

/// Minimal navigation (§7.3): Santuário, Rosário, Liturgia, Ajustes.
/// The sanctuary is home; no hamburger menus hiding prayer.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.tabIndex,
    this.onOpenBook,
  });

  final ValueNotifier<int> tabIndex;
  final VoidCallback? onOpenBook;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final List<ScrollController> _tabScrollControllers;
  late final AnimationController _tabFadeController;
  late final Animation<double> _tabFadeAnimation;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.tabIndex.value.clamp(0, 3);
    _tabScrollControllers = List<ScrollController>.generate(
      4,
      (_) => ScrollController(),
    );
    _tabFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );
    _tabFadeAnimation = CurvedAnimation(
      parent: _tabFadeController,
      curve: AppTheme.sacredCurve,
    );
    widget.tabIndex.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final next = widget.tabIndex.value.clamp(0, 3);
    if (next != _selectedIndex && mounted) {
      setState(() => _selectedIndex = next);
      _runTabFade();
    }
  }

  void _runTabFade() {
    if (!mounted) return;
    final duration = chapelMotion(context, 180);
    _tabFadeController.duration = duration;
    if (duration == Duration.zero) {
      _tabFadeController.value = 1.0;
    } else {
      _tabFadeController.forward(from: 0.0);
    }
  }

  void _selectTab(int index) {
    final target = index.clamp(0, 3);
    if (target == _selectedIndex) {
      final controller = _tabScrollControllers[target];
      if (controller.hasClients && controller.offset > 0) {
        final scrollDuration = chapelMotion(context, 220);
        if (scrollDuration == Duration.zero) {
          controller.jumpTo(0);
        } else {
          controller.animateTo(
            0,
            duration: scrollDuration,
            curve: AppTheme.sacredCurve,
          );
        }
      }
      return;
    }
    setState(() => _selectedIndex = target);
    if (widget.tabIndex.value != target) {
      widget.tabIndex.value = target;
    }
    _runTabFade();
  }

  @override
  void dispose() {
    widget.tabIndex.removeListener(_onTabChanged);
    _tabFadeController.dispose();
    for (final controller in _tabScrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Scaffold(
      body: FadeTransition(
        opacity: _tabFadeAnimation,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            SanctuaryPage(
              scrollController: _tabScrollControllers[0],
              onBeginRosary: () => _selectTab(1),
              onOpenLiturgy: () => _selectTab(2),
            ),
            RosaryPage(
              scrollController: _tabScrollControllers[1],
              onReturnToSanctuary: () => _selectTab(0),
            ),
            LiturgyPage(
              scrollController: _tabScrollControllers[2],
              onOpenRosary: () => _selectTab(1),
            ),
            SettingsPage(
              scrollController: _tabScrollControllers[3],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Semantics(
        container: true,
        label: l10n.navigationMobileLabel,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.rule)),
          ),
          child: NavigationBar(
            height: textScale >= 1.8 ? 64 : (textScale >= 1.3 ? 78 : 68),
            labelBehavior: textScale >= 1.8
                ? NavigationDestinationLabelBehavior.alwaysHide
                : NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: _selectedIndex,
            onDestinationSelected: _selectTab,
            destinations: [
              NavigationDestination(
                icon: const ChapelArchIcon(selected: false),
                selectedIcon: const ChapelArchIcon(selected: true),
                label: l10n.navigationHome,
                tooltip: l10n.navigationHome,
              ),
              NavigationDestination(
                icon: const ChapelRosaryIcon(selected: false),
                selectedIcon: const ChapelRosaryIcon(selected: true),
                label: l10n.navigationRosary,
                tooltip: l10n.navigationRosary,
              ),
              NavigationDestination(
                icon: const ChapelCodexIcon(selected: false),
                selectedIcon: const ChapelCodexIcon(selected: true),
                label: l10n.navigationLiturgy,
                tooltip: l10n.navigationLiturgy,
              ),
              NavigationDestination(
                icon: const ChapelSlidersIcon(selected: false),
                selectedIcon: const ChapelSlidersIcon(selected: true),
                label: l10n.navigationSettings,
                tooltip: l10n.navigationSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
