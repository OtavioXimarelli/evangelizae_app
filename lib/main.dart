import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'features/liturgy/liturgy_page.dart';
import 'features/onboarding/welcome_page.dart';
import 'features/rosary/rosary_page.dart';
import 'features/rosary/rosary_prayer_screen.dart';
import 'features/sanctuary/sanctuary_page.dart';
import 'features/settings/settings_page.dart';
import 'features/shared/paper_grain.dart';
import 'l10n/app_localizations.dart';
import 'l10n/app_localizations_pt.dart';
import 'platform/mobile_ux_platform.dart';
import 'state/providers.dart';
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

  void _openDirectRosaryAfterOnboarding() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(builder: (context) => const RosaryPrayerScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Season accent overrides brass on accents and ornament only (§6.4).
    final season = getDayContext(ref.watch(clockProvider)()).season;
    final theme = ref.watch(preferencesProvider.select((preferences) => preferences.theme));
    final isOnboarded = ref.watch(preferencesProvider.select((preferences) => preferences.onboardedAt != null));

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
          ? const AppShell()
          : WelcomePage(onStartDirectRosaryFromRoot: _openDirectRosaryAfterOnboarding),
    );
  }
}

/// Minimal navigation (§7.3): Santuário, Rosário, Liturgia, Ajustes.
/// The sanctuary is home; no hamburger menus hiding prayer.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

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
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: l10n.navigationHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.spa_outlined),
                selectedIcon: const Icon(Icons.spa),
                label: l10n.navigationRosary,
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book),
                label: l10n.navigationLiturgy,
              ),
              NavigationDestination(
                icon: const Icon(Icons.tune_outlined),
                selectedIcon: const Icon(Icons.tune),
                label: l10n.navigationSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
