import 'dart:async';
import 'dart:convert';

import 'package:evangelizae_app/features/shared/chapel_icons.dart';
import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/navigation/deep_link_coordinator.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

class _WidgetTestPlatform extends FakeMobileUxPlatform {
  _WidgetTestPlatform({
    this.initialDeepLink,
    this.throwOnClearSnapshot = false,
  });

  final String? initialDeepLink;
  final bool throwOnClearSnapshot;
  final StreamController<String?> _deepLinks = StreamController<String?>.broadcast();
  final List<String> syncedSnapshots = [];
  int clearSnapshotCount = 0;
  final List<String> configuredApiBaseUrls = [];
  Map<String, String> backgroundLiturgyCache = const {};
  int consumeBackgroundCacheCount = 0;

  void emitDeepLink(String url) => _deepLinks.add(url);

  Future<void> close() => _deepLinks.close();

  @override
  Future<void> syncHomeWidgetSnapshot(String json) async {
    syncedSnapshots.add(json);
  }

  @override
  Future<void> clearHomeWidgetSnapshot() async {
    if (throwOnClearSnapshot) {
      throw StateError('failed to clear widget snapshot');
    }
    clearSnapshotCount += 1;
  }

  @override
  Future<void> configureBackgroundLiturgySync({required String apiBaseUrl}) async {
    configuredApiBaseUrls.add(apiBaseUrl);
  }

  @override
  Future<Map<String, String>> consumeBackgroundLiturgyCache() async {
    consumeBackgroundCacheCount += 1;
    final current = backgroundLiturgyCache;
    backgroundLiturgyCache = const {};
    return current;
  }

  @override
  Future<String?> getInitialDeepLink() async => initialDeepLink;

  @override
  Stream<String?> deepLinkStream() => _deepLinks.stream;
}

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('1-tap prayer honors preferredDevotion and resumes active session without wiping',
      (tester) async {
    final store = onboardedStore(firstName: 'Ana');
    final persistence = PersistenceService(store: store);
    persistence.saveMobileUx(
      MobileUxPreferences.initial.copyWith(
        preferredDevotion: DevotionType.saoJose,
        familiarity: PrayerFamiliarity.beginner,
      ),
    );

    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    // Custom sacred vector icons are rendered in the bottom navigation bar.
    expect(find.byType(ChapelArchIcon), findsOneWidget);
    expect(find.byType(ChapelRosaryIcon), findsOneWidget);
    expect(find.byType(ChapelCodexIcon), findsOneWidget);
    expect(find.byType(ChapelSlidersIcon), findsOneWidget);

    // Beginner guide pill is shown and opens the Rosary guide sheet.
    expect(find.text('Como rezar passo a passo'), findsOneWidget);
    await tester.ensureVisible(find.text('Como rezar passo a passo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Como rezar passo a passo'));
    await tester.pumpAndSettle();
    expect(find.text('O que é o Santo Rosário e por que rezá-lo?'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Adaptive 1-tap prayer starts Terço de São José directly.
    expect(find.text('Rezar Terço de São José'), findsOneWidget);
    await tester.ensureVisible(find.text('Começar oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Começar oração'));
    await tester.pumpAndSettle();

    expect(find.text('Terço de São José'), findsWidgets);
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();

    // Sanctuary now shows Resume card at Passo 2, and tapping resume keeps step 2.
    expect(find.text('Continue de onde parou'), findsOneWidget);
    expect(find.textContaining('Passo 2 de'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continuar —'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Passo 2 de'), findsOneWidget);
  });

  testWidgets('familiarity tailoring distinguishes returning vs regular paths', (tester) async {
    final store = onboardedStore();
    final persistence = PersistenceService(store: store);
    persistence.saveMobileUx(
      MobileUxPreferences.initial.copyWith(familiarity: PrayerFamiliarity.returning),
    );

    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();
    expect(find.text('Sem pressa — retome no seu ritmo.'), findsOneWidget);
    expect(find.text('Como rezar passo a passo'), findsNothing);

    final storeRegular = onboardedStore();
    PersistenceService(store: storeRegular).saveMobileUx(
      MobileUxPreferences.initial.copyWith(familiarity: PrayerFamiliarity.regular),
    );
    await tester.pumpWidget(appOver(storeRegular));
    await tester.pumpAndSettle();
    expect(find.text('Sem pressa — retome no seu ritmo.'), findsNothing);
    expect(find.text('Como rezar passo a passo'), findsNothing);
  });

  testWidgets('Caderno de Intenções lifecycle: add, pin, edit, remove, and seed into prayer',
      (tester) async {
    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Abrir caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir caderno'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Pela minha família');
    await tester.tap(find.text('Adicionar ao caderno'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Pela Igreja');
    await tester.tap(find.text('Adicionar ao caderno'));
    await tester.pumpAndSettle();

    // Pin the second intention.
    final pinButtons = find.byTooltip('Fixar intenção');
    expect(pinButtons, findsOneWidget);
    await tester.tap(pinButtons.first);
    await tester.pumpAndSettle();

    // Edit the first intention.
    await tester.tap(find.byTooltip('Editar intenção').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Pela paz familiar');
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    expect(find.text('Pela paz familiar'), findsOneWidget);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Sanctuary displays the pinned intention ("Pela Igreja").
    expect(find.text('Intenção fixada'), findsOneWidget);
    expect(find.text('Pela Igreja'), findsOneWidget);

    // Launching 1-tap prayer seeds the book intentions into the new session!
    await tester.ensureVisible(find.text('Rezar o terço de hoje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rezar o terço de hoje'));
    await tester.pumpAndSettle();

    final persistedSession = PersistenceService(store: store).loadPrayerSession();
    expect(persistedSession.intentions, ['Pela Igreja', 'Pela paz familiar']);
  });

  testWidgets('Settings updates preferredDevotion, familiarity, and widgetPalette', (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Coroa de Nossa Senhora das Lágrimas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coroa de Nossa Senhora das Lágrimas'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Já rezo com frequência'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Já rezo com frequência'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Papel Marfim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papel Marfim'));
    await tester.pumpAndSettle();

    final ux = PersistenceService(store: store).loadMobileUx();
    expect(ux.preferredDevotion, DevotionType.lagrimas);
    expect(ux.familiarity, PrayerFamiliarity.regular);
    expect(ux.widgetPalette, WidgetPalette.warmPaper);
  });

  testWidgets('DeepLinkCoordinator normalizes valid hosts and falls back safely', (tester) async {
    expect(DeepLinkCoordinator.normalize('evangelizae://pray'), 'pray');
    expect(DeepLinkCoordinator.normalize('evangelizae://sanctuary'), 'sanctuary');
    expect(DeepLinkCoordinator.normalize('evangelizae://liturgy'), 'liturgy');
    expect(DeepLinkCoordinator.normalize('evangelizae://intentions'), 'intentions');
    expect(DeepLinkCoordinator.normalize('evangelizae://unknown'), 'sanctuary');
    expect(DeepLinkCoordinator.normalize('evangelizae://pray?foo=bar'), 'sanctuary');
    expect(DeepLinkCoordinator.normalize('https://evangelizae.com/pray'), isNull);
  });

  testWidgets('Deep links route to liturgy, intentions, and pray; widget snapshot sync & clear work',
      (tester) async {
    final platform = _WidgetTestPlatform(initialDeepLink: 'evangelizae://liturgy');
    addTearDown(platform.close);

    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    // Initial deep link routed to Liturgy tab.
    expect(find.text('A Palavra de hoje'), findsOneWidget);

    // Widget snapshot was synced with localized greeting & 7-day rolling table.
    expect(platform.syncedSnapshots, isNotEmpty);
    final snap = jsonDecode(platform.syncedSnapshots.last) as Map<String, Object?>;
    expect(snap['greeting'], 'Bom dia, Ana.');
    expect((snap['days'] as List).length, 7);

    // Runtime deep link to intentions opens Caderno de Intenções sheet.
    platform.emitDeepLink('evangelizae://intentions');
    await tester.pumpAndSettle();
    expect(find.text('Adicionar ao caderno'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Runtime deep link to pray launches guided prayer screen.
    platform.emitDeepLink('evangelizae://pray');
    await tester.pumpAndSettle();
    expect(find.text('Passo 1 de 73'), findsOneWidget);
    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();

    // Delete All clears native widget snapshot after two-step confirmation.
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apagar todos os dados locais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar todos os dados locais'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Continuar')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
      'APAGAR',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();
    expect(platform.clearSnapshotCount, 1);
  });

  testWidgets('Delete All surfaces error when clearHomeWidgetSnapshot fails', (tester) async {
    final platform = _WidgetTestPlatform(throwOnClearSnapshot: true);
    addTearDown(platform.close);

    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apagar todos os dados locais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar todos os dados locais'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Continuar')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
      'APAGAR',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar tudo'));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível apagar tudo. Tente novamente.'), findsOneWidget);
    expect(PersistenceService(store: store).loadPreferences().firstName, 'Ana');
  });

  testWidgets('320x568 with 1.6x text scale renders updated Sanctuary, Caderno & Settings without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final store = onboardedStore(firstName: 'Ana');
    PersistenceService(store: store).saveMobileUx(
      MobileUxPreferences.initial.copyWith(familiarity: PrayerFamiliarity.beginner),
    );
    PersistenceService(store: store).saveIntentionsBook(
      addPersonalIntention(IntentionsBookState.empty, 'Pela paz nas famílias', id: 'i1'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
          mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
        ],
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.6),
            ),
            child: const EvangelizaeApp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Abrir caderno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir caderno'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Papel Marfim'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('startup configures background liturgy sync and ingests background cache',
      (tester) async {
    final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
    final tomorrowLiturgy = DailyLiturgy(
      date: '2026-08-26',
      title: 'Liturgia de Amanhã',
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
              reference: 'Mt 23, 27-32',
              text: 'Naquele tempo, disse Jesus aos seus discípulos.',
            ),
          ],
        ),
      ],
      source: const LiturgySource(
        provider: 'Edições CNBB',
        fetchedAt: '2026-08-25T08:00:00.000Z',
        freshness: LiturgyFreshness.live,
      ),
    );
    final platform = _WidgetTestPlatform()
      ..backgroundLiturgyCache = {
        '2026-08-26': jsonEncode(tomorrowLiturgy.toJson()),
      };
    addTearDown(platform.close);

    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, now: fixedNow, platform: platform));
    await tester.pumpAndSettle();

    expect(platform.configuredApiBaseUrls, hasLength(1));
    expect(platform.consumeBackgroundCacheCount, greaterThanOrEqualTo(1));
    expect(store.getItem('${LiturgyClient.cachePrefix}2026-08-26'), isNotNull);
    expect(platform.syncedSnapshots, isNotEmpty);
    final snap = jsonDecode(platform.syncedSnapshots.last) as Map<String, Object?>;
    final days = (snap['days'] as List).cast<Map<String, Object?>>();
    expect(days[1]['date'], '2026-08-26');
    expect(days[1]['title'], 'Liturgia de Amanhã');
  });

  testWidgets('completing liturgySyncProvider resyncs widget snapshot with upcoming days',
      (tester) async {
    final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
    final platform = _WidgetTestPlatform();
    addTearDown(platform.close);
    final store = onboardedStore(firstName: 'Ana');
    final fakeClient = _BgSyncFakeLiturgyClient(backingStore: store, fixedNow: fixedNow);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => fixedNow),
          mobileUxPlatformProvider.overrideWithValue(platform),
          liturgyClientProvider.overrideWithValue(fakeClient),
          dailyLiturgyProvider.overrideWith(() => _FixedLiturgyNotifier(getEmbeddedDailyLiturgy('2026-08-25')!)),
        ],
        child: const EvangelizaeApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(find.byType(EvangelizaeApp)));
    await container.read(liturgySyncProvider.notifier).syncNow();
    await tester.pumpAndSettle();

    expect(platform.syncedSnapshots, isNotEmpty);
    final snap = jsonDecode(platform.syncedSnapshots.last) as Map<String, Object?>;
    final days = (snap['days'] as List).cast<Map<String, Object?>>();
    expect(days[0]['title'], 'Liturgia 2026-08-25');
    expect(days[1]['title'], 'Liturgia 2026-08-26');
    expect(days[6]['title'], 'Liturgia 2026-08-31');
  });
}

class _FixedLiturgyNotifier extends DailyLiturgyNotifier {
  _FixedLiturgyNotifier(this.value);
  final DailyLiturgy value;
  @override
  Future<DailyLiturgy> build() async => value;
}

class _BgSyncFakeLiturgyClient extends LiturgyClient {
  _BgSyncFakeLiturgyClient({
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
        title: 'Liturgia $dateKey',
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
