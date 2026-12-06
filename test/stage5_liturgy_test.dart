import 'package:evangelizae_app/features/liturgy/liturgy_page.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

DailyLiturgy _liturgyWithReflection() {
  final base = getEmbeddedDailyLiturgy('2026-08-25')!;
  return DailyLiturgy(
    date: base.date,
    title: base.title,
    color: base.color,
    collect: 'Ó Deus, que unistes os corações dos fiéis num só desejo, concedei ao vosso povo amar o que ordenais.',
    offerings: base.offerings,
    communion: base.communion,
    groups: base.groups,
    source: const LiturgySource(
      provider: 'Edições CNBB',
      fetchedAt: '2026-08-25T08:30:00-03:00',
      freshness: LiturgyFreshness.live,
    ),
    reflection: const LiturgyReflection(
      text: 'A Palavra ilumina os passos escondidos da vida cotidiana.',
      attribution: 'Santo Agostinho, Sermão 43',
      reference: 'Mt 23, 23-26',
    ),
  );
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('LiturgyPage renders jump bar and scrolls to reflection on tap', (tester) async {
    await tester.pumpWidget(
      appOver(onboardedStore(), liturgy: _liturgyWithReflection()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(
      find.text('Textos apresentados para leitura orante, com a fonte e a atualização sempre identificadas.'),
      findsOneWidget,
    );
    expect(find.text('NESTA PÁGINA'), findsOneWidget);
    expect(find.text('Ler a reflexão do dia'), findsOneWidget);

    final liturgyScrollable = find.descendant(
      of: find.byType(LiturgyPage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.ensureVisible(find.text('Ler a reflexão do dia'));
    await tester.pumpAndSettle();
    final beforeJumpPixels = tester.state<ScrollableState>(liturgyScrollable).position.pixels;

    await tester.tap(find.text('Ler a reflexão do dia'));
    await tester.pumpAndSettle();

    final scrolledPixels = tester.state<ScrollableState>(liturgyScrollable).position.pixels;
    expect(scrolledPixels, greaterThan(beforeJumpPixels + 400.0));
    expect(find.textContaining('Santo Agostinho, Sermão 43'), findsOneWidget);
  });

  testWidgets('Unavailable Liturgy opens official CNBB URL and routes to offline Rosary',
      (tester) async {
    final platform = FakeMobileUxPlatform();
    await tester.pumpWidget(
      appOver(
        onboardedStore(),
        platform: platform,
        liturgyError: const LiturgyException('LITURGY_API_503'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(find.text('A liturgia não está disponível agora.'), findsOneWidget);
    expect(find.text('O silêncio continua disponível.'), findsOneWidget);

    // Tap "Consultar a CNBB" -> opens official CNBB URL externally.
    await tester.ensureVisible(find.text('Consultar a CNBB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar a CNBB'));
    await tester.pumpAndSettle();
    expect(platform.openedUrls, ['https://www.cnbb.org.br/liturgia-diaria/']);

    // Tap "Abrir o Rosário" -> switches directly to the offline-ready Rosary tab.
    await tester.ensureVisible(find.text('Abrir o Rosário'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir o Rosário'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
  });
}
