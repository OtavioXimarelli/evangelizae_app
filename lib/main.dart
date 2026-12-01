import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import 'features/liturgy/liturgy_page.dart';
import 'features/rosary/rosary_page.dart';
import 'features/sanctuary/sanctuary_page.dart';
import 'features/settings/settings_page.dart';
import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The liturgical day follows America/Sao_Paulo semantics (AGENTS.md);
  // the domain needs the bundled IANA database before first use.
  initTimeZoneDatabase();
  runApp(const EvangelizaeApp());
}

class EvangelizaeApp extends StatelessWidget {
  const EvangelizaeApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Season accent overrides brass on accents and ornament only (§6.4).
    final season = getDayContext(DateTime.now()).season;
    return MaterialApp(
      onGenerateTitle: (context) => 'Evangelizae',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(season),
      darkTheme: AppTheme.dark(season),
      themeMode: ThemeMode.system,
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        AppLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: const AppShell(),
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
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          SanctuaryPage(onBeginRosary: () => setState(() => _selectedIndex = 1)),
          const RosaryPage(),
          const LiturgyPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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
    );
  }
}
