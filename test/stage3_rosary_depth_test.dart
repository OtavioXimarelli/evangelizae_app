import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show appOver, onboardedStore;

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('RosaryPage previews the 5 mysteries of the day before starting', (tester) async {
    // 2026-08-25 is Tuesday in America/Sao_Paulo -> Sorrowful Mysteries (Dolorosos).
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();

    expect(find.text('A Agonia de Jesus no Jardim das Oliveiras'), findsOneWidget);
    expect(find.text('A Crucificação e Morte de Nosso Senhor Jesus Cristo'), findsOneWidget);
  });

  testWidgets('Mystery & Fruit stay anchored during Hail Mary beads and Pause saves in 1 tap',
      (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    // Advance to step 9 (1st Mystery intro).
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 9 de 75'), findsOneWidget);
    expect(find.text('Iniciar a década'), findsNothing);

    // Enter decade -> Our Father (step 10) -> 1st Hail Mary (step 11).
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 11 de 75'), findsOneWidget);

    // Mystery title & Spiritual Fruit remain anchored above the Hail Mary bead!
    expect(find.textContaining('A Agonia de Jesus no Jardim das Oliveiras'), findsOneWidget);
    expect(find.textContaining('Fruto:'), findsOneWidget);

    // Tapping the anchor expands the Gospel Scripture inline without changing step.
    await tester.tap(find.textContaining('A Agonia de Jesus no Jardim das Oliveiras'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lc 22, 44'), findsOneWidget);
    expect(find.text('Passo 11 de 75'), findsOneWidget);

    // Open Rosary Ring Map -> Cross medallion returns to Step 1 cleanly.
    await tester.tap(find.byTooltip('Mapa do Rosário'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Mapa do Rosário'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Voltar ao início da oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 1 de 75'), findsOneWidget);

    // One-tap "Pausar" exits without discard dialog and keeps session resumable.
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();
    expect(find.text('Continue de onde parou'), findsOneWidget);
  });

  testWidgets('Completed Rosary displays offered intentions alongside reflection box',
      (tester) async {
    final store = onboardedStore();
    final service = PersistenceService(
      store: store,
      now: () => DateTime.parse('2026-08-25T14:00:00Z'),
    );
    var state = initRosary(
      service.loadPrayerSession(),
      now: DateTime.parse('2026-08-25T14:00:00Z'),
    );
    state = addIntention(state, 'Pela unidade da Igreja');
    for (var i = 0; i < 74; i++) {
      state = advanceStep(state, 75, now: DateTime.parse('2026-08-25T14:05:00Z'));
    }
    service.savePrayerSession(state);

    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    // Resume at step 75 from Sanctuary and complete the Rosary.
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 75 de 75'), findsOneWidget);

    await tester.tap(find.text('Concluir o Rosário'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir o Rosário').last);
    await tester.pumpAndSettle();

    expect(find.text('Permaneça um instante em silêncio.'), findsOneWidget);
    expect(find.text('Pela unidade da Igreja'), findsOneWidget);
  });
}
