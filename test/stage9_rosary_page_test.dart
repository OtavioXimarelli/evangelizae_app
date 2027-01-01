import 'package:evangelizae_app/features/rosary/rosary_prayer_library_sheet.dart';
import 'package:evangelizae_app/features/rosary/widgets/tactile_rosary_rail.dart';
import 'package:evangelizae_app/theme/app_theme.dart';
import 'package:evangelizae_app/theme/chapel_tokens.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

Future<void> _openRosaryTab(WidgetTester tester) async {
  await tester.pumpWidget(appOver(onboardedStore()));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Rosário'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('mystery explorer switches mystery and expands a decade', (tester) async {
    await _openRosaryTab(tester);

    await tester.ensureVisible(find.textContaining('Gozosos').first);
    await tester.tap(find.textContaining('Gozosos').first);
    await tester.pumpAndSettle();

    expect(find.text('A Anunciação do Anjo a Nossa Senhora'), findsOneWidget);
    expect(find.text('Rezar este mistério'), findsOneWidget);

    await tester.ensureVisible(find.text('A Anunciação do Anjo a Nossa Senhora'));
    await tester.tap(find.text('A Anunciação do Anjo a Nossa Senhora'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lc 1, 30-31'), findsOneWidget);
    expect(find.text('A humildade cristã'), findsOneWidget);
  });

  testWidgets('"Como rezar" tab holds the prayers and switches language', (tester) async {
    await _openRosaryTab(tester);

    // The praying tab no longer lists the prayers.
    expect(find.text('Pai Nosso'), findsNothing);

    await tester.tap(find.text('Como rezar'));
    await tester.pumpAndSettle();

    expect(find.text('PASSO A PASSO'), findsOneWidget);
    await tester.ensureVisible(find.text('Latim'));
    await tester.tap(find.text('Latim'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pai Nosso'));
    await tester.tap(find.text('Pai Nosso'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pater noster'), findsOneWidget);
  });

  testWidgets('prayer screen shows the respective bead on every phase and swipes smoothly',
      (tester) async {
    await _openRosaryTab(tester);
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    final rail = find.byType(TactileRosaryRail);
    expect(rail, findsOneWidget);

    // Step 1: Sign of the Cross on Crucifix
    expect(find.text('No Crucifixo'), findsOneWidget);

    // Step 2: Oferecimento do Terço -> Step 3: Creed -> Step 4: Our Father large bead -> Step 5: 1st opening Hail Mary
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Oferecimento · No Crucifixo'), findsOneWidget);
    expect(find.textContaining('Divino Jesus, nós Vos oferecemos'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Credo · No Crucifixo'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Conta maior · Pai Nosso'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Ave Maria 1 de 3'), findsOneWidget);

    // Advance to step 9 (1st Mystery medallion) -> step 10 -> step 11 (1st Hail Mary of decade 1)
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 9 de 75'), findsOneWidget);
    expect(find.text('1º mistério'), findsWidgets);

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Conta maior · Pai Nosso'), findsOneWidget);

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 11 de 75'), findsOneWidget);
    expect(find.text('Ave Maria 1 de 10'), findsOneWidget);

    // Swipe rail left to advance, swipe right to go back.
    await tester.fling(rail, const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Passo 12 de 75'), findsOneWidget);
    expect(find.text('Ave Maria 2 de 10'), findsOneWidget);

    await tester.fling(rail, const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Passo 11 de 75'), findsOneWidget);
    expect(find.text('Ave Maria 1 de 10'), findsOneWidget);
  });

  testWidgets('closing step shows center medal and options sheet has reading comfort & dim toggle',
      (tester) async {
    final now = DateTime.parse('2026-08-25T14:00:00Z');
    final store = onboardedStore();
    final service = PersistenceService(store: store, now: () => now);
    var state = initRosary(service.loadPrayerSession(), now: now);
    for (var i = 0; i < 74; i++) {
      state = advanceStep(state, 75, now: now);
    }
    service.savePrayerSession(state);

    await tester.pumpWidget(appOver(store, now: now));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 75 de 75'), findsOneWidget);
    expect(find.text('Na Medalha'), findsOneWidget);
    expect(find.text('Concluir o Rosário'), findsOneWidget);

    await tester.tap(find.byTooltip('Opções da oração'));
    await tester.pumpAndSettle();
    final sheetScroll = find
        .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('Tamanho do texto de leitura'),
      200,
      scrollable: sheetScroll,
    );
    expect(find.text('Tamanho do texto de leitura'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Suavizar barra superior durante a oração'),
      200,
      scrollable: sheetScroll,
    );
    expect(find.text('Suavizar barra superior durante a oração'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('O que é o Rosário?'),
      200,
      scrollable: sheetScroll,
    );
    expect(find.text('O que é o Rosário?'), findsOneWidget);
  });

  testWidgets('Sao Jose and Lagrimas also render TactileRosaryRail', (tester) async {
    await _openRosaryTab(tester);
    await tester.ensureVisible(find.text('Terço de São José'));
    await tester.tap(find.text('Rezar esta devoção').first);
    await tester.pumpAndSettle();
    expect(find.byType(TactileRosaryRail), findsOneWidget);
    expect(find.text('No Crucifixo'), findsOneWidget);

    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();

    // Drag carousel left if needed and start Coroa das Lágrimas.
    final lagrimasButton = find.text('Rezar esta devoção').last;
    await tester.ensureVisible(lagrimasButton);
    await tester.pumpAndSettle();
    await tester.tap(lagrimasButton);
    await tester.pumpAndSettle();
    // Confirm replacing in-progress São José session.
    if (find.text('Continuar').evaluate().isNotEmpty) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.byType(TactileRosaryRail), findsOneWidget);
    expect(find.text('No Crucifixo'), findsOneWidget);
  });

  testWidgets('bead rail gives tactile haptic feedback both forward and backward',
      (tester) async {
    final store = onboardedStore();
    final platform = FakeMobileUxPlatform();
    PersistenceService(store: store).saveMobileUx(
      MobileUxPreferences.initial.copyWith(hapticsEnabled: true),
    );

    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    final rail = find.byType(TactileRosaryRail);

    // Forward via swipe -> step 2
    await tester.fling(rail, const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
    final ticksAfterFwd1 = platform.beadTickCount + platform.featherTickCount;
    expect(ticksAfterFwd1, greaterThan(0));

    // Forward via right-side tap -> step 3
    final rect = tester.getRect(rail);
    await tester.tapAt(Offset(rect.right - 24, rect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Passo 3 de 75'), findsOneWidget);
    final ticksAfterFwd2 = platform.beadTickCount + platform.featherTickCount;
    expect(ticksAfterFwd2, greaterThan(ticksAfterFwd1));

    // Backward via swipe right -> step 2 (must also emit tactile feedback!)
    await tester.fling(rail, const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
    final ticksAfterBack1 = platform.beadTickCount + platform.featherTickCount;
    expect(ticksAfterBack1, greaterThan(ticksAfterFwd2));

    // Backward via left-side tap -> step 1 (must also emit tactile feedback!)
    await tester.tapAt(Offset(rect.left + 24, rect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Passo 1 de 75'), findsOneWidget);
    final ticksAfterBack2 = platform.beadTickCount + platform.featherTickCount;
    expect(ticksAfterBack2, greaterThan(ticksAfterBack1));
  });

  testWidgets('tapping a bead 2 steps left jumps directly to that previous prayer',
      (tester) async {
    await _openRosaryTab(tester);
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    // Advance to step 4 (index 3: Our Father).
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 4 de 75'), findsOneWidget);

    // Bead spacing is 50dp; tapping 100dp left of center hits index 1 (step 2).
    final rail = find.byType(TactileRosaryRail);
    final rect = tester.getRect(rail);
    await tester.tapAt(Offset(rect.center.dx - 100, rect.bottom - 38));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
  });

  testWidgets('inline Latin switch renders Latin Sign of the Cross and falls back to PT for Oferecimento',
      (tester) async {
    await _openRosaryTab(tester);
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Latim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('In nomine Patris, et Filii'), findsOneWidget);
    expect(find.textContaining('Oblatio:'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Português e Latim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Em nome do Pai, do Filho'), findsOneWidget);
    expect(find.textContaining('In nomine Patris, et Filii'), findsOneWidget);

    // Advance to Step 2 (Oferecimento do Terço): PT-only fallback (no Latin switch).
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
    expect(find.textContaining('Divino Jesus, nós Vos oferecemos'), findsOneWidget);
    expect(find.bySemanticsLabel('Latim'), findsNothing);
  });

  testWidgets('Prayer library shows both new PT-only Rosary prayers and hides them under Latin/English',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SingleChildScrollView(child: RosaryPrayerLibrary()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Oferecimento do Terço'), findsOneWidget);
    expect(find.text('Agradecimento (Infinitas Graças)'), findsOneWidget);

    await tester.tap(find.text('Oferecimento do Terço'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Divino Jesus, nós Vos oferecemos'), findsOneWidget);

    await tester.tap(find.text('Latim'));
    await tester.pumpAndSettle();
    expect(find.text('Texto não disponível neste idioma.'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Texto não disponível neste idioma.'), findsOneWidget);
  });

  testWidgets('contemplative mode, clauses, closing litany and decade intention pairing work',
      (tester) async {
    final now = DateTime.parse('2026-08-25T14:00:00Z');
    final store = onboardedStore();
    final service = PersistenceService(store: store, now: () => now);
    var session = initRosary(service.loadPrayerSession(), now: now);
    session = addIntention(session, 'Pela minha família');
    session = addIntention(session, 'Pela paz no mundo');
    service.savePrayerSession(session);

    await tester.pumpWidget(appOver(store, now: now));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();

    // Open options sheet and enable Contemplative mode, Hail Mary clauses, and Closing Litany.
    await tester.tap(find.byTooltip('Opções da oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contemplativo'));
    await tester.pumpAndSettle();
    final sheetScroll = find
        .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('Cláusulas contemplativas na Ave Maria'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('Cláusulas contemplativas na Ave Maria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cláusulas contemplativas na Ave Maria'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Incluir Oração Final, Sub Tuum e Ladainha'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('Incluir Oração Final, Sub Tuum e Ladainha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Incluir Oração Final, Sub Tuum e Ladainha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Total steps expanded from 75 to 78.
    expect(find.text('Passo 1 de 78'), findsOneWidget);

    // Advance to step 11 (1st Hail Mary of 1st decade).
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 11 de 78'), findsOneWidget);
    expect(find.text('Ver texto da oração'), findsOneWidget);
    expect(find.textContaining('Pela minha família'), findsWidgets);

    // Peek at the full prayer text and verify the contemplative clause is inserted.
    await tester.ensureVisible(find.text('Ver texto da oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver texto da oração'));
    await tester.pumpAndSettle();
    expect(find.textContaining('suou sangue no Horto'), findsOneWidget);
  });

  testWidgets('advancing and backing across decade beads preserves scroll offset and resets on new mystery',
      (tester) async {
    final now = DateTime.parse('2026-08-25T14:00:00Z');
    final store = onboardedStore();
    final service = PersistenceService(store: store, now: () => now);
    service.savePreferences(
      service.loadPreferences().copyWith(readerScale: ReaderScale.xl),
    );
    service.saveMobileUx(
      MobileUxPreferences.initial.copyWith(prayerLanguageMode: PrayerLanguageMode.both),
    );
    var session = initRosary(service.loadPrayerSession(), now: now);
    // Advance to Step 11 (index 10: 1st Hail Mary of 1st decade).
    for (var i = 0; i < 10; i++) {
      session = advanceStep(session, 75, now: now);
    }
    service.savePrayerSession(session);

    await tester.pumpWidget(appOver(store, now: now));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 11 de 75'), findsOneWidget);
    final scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -160));
    await tester.pumpAndSettle();
    final scrolledOffset = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(scrolledOffset, greaterThan(80));

    // Advance to Step 12 (next Hail Mary in same decade) -> offset preserved!
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 12 de 75'), findsOneWidget);
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(scrolledOffset, 2.0),
    );

    // Go back to Step 11 -> offset still preserved!
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 11 de 75'), findsOneWidget);
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(scrolledOffset, 2.0),
    );

    // Advance through the rest of the 1st decade to Step 22 (2º mistério intro) -> resets to top!
    for (var i = 0; i < 11; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 22 de 75'), findsOneWidget);
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0.0);
  });

  testWidgets('auto-advance is opt-in by default and never runs unless enabled',
      (tester) async {
    await _openRosaryTab(tester);
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 1 de 75'), findsOneWidget);
    expect(find.text('Pausar ritmo'), findsNothing);
    expect(find.text('Retomar'), findsNothing);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(find.text('Passo 1 de 75'), findsOneWidget);
  });

  testWidgets('auto-advance custom seconds advances with haptics, keeps running on scroll, pauses manually, and resumes',
      (tester) async {
    final store = onboardedStore();
    final platform = FakeMobileUxPlatform();
    PersistenceService(store: store).saveMobileUx(
      MobileUxPreferences.initial.copyWith(hapticsEnabled: true),
    );

    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Opções da oração'));
    await tester.pumpAndSettle();
    final sheetScroll = find
        .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('Avançar orações automaticamente'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('Avançar orações automaticamente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avançar orações automaticamente'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Personalizado'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('Personalizado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Personalizado'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('10s'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('10s'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10s'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Ajustar tempo ao tamanho da oração'),
      200,
      scrollable: sheetScroll,
    );
    await tester.ensureVisible(find.text('Ajustar tempo ao tamanho da oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajustar tempo ao tamanho da oração'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Personalizado · 10s'), findsOneWidget);
    expect(find.text('Passo 1 de 75'), findsOneWidget);
    final ticksBefore = platform.beadTickCount + platform.featherTickCount;

    // Wait 10s -> advances to Step 2 and emits haptic tick.
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
    expect(
      platform.beadTickCount + platform.featherTickCount,
      greaterThan(ticksBefore),
    );

    // Manual scroll must NOT pause auto-advance (users scroll longer prayers like Creed / Salve Regina).
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -100));
    await tester.pump();
    expect(find.text('Pausar ritmo'), findsOneWidget);
    expect(find.text('Retomar'), findsNothing);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(find.text('Passo 3 de 75'), findsOneWidget);

    // Explicit manual navigation pauses auto-advance immediately.
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    expect(find.text('Passo 2 de 75'), findsOneWidget);
    expect(find.text('Retomar'), findsOneWidget);

    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    expect(find.text('Passo 2 de 75'), findsOneWidget);

    // Resuming advances after another 10s.
    await tester.tap(find.text('Retomar'));
    await tester.pump();
    expect(find.text('Pausar ritmo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(find.text('Passo 3 de 75'), findsOneWidget);
  });

  testWidgets('auto-advance stops cleanly on the final step and never auto-finishes',
      (tester) async {
    final now = DateTime.parse('2026-08-25T14:00:00Z');
    final store = onboardedStore();
    final service = PersistenceService(store: store, now: () => now);
    service.saveMobileUx(
      MobileUxPreferences.initial.copyWith(
        autoAdvanceEnabled: true,
        autoAdvancePace: AutoAdvancePace.custom,
        autoAdvanceCustomSeconds: 5,
        autoAdvanceProportional: false,
      ),
    );
    var session = initRosary(service.loadPrayerSession(), now: now);
    // Start at step 74 (index 73: Agradecimento — Infinitas Graças).
    for (var i = 0; i < 73; i++) {
      session = advanceStep(session, 75, now: now);
    }
    service.savePrayerSession(session);

    await tester.pumpWidget(appOver(store, now: now));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Passo 74 de 75'), findsOneWidget);
    expect(find.textContaining('Infinitas graças vos damos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(find.text('Passo 75 de 75'), findsOneWidget);
    expect(find.text('Última oração · conclua quando quiser'), findsOneWidget);
    expect(find.text('Concluir o Rosário'), findsOneWidget);

    // Wait 30s on the last step -> still must NOT finish automatically.
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(find.text('Passo 75 de 75'), findsOneWidget);
    expect(find.text('Concluir o Rosário'), findsOneWidget);
  });

  testWidgets('auto-advance strip meets tap target and contrast guidelines in light and dark',
      (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      for (final theme in ['light', 'dark']) {
        final store = onboardedStore(theme: theme);
        PersistenceService(store: store).saveMobileUx(
          MobileUxPreferences.initial.copyWith(
            autoAdvanceEnabled: true,
            autoAdvancePace: AutoAdvancePace.moderate,
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pumpWidget(appOver(store));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rosário'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
        await tester.tap(find.text('Rezar os mistérios de hoje'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Pause cleanly before teardown.
        await tester.tap(find.text('Pausar ritmo'));
        await tester.pump();
      }
    } finally {
      semanticsHandle.dispose();
    }
  });

  test('ChapelTokens maintains WCAG AA contrast across light, dark, and all liturgical seasons',
      () {
    double ratio(Color a, Color b) {
      final l1 = a.computeLuminance();
      final l2 = b.computeLuminance();
      final hi = l1 > l2 ? l1 : l2;
      final lo = l1 > l2 ? l2 : l1;
      return (hi + 0.05) / (lo + 0.05);
    }

    for (final brightness in [Brightness.light, Brightness.dark]) {
      final base = brightness == Brightness.dark ? ChapelTokens.dark : ChapelTokens.light;
      expect(ratio(base.ink, base.paper), greaterThanOrEqualTo(4.5));
      expect(ratio(base.mutedInk, base.paper), greaterThanOrEqualTo(4.5));
      expect(ratio(base.mutedInk, base.paperDeep), greaterThanOrEqualTo(4.5));
      expect(ratio(base.onOxblood, base.oxblood), greaterThanOrEqualTo(4.5));

      for (final season in LiturgicalSeason.values) {
        final themed = base.withSeason(season, brightness);
        expect(ratio(themed.seasonAccent, themed.paper), greaterThanOrEqualTo(4.5));
        expect(ratio(themed.onSeasonAccent, themed.seasonAccent), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
