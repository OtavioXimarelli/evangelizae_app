import 'package:evangelizae_app/features/onboarding/rive_onboarding_page.dart';
import 'package:evangelizae_app/features/onboarding/welcome_page.dart';
import 'package:evangelizae_app/l10n/app_localizations.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_app/theme/app_theme.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapWithApp({
  required Widget child,
  required MemoryStore store,
  bool riveReady = false,
  bool disableAnimations = false,
}) {
  final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      riveRuntimeReadyProvider.overrideWithValue(riveReady),
    ],
    child: MaterialApp(
      theme: AppTheme.light(LiturgicalSeason.ordinary),
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        AppLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: child,
      ),
    ),
  );
}

void main() {
  setUpAll(initTimeZoneDatabase);

  group('RiveOnboardingPage geometry helpers', () {
    test('fitContainArtboardRect matches exact 390x844 viewport', () {
      final rect = fitContainArtboardRect(const Size(390, 844));
      expect(rect, const Rect.fromLTWH(0, 0, 390, 844));
    });

    test('fitContainArtboardRect centers vertically on tall phones', () {
      final rect = fitContainArtboardRect(const Size(412, 915));
      expect(rect.width, closeTo(412, 0.01));
      expect(rect.height, closeTo(412 * (844 / 390), 0.01));
      expect(rect.left, closeTo(0, 0.01));
      expect(rect.top, closeTo((915 - rect.height) / 2, 0.01));
    });

    test('fitContainArtboardRect centers horizontally on wide tablets', () {
      final rect = fitContainArtboardRect(const Size(800, 1024));
      expect(rect.height, closeTo(1024, 0.01));
      expect(rect.width, closeTo(1024 * (390 / 844), 0.01));
      expect(rect.top, closeTo(0, 0.01));
      expect(rect.left, closeTo((800 - rect.width) / 2, 0.01));
    });

    test('artboardSlotToViewportRect maps NameFieldBg slot proportionally', () {
      final artboardRect = fitContainArtboardRect(const Size(780, 1688));
      final mapped = artboardSlotToViewportRect(artboardRect, kRiveNameFieldSlot);
      expect(mapped, const Rect.fromLTWH(56, 856, 668, 112));
    });
  });

  group('RiveOnboardingPage fallbacks', () {
    testWidgets('falls back to WelcomePage when riveRuntimeReady is false',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          store: MemoryStore(),
          riveReady: false,
          child: const RiveOnboardingPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
    });

    testWidgets(
        'falls back to WelcomePage under Reduce Motion even when riveRuntimeReady is true',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          store: MemoryStore(),
          riveReady: true,
          disableAnimations: true,
          child: const RiveOnboardingPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
    });
  });

  group('commitRiveOnboardingSelection', () {
    Future<void> runCommit(
      WidgetTester tester, {
      required MemoryStore store,
      required String rawName,
      required int intentionIndex,
      required bool isPreviewFromSettings,
    }) async {
      await tester.pumpWidget(
        _wrapWithApp(
          store: store,
          child: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => commitRiveOnboardingSelection(
                ref,
                rawName: rawName,
                intentionIndex: intentionIndex,
                isPreviewFromSettings: isPreviewFromSettings,
              ),
              child: const Text('commit'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('commit'));
      await tester.pump();
    }

    testWidgets('enters Sanctuary unconditionally with empty name',
        (tester) async {
      final store = MemoryStore();
      await runCommit(
        tester,
        store: store,
        rawName: '   ',
        intentionIndex: 0,
        isPreviewFromSettings: false,
      );

      final prefs = PersistenceService(store: store).loadPreferences();
      expect(prefs.onboardedAt, isNotNull);
      expect(prefs.firstName, '');
      expect(
        PersistenceService(store: store).loadIntentionsBook().intentions,
        isEmpty,
      );
    });

    testWidgets('persists trimmed name and preset intention on first run',
        (tester) async {
      final store = MemoryStore();
      await runCommit(
        tester,
        store: store,
        rawName: '  Otávio  ',
        intentionIndex: 1,
        isPreviewFromSettings: false,
      );

      final persistence = PersistenceService(store: store);
      final prefs = persistence.loadPreferences();
      expect(prefs.onboardedAt, isNotNull);
      expect(prefs.firstName, 'Otávio');
      expect(
        persistence.loadIntentionsBook().intentions.map((e) => e.text),
        contains('Pela minha família'),
      );
    });

    testWidgets('does not mutate saved state when opened as Settings preview',
        (tester) async {
      final store = MemoryStore();
      final persistence = PersistenceService(
        store: store,
        now: () => DateTime.parse('2026-08-25T14:00:00Z'),
      );
      persistence.savePreferences(
        completeOnboarding(
          persistence.loadPreferences().copyWith(firstName: 'Ana'),
          DateTime.parse('2026-08-25T14:00:00Z'),
        ),
      );

      await runCommit(
        tester,
        store: store,
        rawName: 'Outro Nome',
        intentionIndex: 2,
        isPreviewFromSettings: true,
      );

      expect(persistence.loadPreferences().firstName, 'Ana');
      expect(persistence.loadIntentionsBook().intentions, isEmpty);
    });
  });
}
