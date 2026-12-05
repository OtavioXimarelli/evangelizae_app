import 'dart:convert';

import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform;

Widget _appOver(MemoryStore store) {
  final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
      dailyLiturgyProvider.overrideWith(_EmbeddedStubNotifier.new),
    ],
    child: const EvangelizaeApp(),
  );
}

class _EmbeddedStubNotifier extends DailyLiturgyNotifier {
  @override
  Future<DailyLiturgy> build() async => getEmbeddedDailyLiturgy('2026-08-25')!;
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('WelcomePage "Rezar agora" skips setup friction into Step 1 of 73 and exits to Sanctuary',
      (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(_appOver(store));
    await tester.pumpAndSettle();

    expect(find.text('Um lugar simples para voltar a Deus todos os dias.'), findsOneWidget);

    await tester.tap(find.text('Rezar agora'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 1 de 73'), findsOneWidget);

    // Pausing/saving from the direct Rosary lands cleanly in the Sanctuary.
    await tester.tap(find.byTooltip('Sair da oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar e sair'));
    await tester.pumpAndSettle();

    expect(find.text('Continue de onde parou'), findsOneWidget);
  });

  testWidgets('WelcomePage renders St. John Damascene quote and non-negotiable commitments',
      (tester) async {
    await tester.pumpWidget(_appOver(MemoryStore()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.textContaining('São João Damasceno'), 250);
    expect(find.textContaining('São João Damasceno'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Sem rankings nem competição espiritual'), 250);
    expect(find.text('Sem rankings nem competição espiritual'), findsOneWidget);
  });

  testWidgets('3-step Onboarding suggests prayer-window reminder time and previews reading scale',
      (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(_appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preparar meu espaço'));
    await tester.pumpAndSettle();

    // Step 1: enter name.
    await tester.enterText(find.byType(TextField), 'João');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 2: selecting "Noite" pre-fills 20:30 when reminder is toggled on.
    expect(find.text('Qual é o seu momento de oração?'), findsOneWidget);
    await tester.tap(find.text('Noite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ativar o aviso interno de oração'));
    await tester.pumpAndSettle();
    expect(find.text('20:30'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 3: reading comfort preview is shown and submits into personalized Sanctuary.
    expect(find.text('Ajuste a leitura ao seu conforto.'), findsOneWidget);
    expect(find.textContaining('Ave Maria, cheia de graça'), findsOneWidget);

    await tester.tap(find.text('Entrar no meu santuário'));
    await tester.pumpAndSettle();

    expect(find.textContaining('João'), findsOneWidget);
  });

  testWidgets('Settings opens Public Home preview and Already-Prepared onboarding gate',
      (tester) async {
    final store = MemoryStore({
      StorageKeys.preferences: jsonEncode({
        'state': {
          'firstName': 'Maria',
          'onboardedAt': '2026-08-25T10:00:00.000Z',
          'rosaryGuideSeen': true,
        },
        'version': 4,
      }),
    });
    await tester.pumpWidget(_appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    // Public Home preview shows "Ir para o meu santuário".
    await tester.ensureVisible(find.text('Ver a página inicial pública'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver a página inicial pública'));
    await tester.pumpAndSettle();
    expect(find.text('Ir para o meu santuário'), findsOneWidget);
    await tester.tap(find.text('Ir para o meu santuário'));
    await tester.pumpAndSettle();

    // Redo onboarding shows the personalized already-prepared gate first.
    await tester.ensureVisible(find.text('Refazer preparação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refazer preparação'));
    await tester.pumpAndSettle();
    expect(find.text('Maria, seu espaço já está preparado.'), findsOneWidget);
  });
}
