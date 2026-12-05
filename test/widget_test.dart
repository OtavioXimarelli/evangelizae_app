import 'dart:convert';

import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_app/theme/chapel_tokens.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a [MemoryStore] pre-seeded as an already-onboarded user.
MemoryStore onboardedStore({
  String firstName = '',
  String theme = 'system',
}) =>
    MemoryStore({
      StorageKeys.preferences: jsonEncode({
        'state': {
          'firstName': firstName,
          'theme': theme,
          'onboardedAt': '2026-08-25T10:00:00.000Z',
        },
        'version': 4,
      }),
    });

/// The app under test over an in-memory store (no Isar, no disk, no network).
Widget appOver(
  MemoryStore store, {
  DateTime? now,
  DailyLiturgy? liturgy,
  Object? liturgyError,
}) {
  final fixedNow = now ?? DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      dailyLiturgyProvider.overrideWith(() => _StubLiturgyNotifier(liturgy: liturgy, error: liturgyError)),
    ],
    child: const EvangelizaeApp(),
  );
}

class _StubLiturgyNotifier extends DailyLiturgyNotifier {
  _StubLiturgyNotifier({this.liturgy, this.error});

  final DailyLiturgy? liturgy;
  final Object? error;

  @override
  Future<DailyLiturgy> build() async {
    if (error != null) throw error!;
    if (liturgy != null) return liturgy!;
    return getEmbeddedDailyLiturgy('2026-08-25')!;
  }
}

void main() {
  // Production main() initializes the bundled IANA database before runApp;
  // widget tests enter through the widget, so they must do the same.
  setUpAll(initTimeZoneDatabase);

  testWidgets('fresh install shows optional onboarding and enters sanctuary', (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    expect(find.text('Quem vai rezar aqui?'), findsOneWidget);
    expect(find.text('Pular por enquanto'), findsOneWidget);

    await tester.tap(find.text('Pular por enquanto'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar o Rosário'), findsOneWidget);
  });

  testWidgets('prepared user lands on sanctuary and switches tabs', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore(firstName: 'Ana')));
    await tester.pumpAndSettle();

    // Personalized greeting and sanctuary actions are visible.
    expect(find.textContaining('Ana'), findsOneWidget);
    expect(find.text('Iniciar o Rosário'), findsOneWidget);
    expect(find.text('Início'), findsWidgets);

    // Begin action switches to the Rosary tab.
    await tester.tap(find.text('Iniciar o Rosário'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
    expect(find.text('Terço de São José'), findsOneWidget);

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();
    expect(find.text('A Palavra de hoje'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Seu espaço, do seu jeito.'), findsOneWidget);
  });

  testWidgets('chapel tokens are wired into the theme', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(NavigationBar));
    final tokens = Theme.of(context).extension<ChapelTokens>()!;
    expect(tokens.paper, const Color(0xFFF3ECDF));
    expect(tokens.oxblood, const Color(0xFF812638));
    expect(tokens.chapel, const Color(0xFF1D2927));
  });

  testWidgets('the persisted theme preference drives the app theme mode', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore(theme: 'dark')));
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
  });

  testWidgets('guided Rosary starts at step 1 of 73, advances, saves, and resumes', (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    // Open Rosary tab and start today's mysteries.
    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    // Step 1 of 73.
    expect(find.text('Passo 1 de 73'), findsOneWidget);
    expect(find.text('Próxima oração'), findsOneWidget);

    // Advance to step 2.
    await tester.tap(find.text('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 73'), findsOneWidget);

    // Leave prayer via top-left close button → confirm "Salvar e sair".
    await tester.tap(find.byTooltip('Sair da oração'));
    await tester.pumpAndSettle();
    expect(find.text('Encerrar esta oração?'), findsOneWidget);
    await tester.tap(find.text('Salvar e sair'));
    await tester.pumpAndSettle();

    // Return to Sanctuary and verify Resume card shows step 2 of 73.
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.text('Continue de onde parou'), findsOneWidget);
    expect(find.textContaining('Passo 2 de 73'), findsOneWidget);
  });

  testWidgets('liturgy tab displays embedded liturgy honestly', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Embedded liturgy notice and readings are shown.
    expect(find.textContaining('Edição provisória local'), findsOneWidget);
    expect(find.text('PRIMEIRA LEITURA'), findsOneWidget);
  });

  testWidgets('liturgy tab shows honest error state when unavailable', (tester) async {
    await tester.pumpWidget(
      appOver(onboardedStore(), liturgyError: const LiturgyException('LITURGY_API_503')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(find.text('A liturgia não está disponível agora.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('settings supports theme switching and JSON export', (tester) async {
    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    // Switch theme to dark.
    await tester.ensureVisible(find.text('Escura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escura'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);

    // Open JSON export dialog.
    await tester.ensureVisible(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    expect(find.text('A cópia JSON foi preparada para download.'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
  });

  group('state wiring', () {
    final now = DateTime.parse('2026-08-20T21:00:00Z');

    ProviderContainer containerOver(MemoryStore store) {
      final container = ProviderContainer(overrides: [
        storeProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    test('every prayer transition is persisted and survives a relaunch', () {
      final store = MemoryStore();
      final container = containerOver(store);
      container.read(prayerSessionProvider.notifier)
        ..start()
        ..advance(73)
        ..advance(73)
        ..addIntentionText('pela família');
      expect(container.read(prayerSessionProvider).currentStepIndex, 2);

      final relaunched = containerOver(store).read(prayerSessionProvider);
      expect(relaunched.currentStepIndex, 2);
      expect(relaunched.intentions, ['pela família']);
      expect(relaunched.sessionStartedAt, '2026-08-20T21:00:00.000Z');
    });

    test('preference changes are persisted', () {
      final store = MemoryStore();
      containerOver(store).read(preferencesProvider.notifier)
        ..setTheme(ThemePreference.light)
        ..finishOnboarding();

      final relaunched = containerOver(store).read(preferencesProvider);
      expect(relaunched.theme, ThemePreference.light);
      expect(relaunched.onboardedAt, '2026-08-20T21:00:00.000Z');
    });

    test('deleteAll clears the store and resets in-memory state', () {
      final store = MemoryStore();
      final container = containerOver(store);
      container.read(preferencesProvider.notifier).setFirstName('Ana');
      container.read(prayerSessionProvider.notifier)
        ..start()
        ..complete();
      expect(container.read(prayerSessionProvider).completions, hasLength(1));

      container.read(dataOwnershipProvider).deleteAll();

      expect(store.keys().where((key) => key.startsWith('evangelizae-')), isEmpty);
      expect(container.read(preferencesProvider).firstName, '');
      expect(container.read(prayerSessionProvider).completions, isEmpty);
    });
  });
}
