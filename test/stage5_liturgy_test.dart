import 'dart:convert';

import 'package:evangelizae_app/features/liturgy/liturgy_page.dart';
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
    expect(find.text('SEÇÕES DA CELEBRAÇÃO'), findsOneWidget);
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
}
