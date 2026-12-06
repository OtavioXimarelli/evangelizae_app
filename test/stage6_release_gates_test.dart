import 'dart:convert';

import 'package:evangelizae_app/features/settings/settings_page.dart';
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

  testWidgets('Settings saves .json export file and opens source/feedback URLs', (tester) async {
    final platform = FakeMobileUxPlatform();
    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    // Live reading preview renders in Settings.
    expect(find.textContaining('Ave Maria, cheia de graça'), findsOneWidget);

    // Export dialog saves real .json file via native platform channel.
    await tester.ensureVisible(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();

    expect(find.text('Salvar arquivo .json'), findsOneWidget);
    await tester.tap(find.text('Salvar arquivo .json'));
    await tester.pumpAndSettle();

    expect(platform.lastSavedExport, isNotNull);
    expect(platform.lastSavedExport!.filename, 'evangelizae-dados-2026-08-25.json');
    final parsed = jsonDecode(platform.lastSavedExport!.content) as Map<String, Object?>;
    expect(parsed['format'], 'evangelizae-export');

    // Open source & beta feedback links open external URLs.
    await tester.ensureVisible(find.text('Código aberto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Código aberto'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Enviar feedback do beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar feedback do beta'));
    await tester.pumpAndSettle();

    expect(platform.openedUrls, [sourceRepositoryUrl, betaFeedbackUrl]);
  });

  testWidgets('automated accessibility: labeled & minimum tap targets across all screens',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final theme in ['light', 'dark']) {
        final store = onboardedStore(firstName: 'Ana', theme: theme);
        await tester.pumpWidget(KeyedSubtree(key: ValueKey(theme), child: appOver(store)));
        await tester.pumpAndSettle();

        // Sanctuary
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // Rosary Gate
        await tester.tap(find.text('Rosário'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        // Guided Prayer Screen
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

    // 1. Welcome & Onboarding at 320px / 1.6x
    final freshStore = MemoryStore();
    await tester.pumpWidget(_scaledApp(freshStore));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Preparar meu espaço'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preparar meu espaço').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 2. Sanctuary, Rosary Gate, Prayer Screen, Liturgy, Settings at 320px / 1.6x
    await tester.pumpWidget(
      KeyedSubtree(
        key: const ValueKey('prep'),
        child: _scaledApp(onboardedStore(firstName: 'Ana')),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Rezar os mistérios de hoje'), 200);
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
