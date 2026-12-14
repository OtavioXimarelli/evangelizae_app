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

import 'features/liturgy/liturgy_page.dart';
import 'features/onboarding/welcome_page.dart';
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
import 'platform/mobile_ux_platform.dart';
import 'storage/isar_store.dart';
import 'storage/store_entry.dart';
import 'theme/app_theme.dart';
import 'theme/chapel_tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The liturgical day follows America/Sao_Paulo semantics (AGENTS.md);
  // the domain needs the bundled IANA database before first use.
  initTimeZoneDatabase();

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
  final persistence = PersistenceService(store: store);
  final ux = persistence.loadMobileUx();
  if (ux.osReminderEnabled) {
    final prefs = persistence.loadPreferences();
    final parts = prefs.reminderTime.split(':');
    final l10n = AppLocalizationsPt();
    const MethodChannelMobileUxPlatform()
        .scheduleDailyReminder(
          hour: (int.tryParse(parts[0]) ?? 7).clamp(0, 23),
          minute: (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0).clamp(0, 59),
          title: l10n.sanctuaryReminderTitle,
          body: l10n.sanctuaryReminderBody,
        )
        .ignore();
  }

  runApp(
    ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const EvangelizaeApp(),
    ),
  );
}

class EvangelizaeApp extends ConsumerStatefulWidget {
  const EvangelizaeApp({super.key});

  @override
  ConsumerState<EvangelizaeApp> createState() => _EvangelizaeAppState();
}

class _EvangelizaeAppState extends ConsumerState<EvangelizaeApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _deepLinkCoordinator = DeepLinkCoordinator();
  final _shellTabIndex = ValueNotifier<int>(0);
  bool _pendingDeepLinkScheduled = false;
  HomeWidgetSyncCoordinator? _widgetCoordinator;

  @override
  void initState() {
    super.initState();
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _widgetCoordinator?.requestSync(immediate: true));
  }

  StreamSubscription<String?>? _deepLinkSubscription;

  @override
  void dispose() {
    _deepLinkSubscription?.cancel();
    _widgetCoordinator?.dispose();
    super.dispose();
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
        final tokens = ChapelTokens.of(context);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: tokens.paper,
          systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarDividerColor: tokens.rule,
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
      locale: const Locale('pt'),
      home: isOnboarded
          ? AppShell(
              tabIndex: _shellTabIndex,
              onOpenBook: () {
                final ctx = _navigatorKey.currentState?.overlay?.context;
                if (ctx != null) showIntentionsBookSheet(ctx);
              },
            )
          : WelcomePage(onStartDirectRosaryFromRoot: _openDirectRosaryAfterOnboarding),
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

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.tabIndex.value.clamp(0, 3);
    widget.tabIndex.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final next = widget.tabIndex.value.clamp(0, 3);
    if (next != _selectedIndex && mounted) {
      setState(() => _selectedIndex = next);
    }
  }

  @override
  void dispose() {
    widget.tabIndex.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ChapelTokens.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          SanctuaryPage(
            onBeginRosary: () => setState(() => _selectedIndex = 1),
            onOpenLiturgy: () => setState(() => _selectedIndex = 2),
          ),
          RosaryPage(
            onReturnToSanctuary: () => setState(() => _selectedIndex = 0),
          ),
          LiturgyPage(
            onOpenRosary: () => setState(() => _selectedIndex = 1),
          ),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: Semantics(
        container: true,
        label: l10n.navigationMobileLabel,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.rule)),
          ),
          child: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
              widget.tabIndex.value = index;
            },
            destinations: [
              NavigationDestination(
                icon: const ChapelArchIcon(selected: false),
                selectedIcon: const ChapelArchIcon(selected: true),
                label: l10n.navigationHome,
              ),
              NavigationDestination(
                icon: const ChapelRosaryIcon(selected: false),
                selectedIcon: const ChapelRosaryIcon(selected: true),
                label: l10n.navigationRosary,
              ),
              NavigationDestination(
                icon: const ChapelCodexIcon(selected: false),
                selectedIcon: const ChapelCodexIcon(selected: true),
                label: l10n.navigationLiturgy,
              ),
              NavigationDestination(
                icon: const ChapelSlidersIcon(selected: false),
                selectedIcon: const ChapelSlidersIcon(selected: true),
                label: l10n.navigationSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
