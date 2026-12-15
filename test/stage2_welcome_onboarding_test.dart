import 'dart:convert';

import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/platform/mobile_ux_platform.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform;

Widget _appOver(MemoryStore store, {MobileUxPlatform? platform}) {
  // 2026-08-25 14:00Z = Tuesday 11:00 in America/Sao_Paulo (Bom dia · Mistérios Dolorosos).
  final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      mobileUxPlatformProvider.overrideWithValue(platform ?? FakeMobileUxPlatform()),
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
    await tester.tap(find.text('Pausar e sair'));
    await tester.pumpAndSettle();

    expect(find.text('Continue de onde parou'), findsOneWidget);
  });

  testWidgets(
      'WelcomePage opens Today Mysteries bottom sheet and swipes mobile pager slides',
      (tester) async {
    await tester.pumpWidget(_appOver(MemoryStore()));
    await tester.pumpAndSettle();

    // Tapping the Chapel Portal liturgical pill opens the native Today's Mysteries sheet.
    await tester.tap(find.textContaining('Tempo Comum · Mistérios Dolorosos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A Agonia de Jesus no Jardim das Oliveiras'), findsOneWidget);
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Swipe mobile PageView to Slide 2 (Pillars & St. John Damascene quote).
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.textContaining('São João Damasceno'), findsOneWidget);

    // Swipe mobile PageView to Slide 3 (Non-negotiable commitments).
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Sem rankings nem competição espiritual'), findsOneWidget);
  });

  testWidgets(
      '4-stage first-run interactive Onboarding exercises greeting, mysteries, bead rehearsal, haptics, and intentions',
      (tester) async {
    final store = MemoryStore();
    final platform = FakeMobileUxPlatform(canOpenDnd: true);
    await tester.pumpWidget(_appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preparar meu espaço'));
    await tester.pumpAndSettle();

    // Stage 1: Live Sanctuary greeting updates immediately & familiarity selection sets rosaryGuideSeen.
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
    expect(find.text('Bom dia.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'João');
    await tester.pump();
    expect(find.text('Bom dia, João.'), findsOneWidget);

    await tester.ensureVisible(find.text('Já rezo com frequência'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Já rezo com frequência'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Stage 2: Interactive 5-Decade Liturgical Explorer & Devotion preview.
    expect(find.text('ETAPA 2 DE 4'), findsOneWidget);
    expect(find.text('A Igreja reza em um só ritmo.'), findsOneWidget);
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Coroação de Espinhos'), findsOneWidget);

    // System back button steps back to Stage 1 instead of popping onboarding.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('ETAPA 1 DE 4'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Stage 3: Hands-On 3-Bead Rehearsal, Latin toggle, pause simulation & haptic tick.
    expect(find.text('ETAPA 3 DE 4'), findsOneWidget);
    expect(find.text('Experimente o gesto da oração.'), findsOneWidget);

    await tester.ensureVisible(find.text('Avançar conta de ensaio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avançar conta de ensaio'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ave Maria, cheia de graça'), findsOneWidget);

    await tester.ensureVisible(find.text('Latim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ave Maria, gratia plena'), findsOneWidget);

    await tester.ensureVisible(find.text('Avançar conta de ensaio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avançar conta de ensaio'));
    await tester.pumpAndSettle();
    expect(find.text('A vida chamou no meio da dezena?'), findsOneWidget);

    await tester.ensureVisible(find.text('Simular pausa na conta 12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simular pausa na conta 12'));
    await tester.pumpAndSettle();
    expect(find.text('Continue de onde parou'), findsOneWidget);

    // Haptics start ON by default (rehearsal steps emitted 2 ticks); toggle off then back on.
    await tester.ensureVisible(find.text('Toque tátil discreto na oração'));
    await tester.pumpAndSettle();
    expect(platform.featherTickCount, 2);
    await tester.tap(find.text('Toque tátil discreto na oração'));
    await tester.pumpAndSettle();
    expect(platform.featherTickCount, 2);
    await tester.tap(find.text('Toque tátil discreto na oração'));
    await tester.pumpAndSettle();
    expect(platform.featherTickCount, 3);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Stage 4: Personal Intention Offering + Summary + Sanctuary entry.
    expect(find.text('ETAPA 4 DE 4'), findsOneWidget);
    await tester.tap(find.text('Pela minha família'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pelos enfermos da paróquia');
    await tester.ensureVisible(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('2 intenções guardadas para rezar'), findsOneWidget);

    await tester.tap(find.text('Entrar no meu santuário'));
    await tester.pumpAndSettle();

    // Sanctuary greets João and displays the 2 prepared intentions.
    expect(find.textContaining('João'), findsOneWidget);
    expect(find.text('2 intenções guardadas para esta oração'), findsOneWidget);

    // Starting today's Rosary carries those 2 intentions into the active session.
    await tester.tap(find.text('Rezar o terço de hoje'));
    await tester.pumpAndSettle();
    // Because "Já rezo com frequência" was chosen, the first-time guide banner is hidden.
    expect(find.text('Primeira vez rezando o Rosário?'), findsNothing);
    expect(find.text('Passo 1 de 73'), findsOneWidget);

    final persistedSession = PersistenceService(store: store).loadPrayerSession();
    expect(
      persistedSession.intentions,
      ['Pela minha família', 'Pelos enfermos da paróquia'],
    );
  });

  testWidgets('Full 6-stage Onboarding from Settings exercises studio and daily rhythm',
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
    final platform = FakeMobileUxPlatform(canOpenDnd: true);
    await tester.pumpWidget(_appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Refazer preparação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refazer preparação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refazer preparação').last);
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }

    // Stage 4 of 6: Light, Reading Studio & DND check.
    expect(find.text('ETAPA 4 DE 6'), findsOneWidget);
    expect(find.text('Prepare a luz, a leitura e o silêncio.'), findsOneWidget);
    await tester.ensureVisible(find.text('Palavra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Palavra'));
    await tester.pumpAndSettle();
    expect(find.textContaining('João 15, 4'), findsOneWidget);

    await tester.ensureVisible(find.text('Configurar Não Perturbar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurar Não Perturbar'));
    await tester.pumpAndSettle();
    expect(platform.openedDndCount, 1);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Stage 5 of 6: Daily Rhythm & Honest Reminder preview.
    expect(find.text('ETAPA 5 DE 6'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Noite'), 150);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noite'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ativar o aviso interno de oração'), 150);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ativar o aviso interno de oração'));
    await tester.pumpAndSettle();
    expect(find.text('20:30'), findsOneWidget);
  });

  testWidgets('Last onboarding step "Rezar o Rosário agora" launches Step 1 of 73 directly with intentions',
      (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(_appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preparar meu espaço'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Pela Santa Igreja'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Rezar o Rosário agora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezar o Rosário agora'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 1 de 73'), findsOneWidget);
    expect(PersistenceService(store: store).loadPrayerSession().intentions, ['Pela Santa Igreja']);
  });

  testWidgets('Settings opens Welcome preview and Already-Prepared onboarding gate',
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

    // Welcome screen preview shows "Ir para o meu santuário".
    await tester.ensureVisible(find.text('Rever tela de boas-vindas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rever tela de boas-vindas'));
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
