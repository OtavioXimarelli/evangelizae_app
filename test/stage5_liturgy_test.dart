import 'dart:convert';

import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

class _FakeWeeklyLiturgyClient extends LiturgyClient {
  _FakeWeeklyLiturgyClient({
    required this.backingStore,
    required this.fixedNow,
  }) : super(
          apiBaseUrl: () => '',
          store: backingStore,
          now: () => fixedNow,
        );

  final EnumerableStore backingStore;
  final DateTime fixedNow;

  @override
  Future<int> syncWeeklyWindow({int days = LiturgyClient.weeklyWindowDays}) async {
    final todayCal = getCalendarDateInTimeZone(fixedNow);
    for (var offset = 0; offset < days; offset += 1) {
      final dateKey = getDateKeyFromLocalDate(todayCal.add(Duration(days: offset)));
      final entry = DailyLiturgy(
        date: dateKey,
        title: 'Liturgia de $dateKey',
        color: LiturgicalColor.green,
        collect: null,
        offerings: null,
        communion: null,
        groups: const [
          LiturgyGroup(
            kind: ReadingKind.gospel,
            items: [
              LiturgyReading(
                title: 'Evangelho',
                reference: 'Jo 1,1',
                text: 'No princípio era o Verbo.',
              ),
            ],
          ),
        ],
        source: LiturgySource(
          provider: 'Edições CNBB',
          fetchedAt: '${dateKey}T08:00:00.000Z',
          freshness: LiturgyFreshness.live,
        ),
      );
      backingStore.setItem('${LiturgyClient.cachePrefix}$dateKey', jsonEncode(entry.toJson()));
    }
    backingStore.setItem(
      StorageKeys.liturgySyncMeta,
      jsonEncode({
        'lastSyncAt': jsIsoString(fixedNow),
        'syncedDays': days,
      }),
    );
    return days;
  }
}

class _StubEmbeddedLiturgyNotifier extends DailyLiturgyNotifier {
  @override
  Future<DailyLiturgy> build() async => getEmbeddedDailyLiturgy('2026-08-25')!;
}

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

  testWidgets('LiturgyPage displays focused section tabs, switches to reflection, and steps cleanly',
      (tester) async {
    await tester.pumpWidget(
      appOver(onboardedStore(), liturgy: _liturgyWithReflection()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Horizontal single-row section tabs render cleanly with initial 1ª Leitura active.
    expect(find.text('1ª Leitura'), findsOneWidget);
    expect(find.text('Salmo'), findsOneWidget);
    expect(find.text('Evangelho'), findsOneWidget);
    expect(find.text('Orações'), findsOneWidget);
    expect(find.text('Reflexão'), findsOneWidget);
    expect(find.text('PRIMEIRA LEITURA'), findsOneWidget);
    // Redundant title "Primeira leitura" is deduplicated under the eyebrow.
    expect(find.text('Primeira leitura'), findsNothing);
    // Other sections stay out of the way until selected.
    expect(find.textContaining('Santo Agostinho, Sermão 43'), findsNothing);
    expect(find.text('Próxima: Salmo'), findsOneWidget);

    // Step forward using the quiet Next button.
    await tester.ensureVisible(find.text('Próxima: Salmo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima: Salmo'));
    await tester.pumpAndSettle();
    expect(find.text('SALMO RESPONSORIAL'), findsOneWidget);
    expect(find.text('Anterior'), findsOneWidget);

    // Tap the Reflection tab directly.
    await tester.ensureVisible(find.text('Reflexão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reflexão'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Santo Agostinho, Sermão 43'), findsOneWidget);
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
  });

  testWidgets('Unavailable Liturgy stays in-app and routes to offline Rosary — zero browser', (tester) async {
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
    expect(find.text('Tentar novamente'), findsOneWidget);

    // No external CNBB browser button exists anywhere on the failure state.
    expect(find.text('Consultar a CNBB'), findsNothing);
    expect(platform.sharedTexts, isEmpty);

    // Tap "Abrir o Rosário" -> switches directly to the offline-ready Rosary tab.
    await tester.ensureVisible(find.text('Abrir o Rosário'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir o Rosário'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
  });

  testWidgets('Settings displays 7-day offline liturgy status and syncs next 7 days on tap',
      (tester) async {
    final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
    final store = onboardedStore(firstName: 'Ana');
    final fakeClient = _FakeWeeklyLiturgyClient(backingStore: store, fixedNow: fixedNow);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => fixedNow),
          mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
          liturgyClientProvider.overrideWithValue(fakeClient),
          dailyLiturgyProvider.overrideWith(_StubEmbeddedLiturgyNotifier.new),
        ],
        child: const EvangelizaeApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sincronizar próximos 7 dias'));
    await tester.pumpAndSettle();

    expect(find.text('Liturgia em cache para os próximos 0 de 7 dias.'), findsOneWidget);
    expect(find.text('Ainda não sincronizada neste aparelho.'), findsOneWidget);

    await tester.tap(find.text('Sincronizar próximos 7 dias'));
    await tester.pumpAndSettle();

    expect(find.text('Liturgia em cache para os próximos 7 de 7 dias.'), findsOneWidget);
    expect(find.textContaining('Última sincronização:'), findsOneWidget);
    expect(find.text('7 dias de liturgia salvos neste aparelho.'), findsOneWidget);
  });

  test('apiBaseUrl defaults to /api/v1 and resolveApiBaseUrl normalizes bare hosts', () {
    expect(apiBaseUrl, 'https://api.evangelizae.com/api/v1');
    expect(resolveApiBaseUrl('https://api.evangelizae.com'), 'https://api.evangelizae.com/api/v1');
    expect(resolveApiBaseUrl('https://api.evangelizae.com/'), 'https://api.evangelizae.com/api/v1');
    expect(resolveApiBaseUrl('http://10.0.2.2:8080'), 'http://10.0.2.2:8080/api/v1');
    expect(resolveApiBaseUrl('https://api.evangelizae.com/api/v1'), 'https://api.evangelizae.com/api/v1');
    expect(resolveApiBaseUrl(''), '');
  });

  testWidgets('LiturgyPage renders antiphons-only tab and source provider colophon',
      (tester) async {
    final base = getEmbeddedDailyLiturgy('2026-08-25')!;
    final withAntiphons = DailyLiturgy(
      date: base.date,
      title: base.title,
      color: base.color,
      collect: base.collect,
      offerings: base.offerings,
      communion: base.communion,
      groups: base.groups,
      antiphons: const LiturgyAntiphons(
        entrance: 'Inclinai o vosso ouvido, Senhor, e atendei-me.',
        communion: 'A terra, Senhor, está cheia da vossa bondade.',
      ),
      source: const LiturgySource(
        provider: 'LITURGIA_DIARIA',
        fetchedAt: '2026-08-25T08:30:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: withAntiphons));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(find.textContaining('LITURGIA_DIARIA'), findsOneWidget);
    expect(find.text('Antífonas'), findsOneWidget);

    await tester.ensureVisible(find.text('Antífonas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antífonas'));
    await tester.pumpAndSettle();

    expect(find.text('ANTÍFONA DE ENTRADA'), findsOneWidget);
    expect(find.text('Inclinai o vosso ouvido, Senhor, e atendei-me.'), findsOneWidget);
    expect(find.text('ANTÍFONA DA COMUNHÃO'), findsOneWidget);
    expect(find.text('A terra, Senhor, está cheia da vossa bondade.'), findsOneWidget);
  });

  testWidgets('LiturgyPage unifies antiphons and presidential prayers in Roman Missal order',
      (tester) async {
    final base = getEmbeddedDailyLiturgy('2026-08-25')!;
    final full = DailyLiturgy(
      date: base.date,
      title: base.title,
      color: base.color,
      collect: 'Oração da coleta de teste.',
      offerings: 'Oração sobre as oferendas de teste.',
      communion: 'Oração depois da comunhão de teste.',
      groups: base.groups,
      antiphons: const LiturgyAntiphons(
        entrance: 'Antífona de entrada de teste.',
        communion: 'Antífona da comunhão de teste.',
      ),
      source: const LiturgySource(
        provider: 'LITURGIA_DIARIA',
        fetchedAt: '2026-08-25T08:30:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: full));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Redundant reading title "Primeira leitura" is suppressed under its eyebrow.
    expect(find.text('PRIMEIRA LEITURA'), findsOneWidget);
    expect(find.text('Primeira leitura'), findsNothing);

    // Unified "Orações" tab holds both antiphons and presidential prayers.
    expect(find.text('Antífonas'), findsNothing);
    expect(find.text('Orações'), findsOneWidget);
    await tester.ensureVisible(find.text('Orações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Orações'));
    await tester.pumpAndSettle();

    final entranceY = tester.getTopLeft(find.text('ANTÍFONA DE ENTRADA')).dy;
    final collectY = tester.getTopLeft(find.text('ORAÇÃO DA COLETA')).dy;
    final offeringsY = tester.getTopLeft(find.text('SOBRE AS OFERENDAS')).dy;
    final communionAntiphonY = tester.getTopLeft(find.text('ANTÍFONA DA COMUNHÃO')).dy;
    final communionY = tester.getTopLeft(find.text('DEPOIS DA COMUNHÃO')).dy;

    expect(entranceY, lessThan(collectY));
    expect(collectY, lessThan(offeringsY));
    expect(offeringsY, lessThan(communionAntiphonY));
    expect(communionAntiphonY, lessThan(communionY));
  });

  testWidgets('LiturgyPage shows specific copy for 503 LITURGY_UNAVAILABLE', (tester) async {
    await tester.pumpWidget(
      appOver(
        onboardedStore(),
        liturgyError: const LiturgyException(
          'LITURGY_UNAVAILABLE',
          statusCode: 503,
          apiCode: 'LITURGY_UNAVAILABLE',
          message: 'Today not synced',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'A liturgia de hoje ainda não está disponível. Não exibiremos uma leitura de outro dia como se fosse a de hoje.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Abrir o Rosário'), findsOneWidget);
  });

  testWidgets('LiturgyPage hides retry on 400 INVALID_REQUEST while keeping Rosary fallback',
      (tester) async {
    await tester.pumpWidget(
      appOver(
        onboardedStore(),
        liturgyError: const LiturgyException(
          'INVALID_REQUEST',
          statusCode: 400,
          apiCode: 'INVALID_REQUEST',
          message: 'Invalid X-Timezone header',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(find.text('A liturgia não está disponível agora.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);
    expect(find.text('Abrir o Rosário'), findsOneWidget);
  });

  testWidgets('SanctuaryPage does not substitute embedded liturgy on 503 LITURGY_UNAVAILABLE',
      (tester) async {
    await tester.pumpWidget(
      appOver(
        onboardedStore(),
        now: DateTime.parse('2026-08-25T14:00:00Z'),
        liturgyError: const LiturgyException(
          'LITURGY_UNAVAILABLE',
          statusCode: 503,
          apiCode: 'LITURGY_UNAVAILABLE',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final embedded = getEmbeddedDailyLiturgy('2026-08-25')!;
    expect(find.text(embedded.title), findsNothing);
    expect(
      find.text(
        'A liturgia de hoje ainda não está disponível. Não exibiremos uma leitura de outro dia como se fosse a de hoje.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('verse numbers render as compact raised superscripts without double spacing',
      (tester) async {
    const liturgy = DailyLiturgy(
      date: '2026-09-02',
      title: 'Liturgia com versículos',
      color: LiturgicalColor.green,
      collect: null,
      offerings: null,
      communion: null,
      groups: [
        LiturgyGroup(
          kind: ReadingKind.firstReading,
          items: [
            LiturgyReading(
              title: 'Leitura do Livro do Êxodo',
              reference: 'Ex 22,20-22',
              text: '20\nNão oprimas o estrangeiro.21Não façais mal à viúva. E a carne22 e o pão.',
            ),
          ],
        ),
      ],
      source: LiturgySource(
        provider: 'API',
        fetchedAt: '2026-09-02T08:00:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: liturgy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    final richTextWidgets = tester.widgetList<RichText>(find.byType(RichText));
    final verseSpans = <WidgetSpan>[];
    for (final rich in richTextWidgets) {
      rich.text.visitChildren((span) {
        if (span is WidgetSpan &&
            span.alignment == PlaceholderAlignment.aboveBaseline &&
            span.baseline == TextBaseline.alphabetic) {
          verseSpans.add(span);
        }
        return true;
      });
    }
    expect(verseSpans.length, 3);

    for (final numLabel in ['20', '21', '22']) {
      final verseFinder = find.text(numLabel);
      expect(verseFinder, findsOneWidget);
      final verseText = tester.widget<Text>(verseFinder);
      expect(verseText.style?.fontSize, lessThan(12));
      expect(verseText.style?.fontWeight, FontWeight.w500);
    }
  });

  testWidgets('LiturgyPage consolidates Gospel groups and always shows and shares the long version',
      (tester) async {
    const shortGospel = LiturgyReading(
      title: 'Evangelho (forma breve)',
      reference: 'Mt 25,1-6',
      text: 'Versão curta do Evangelho.',
    );
    const longGospel = LiturgyReading(
      title: 'Evangelho (forma longa)',
      reference: 'Mt 25,1-13',
      text: 'Versão longa e completa do Evangelho proclamado na missa.',
    );
    const liturgy = DailyLiturgy(
      date: '2026-09-02',
      title: 'Liturgia com Evangelho longo',
      color: LiturgicalColor.green,
      collect: null,
      offerings: null,
      communion: null,
      groups: [
        LiturgyGroup(kind: ReadingKind.gospel, items: [shortGospel]),
        LiturgyGroup(kind: ReadingKind.gospel, items: [longGospel]),
      ],
      source: LiturgySource(
        provider: 'API',
        fetchedAt: '2026-09-02T08:00:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: liturgy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Only one Gospel is shown — the long form.
    expect(find.textContaining('Versão longa e completa'), findsOneWidget);
    expect(find.textContaining('Versão curta do Evangelho'), findsNothing);
    expect(find.text('Mt 25,1-13'), findsOneWidget);
    expect(find.text('Mt 25,1-6'), findsNothing);

    await tester.tap(find.byTooltip('Compartilhar Evangelho'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mt 25,1-13'), findsWidgets);
  });

  testWidgets('Psalm splits poetic hemistich lines and reading does not duplicate acclamation',
      (tester) async {
    const liturgy = DailyLiturgy(
      date: '2026-09-02',
      title: 'Liturgia com salmo',
      color: LiturgicalColor.green,
      collect: null,
      offerings: null,
      communion: null,
      groups: [
        LiturgyGroup(
          kind: ReadingKind.firstReading,
          items: [
            LiturgyReading(
              title: 'Primeira leitura',
              reference: 'Is 1,1',
              text: 'Ouvi a palavra do Senhor.\nPalavra do Senhor.',
            ),
          ],
        ),
        LiturgyGroup(
          kind: ReadingKind.psalm,
          items: [
            LiturgyReading(
              title: 'Salmo responsorial',
              reference: 'Sl 17(18),2-3a (R. 2)',
              text:
                  'R. Eu vos amo, ó Senhor, sois minha força. 2 Eu vos amo, ó Senhor! * 3a minha rocha e salvador! R.',
            ),
          ],
        ),
      ],
      source: LiturgySource(
        provider: 'API',
        fetchedAt: '2026-09-02T08:00:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: liturgy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Already ends with "Palavra do Senhor." -> do not render a duplicate response cue.
    expect(find.textContaining('Graças a Deus.'), findsNothing);

    await tester.tap(find.text('Salmo'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Eu vos amo, ó Senhor!'), findsWidgets);
    expect(find.textContaining('minha rocha e salvador!'), findsOneWidget);
    expect(find.textContaining('– R.'), findsOneWidget);
  });

  testWidgets('Psalm without slash splits multi-sentence stanza into separate poetic lines',
      (tester) async {
    const liturgy = DailyLiturgy(
      date: '2026-09-02',
      title: 'Liturgia com salmo em prosa',
      color: LiturgicalColor.green,
      collect: null,
      offerings: null,
      communion: null,
      groups: [
        LiturgyGroup(
          kind: ReadingKind.psalm,
          items: [
            LiturgyReading(
              title: 'Salmo responsorial',
              reference: 'Sl 95(96),10-13',
              refrain: 'O Senhor vem julgar a terra.',
              text:
                  'Dizei entre as gentes que o Senhor reinou. Porque firmou a redondeza da terra. Alegrem-se os céus e a terra.',
            ),
          ],
        ),
      ],
      source: LiturgySource(
        provider: 'API',
        fetchedAt: '2026-09-02T08:00:00Z',
        freshness: LiturgyFreshness.live,
      ),
    );

    await tester.pumpWidget(appOver(onboardedStore(), liturgy: liturgy));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    final line1 = find.text('Dizei entre as gentes que o Senhor reinou.');
    final line2 = find.textContaining('Porque firmou a redondeza da terra.');
    final line3 = find.textContaining('Alegrem-se os céus e a terra.');
    expect(line1, findsOneWidget);
    expect(line2, findsOneWidget);
    expect(line3, findsOneWidget);
    expect(tester.getTopLeft(line1).dy, lessThan(tester.getTopLeft(line2).dy));
    expect(tester.getTopLeft(line2).dy, lessThan(tester.getTopLeft(line3).dy));
  });
}
