import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show appOver, onboardedStore;

/// Seeds the store with two completed Rosaries (yesterday with intention and
/// reflection, plus today) relative to the fixed test clock 2026-08-25T14:00Z.
MemoryStore _storeWithHistory() {
  final store = onboardedStore();
  final service = PersistenceService(store: store);
  final yesterday = DateTime.parse('2026-08-24T14:00:00Z');
  final today = DateTime.parse('2026-08-25T14:00:00Z');

  var state = initRosary(service.loadPrayerSession(), now: yesterday);
  state = addIntention(state, 'Pela unidade da Igreja');
  state = completeRosary(state, now: yesterday);
  state = setReflection(state, 'Senti uma grande paz.');
  state = initRosary(state, now: today);
  state = completeRosary(state, now: today);
  service.savePrayerSession(state);
  return store;
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('first-time Sanctuary welcomes gently; welcome disappears after a prayer exists',
      (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    expect(find.text('Comece rezando o Rosário de hoje. O histórico aparecerá aqui, em particular.'),
        findsOneWidget);
    expect(find.text('Ainda não registrada'), findsOneWidget);

    await tester.pumpWidget(appOver(_storeWithHistory()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Comece rezando o Rosário de hoje'), findsNothing);
  });

  testWidgets('rhythm card opens private history with intentions and reflection', (tester) async {
    await tester.pumpWidget(appOver(_storeWithHistory()));
    await tester.pumpAndSettle();

    // Understated continuity note appears only from 2 consecutive days.
    expect(find.text('sequência de 2 dias'), findsOneWidget);
    expect(find.text('2 terços concluídos'), findsOneWidget);
    expect(find.textContaining('Última oração'), findsOneWidget);

    await tester.ensureVisible(find.text('SEU CAMINHO, EM PARTICULAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEU CAMINHO, EM PARTICULAR'));
    await tester.pumpAndSettle();

    expect(find.text('Seu caminho, em particular'), findsOneWidget);
    expect(find.text('24/08/2026'), findsOneWidget);
    expect(find.text('25/08/2026'), findsOneWidget);
    expect(find.text('Pela unidade da Igreja'), findsOneWidget);
    expect(find.text('Senti uma grande paz.'), findsOneWidget);
  });

  testWidgets('empty private history explains itself without pressure', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('SEU CAMINHO, EM PARTICULAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEU CAMINHO, EM PARTICULAR'));
    await tester.pumpAndSettle();

    expect(find.text('Seu caminho, em particular'), findsOneWidget);
    expect(find.textContaining('O histórico aparecerá aqui, em particular.'), findsWidgets);
  });

  testWidgets('Sanctuary shows an honest live liturgy preview with Gospel reference', (tester) async {
    final liturgy = getEmbeddedDailyLiturgy('2026-08-25')!;
    final gospel = liturgy.groups
        .firstWhere((group) => group.kind == ReadingKind.gospel)
        .items
        .first
        .reference!;
    final excerpt = extractGospelExcerpt(liturgy)!;

    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Liturgia diária'));
    await tester.pumpAndSettle();
    expect(find.text(liturgy.title), findsWidgets);
    expect(find.text('Evangelho: $gospel'), findsOneWidget);
    expect(find.textContaining(excerpt.substring(0, 24)), findsOneWidget);
  });

  testWidgets('Sanctuary shows Deep Chapel Green hero rhythm whisper and Caderno summary',
      (tester) async {
    final store = onboardedStore(firstName: 'Ana');
    final service = PersistenceService(store: store);
    var book = addPersonalIntention(IntentionsBookState.empty, 'Pela minha família', id: 'i1');
    service.saveIntentionsBook(book);

    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    expect(find.text('Bom dia, Ana.'), findsOneWidget);
    expect(find.text('Seu momento da manhã aguarda você em silêncio.'), findsOneWidget);
    expect(find.text('Caderno de Intenções'), findsOneWidget);
    expect(find.text('Pela minha família'), findsOneWidget);
  });

  testWidgets('beta notice is dismissible and the dismissal persists', (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('Um caminho em construção.'), findsOneWidget);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();

    expect(find.text('Um caminho em construção.'), findsNothing);
    expect(PersistenceService(store: store).loadPreferences().betaNoticeDismissed, isTrue);
  });
}
