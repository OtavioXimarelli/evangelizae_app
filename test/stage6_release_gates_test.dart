import 'dart:convert';

import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

Widget _scaledApp(MemoryStore store, {double textScale = 1.6}) {
    final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
      dailyLiturgyProvider.overrideWith(_EmbeddedStub.new),
    ],
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: const EvangelizaeApp(),
      ),
    ),
  );
}

class _EmbeddedStub extends DailyLiturgyNotifier {
  @override
  Future<DailyLiturgy> build() async => getEmbeddedDailyLiturgy('2026-08-25')!;
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('Settings backup works natively and source/feedback stay in-app', (tester) async {
    final platform = FakeMobileUxPlatform();
    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    // Live reading preview renders in Settings.
    expect(find.textContaining('Ave Maria, cheia de graça'), findsOneWidget);

    // Native backup sheet saves a real .json file via the OS document
    // picker — zero browser, zero clipboard.
    await tester.ensureVisible(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    expect(find.text('Cópia de segurança local'), findsOneWidget);

    await tester.tap(find.text('Salvar arquivo .json'));
    await tester.pumpAndSettle();

    expect(platform.lastSavedExport, isNotNull);
    expect(platform.lastSavedExport!.filename, 'evangelizae-dados-2026-08-25.json');
    final parsed = jsonDecode(platform.lastSavedExport!.content) as Map<String, Object?>;
    expect(parsed['format'], 'evangelizae-export');

    // "Código aberto" opens the in-app Open Source page — zero browser.
    await tester.ensureVisible(find.text('Código aberto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Código aberto'));
    await tester.pumpAndSettle();
    expect(find.text('Código aberto a serviço da Igreja.'), findsOneWidget);
    expect(find.text('github.com/OtavioXimarelli/evangelizae_app'), findsOneWidget);

    // Project info sharing goes through the native OS Share Sheet.
    await tester.ensureVisible(find.text('Compartilhar informações do projeto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartilhar informações do projeto'));
    await tester.pumpAndSettle();
    expect(platform.sharedTexts, hasLength(1));
    expect(platform.sharedTexts.single.subject, 'Evangelizae — Código aberto');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Feedback opens the native in-app sheet and dispatches via the OS
    // Mail / Share intent — no browser, no account required.
    await tester.ensureVisible(find.text('Enviar feedback do beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar feedback do beta'));
    await tester.pumpAndSettle();
    expect(find.text('Conte com detalhes o que observou ou o que ajudaria sua oração…'), findsOneWidget);
    await tester.tap(find.text('Continuar no aplicativo do sistema'));
    await tester.pumpAndSettle();
    expect(platform.lastFeedback, isNotNull);
    expect(platform.lastFeedback!.subject, startsWith('[Evangelizae · '));
  });

  testWidgets('automated accessibility: labeled & minimum tap targets across all screens',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final theme in ['light', 'dark']) {
        // Fresh-install Welcome & all 6 interactive Onboarding stages
        final freshOnboardingStore = MemoryStore({
          StorageKeys.preferences: jsonEncode({
            'state': {'theme': theme},
            'version': 4,
          }),
        });
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey('onboarding-$theme'),
            child: appOver(freshOnboardingStore, platform: FakeMobileUxPlatform(canOpenDnd: true)),
          ),
        );
        await tester.pumpAndSettle();
        for (var slide = 0; slide < 3; slide++) {
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          if (slide < 2) {
            await tester.drag(find.byType(PageView), const Offset(-360, 0));
            await tester.pumpAndSettle();
          }
        }

        await tester.tap(find.text('Preparar meu espaço'));
        await tester.pumpAndSettle();
        for (var stage = 0; stage < 4; stage++) {
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          if (stage < 3) {
            await tester.tap(find.text('Continuar'));
            await tester.pumpAndSettle();
          }
        }

        final store = onboardedStore(firstName: 'Ana', theme: theme);
        await tester.pumpWidget(KeyedSubtree(key: ValueKey(theme), child: appOver(store)));
        await tester.pumpAndSettle();

        // Sanctuary
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // Caderno de Intenções sheet
        await tester.ensureVisible(find.text('Abrir caderno'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abrir caderno'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await tester.tap(find.byTooltip('Fechar'));
        await tester.pumpAndSettle();

        // Rosary Gate
        await tester.tap(find.text('Rosário'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // Guided Prayer Screen
        await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
        await tester.tap(find.text('Rezar os mistérios de hoje'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await tester.tap(find.text('Pausar'));
        await tester.pumpAndSettle();

        // Daily Liturgy
        await tester.tap(find.text('Liturgia'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // Settings
        await tester.tap(find.text('Ajustes'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('320x568 narrow screen with 1.6x dynamic type renders all screens without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // 1. Mobile Welcome (all 3 pager slides) & all 6 Onboarding stages at 320px / 1.6x
    final freshStore = MemoryStore();
    await tester.pumpWidget(_scaledApp(freshStore));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (var slide = 0; slide < 2; slide++) {
      await tester.drag(find.byType(PageView), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.text('Preparar meu espaço'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (var stage = 0; stage < 3; stage++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // 2. Sanctuary, Rosary Gate, Prayer Screen, Liturgy, Settings at 320px / 1.6x
    await tester.pumpWidget(
      KeyedSubtree(
        key: const ValueKey('prep'),
        child: _scaledApp(onboardedStore(firstName: 'Ana')),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Abrir caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir caderno'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pela paz no mundo');
    await tester.ensureVisible(find.text('Adicionar ao caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar ao caderno'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    if (find.bySemanticsLabel('Dispensar').evaluate().isNotEmpty) {
      await tester.tap(find.bySemanticsLabel('Dispensar'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
