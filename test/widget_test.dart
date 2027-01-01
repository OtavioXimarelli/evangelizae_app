import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:evangelizae_app/features/settings/settings_page.dart';
import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/platform/mobile_ux_platform.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_app/storage/offline_liturgy_pack.dart';
import 'package:evangelizae_app/theme/chapel_tokens.dart';
import 'package:evangelizae_app/features/rosary/widgets/tactile_rosary_rail.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeMobileUxPlatform implements MobileUxPlatform {
  FakeMobileUxPlatform({
    this.canOpenDnd = false,
    this.dndActive = false,
    this.permissionGranted = true,
    this.localTimeZone,
  });

  bool canOpenDnd;
  bool dndActive;
  bool permissionGranted;
  String? localTimeZone;
  bool canPinWidgetsSupported = false;
  final List<String> pinnedWidgetKinds = [];

  bool? lastImmersive;
  bool? lastKeepScreenOn;
  int openedDndCount = 0;
  int featherTickCount = 0;
  int beadTickCount = 0;
  int completionHapticCount = 0;
  int cancelReminderCount = 0;
  ({String filename, String content})? lastSavedExport;
  ({String filename, String content})? lastSharedExport;
  String? pickedImportContent;
  final List<({String text, String? subject})> sharedTexts = [];
  final List<({String filename, Uint8List pngBytes, String? text, String? subject})>
      sharedImages = [];
  ({String subject, String body})? lastFeedback;
  String appVersion = '1.0.0+1';
  String osVersion = 'Android 15 (API 35)';
  String deviceModel = 'Samsung Galaxy A55';
  int openedNotificationSettingsCount = 0;
  ({int hour, int minute, String title, String body})? lastScheduledReminder;

  @override
  Future<void> setPrayerChrome({required bool immersive, bool? keepScreenOn}) async {
    lastImmersive = immersive;
    lastKeepScreenOn = keepScreenOn ?? immersive;
  }

  @override
  Future<bool> canOpenDndSettings() async => canOpenDnd;

  @override
  Future<bool> isDndActive() async => dndActive;

  @override
  Future<void> openDndSettings() async {
    openedDndCount += 1;
  }

  @override
  Future<bool> requestNotificationPermission() async => permissionGranted;

  @override
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    lastScheduledReminder = (hour: hour, minute: minute, title: title, body: body);
  }

  @override
  Future<void> cancelDailyReminder() async {
    cancelReminderCount += 1;
    lastScheduledReminder = null;
  }

  @override
  Future<void> featherTick() async {
    featherTickCount += 1;
  }

  @override
  Future<void> beadTick() async {
    beadTickCount += 1;
  }

  @override
  Future<void> completionHaptic() async {
    completionHapticCount += 1;
  }

  @override
  Future<bool> saveJsonExport({required String filename, required String content}) async {
    lastSavedExport = (filename: filename, content: content);
    return true;
  }

  @override
  Future<bool> shareJsonExport({required String filename, required String content}) async {
    lastSharedExport = (filename: filename, content: content);
    return true;
  }

  @override
  Future<String?> pickJsonImport() async => pickedImportContent;

  @override
  Future<bool> shareText({required String text, String? subject}) async {
    sharedTexts.add((text: text, subject: subject));
    return true;
  }

  @override
  Future<bool> shareImage({
    required String filename,
    required Uint8List pngBytes,
    String? text,
    String? subject,
  }) async {
    sharedImages.add(
      (filename: filename, pngBytes: pngBytes, text: text, subject: subject),
    );
    return true;
  }

  @override
  Future<bool> sendNativeFeedback({required String subject, required String body}) async {
    lastFeedback = (subject: subject, body: body);
    return true;
  }

  @override
  Future<String> getAppVersion() async => appVersion;

  @override
  Future<String?> getLocalTimeZone() async => localTimeZone;

  @override
  Future<DeviceDiagnostics> getDeviceDiagnostics() async => DeviceDiagnostics(
        appVersion: appVersion,
        osVersion: osVersion,
        deviceModel: deviceModel,
      );

  @override
  Future<void> openNotificationSettings() async {
    openedNotificationSettingsCount += 1;
  }

  @override
  Future<void> syncHomeWidgetSnapshot(String json) async {}

  @override
  Future<void> clearHomeWidgetSnapshot() async {}

  @override
  Future<void> configureBackgroundLiturgySync({required String apiBaseUrl}) async {}

  @override
  Future<Map<String, String>> consumeBackgroundLiturgyCache() async => const {};

  @override
  Future<bool> canPinWidgets() async => canPinWidgetsSupported;

  @override
  Future<bool> requestPinWidget(String kind) async {
    pinnedWidgetKinds.add(kind);
    return true;
  }

  @override
  Future<String?> getInitialDeepLink() async => null;

  @override
  Stream<String?> deepLinkStream() => const Stream.empty();
}

/// Builds a [MemoryStore] pre-seeded as an already-onboarded user.
MemoryStore onboardedStore({
  String firstName = '',
  String theme = 'system',
  bool rosaryGuideSeen = true,
}) =>
    MemoryStore({
      StorageKeys.preferences: jsonEncode({
        'state': {
          'firstName': firstName,
          'theme': theme,
          'onboardedAt': '2026-08-25T10:00:00.000Z',
          'rosaryGuideSeen': rosaryGuideSeen,
        },
        'version': 4,
      }),
    });

/// The app under test over an in-memory store (no Isar, no disk, no network).
Widget appOver(
  MemoryStore store, {
  DateTime? now,
  DailyLiturgy? liturgy,
  Object? liturgyError,
  MobileUxPlatform? platform,
}) {
  final fixedNow = now ?? DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      mobileUxPlatformProvider.overrideWithValue(platform ?? FakeMobileUxPlatform()),
      dailyLiturgyProvider.overrideWith(() => _StubLiturgyNotifier(liturgy: liturgy, error: liturgyError)),
    ],
    child: const EvangelizaeApp(),
  );
}

class _StubLiturgyNotifier extends DailyLiturgyNotifier {
  _StubLiturgyNotifier({this.liturgy, this.error});

  final DailyLiturgy? liturgy;
  final Object? error;

  @override
  Future<DailyLiturgy> build() async {
    if (error != null) throw error!;
    if (liturgy != null) return liturgy!;
    return getEmbeddedDailyLiturgy('2026-08-25')!;
  }
}

void main() {
  // Production main() initializes the bundled IANA database before runApp;
  // widget tests enter through the widget, so they must do the same.
  setUpAll(initTimeZoneDatabase);

  testWidgets('fresh install shows public welcome, optional onboarding, and enters sanctuary',
      (tester) async {
    final store = MemoryStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    expect(find.text('Um lugar simples para voltar a Deus todos os dias.'), findsOneWidget);
    await tester.tap(find.text('Preparar meu espaço'));
    await tester.pumpAndSettle();

    expect(find.text('Quem vai rezar aqui?'), findsOneWidget);
    expect(find.text('Pular por enquanto'), findsOneWidget);

    await tester.tap(find.text('Pular por enquanto'));
    await tester.pumpAndSettle();

    expect(find.text('Rezar o terço de hoje'), findsOneWidget);
  });

  testWidgets('prepared user lands on sanctuary and switches tabs', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore(firstName: 'Ana')));
    await tester.pumpAndSettle();

    // Personalized greeting and sanctuary actions are visible.
    expect(find.textContaining('Ana'), findsOneWidget);
    expect(find.text('Rezar o terço de hoje'), findsOneWidget);
    expect(find.text('Início'), findsWidgets);

    // Rosary tab lists the available devotions.
    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
    expect(find.text('Terço de São José'), findsOneWidget);

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();
    expect(find.text('A Palavra de hoje'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Seu espaço, do seu jeito.'), findsOneWidget);
  });

  testWidgets('chapel tokens are wired into the theme', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(NavigationBar));
    final tokens = Theme.of(context).extension<ChapelTokens>()!;
    expect(tokens.paper, const Color(0xFFF3ECDF));
    expect(tokens.oxblood, const Color(0xFF812638));
    expect(tokens.chapel, const Color(0xFF1D2927));
  });

  testWidgets('the persisted theme preference drives the app theme mode', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore(theme: 'dark')));
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
  });

  testWidgets('guided Rosary starts at step 1 of 75, advances, saves, and resumes', (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    // Open Rosary tab and start today's mysteries.
    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    // Step 1 of 75.
    expect(find.text('Passo 1 de 75'), findsOneWidget);
    expect(find.byTooltip('Próxima oração'), findsOneWidget);
    expect(find.byType(TactileRosaryRail), findsOneWidget);

    // Advance to step 2.
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);

    // Leave prayer via top-left close button → confirm "Pausar e sair".
    await tester.tap(find.byTooltip('Sair da oração'));
    await tester.pumpAndSettle();
    expect(find.text('Encerrar esta oração?'), findsOneWidget);
    await tester.tap(find.text('Pausar e sair'));
    await tester.pumpAndSettle();

    // Return to Sanctuary and verify Resume card shows step 2 of 75.
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.text('Continue de onde parou'), findsOneWidget);
    expect(find.textContaining('Passo 2 de 75'), findsOneWidget);
  });

  testWidgets('system back button guards an in-progress Rosary session', (tester) async {
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);

    // Simulate Android system back press: must confirm rather than pop.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Encerrar esta oração?'), findsOneWidget);

    await tester.tap(find.text('Continuar rezando'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 2 de 75'), findsOneWidget);

    // Back press → Discard resets session and exits.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
    expect(find.text('Continue de onde parou'), findsNothing);
  });

  testWidgets('prayer screen manages sacred chrome, Focus/DND opt-in, and opt-in haptics', (tester) async {
    final platform = FakeMobileUxPlatform(canOpenDnd: true, dndActive: false);
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rezar os mistérios de hoje'));
    await tester.tap(find.text('Rezar os mistérios de hoje'));
    await tester.pumpAndSettle();

    // Sacred chrome + keep-awake enabled on entry; Focus/DND prompt shown on opening step.
    expect(platform.lastImmersive, isTrue);
    expect(platform.lastKeepScreenOn, isTrue);
    expect(find.text('Silenciar interrupções durante a oração?'), findsOneWidget);

    await tester.ensureVisible(find.text('Configurar Não Perturbar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurar Não Perturbar'));
    await tester.pumpAndSettle();
    expect(platform.openedDndCount, 1);

    // Disable haptics & immersive bars in Prayer Options: keep-screen-on stays active!
    await tester.tap(find.byTooltip('Opções da oração'));
    await tester.pumpAndSettle();
    final sheetScroll = find
        .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('Ocultar barras do sistema durante a oração'),
      200,
      scrollable: sheetScroll,
    );
    await tester.tap(find.text('Ocultar barras do sistema durante a oração'));
    await tester.pumpAndSettle();
    expect(platform.lastImmersive, isFalse);
    expect(platform.lastKeepScreenOn, isTrue);

    await tester.scrollUntilVisible(
      find.text('Toque tátil discreto na oração'),
      200,
      scrollable: sheetScroll,
    );
    await tester.tap(find.text('Toque tátil discreto na oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Haptics disabled: advancing to step 9 (1st Mystery intro) emits 0 ticks.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 9 de 75'), findsOneWidget);
    expect(platform.featherTickCount, 0);
    expect(platform.beadTickCount, 0);

    // Re-enable haptics in Prayer Options.
    await tester.tap(find.byTooltip('Opções da oração'));
    await tester.pumpAndSettle();
    final sheetScroll2 = find
        .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.text('Toque tátil discreto na oração'),
      200,
      scrollable: sheetScroll2,
    );
    await tester.tap(find.text('Toque tátil discreto na oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // Advance across Mystery Intro, Our Father (step 10),
    // and 10 Hail Marys (steps 11..20) onto Glory (step 21): light bead ticks only!
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 11; i++) {
      await tester.tap(find.byTooltip('Próxima oração'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Passo 21 de 75'), findsOneWidget);
    expect(platform.featherTickCount, 0);
    expect(platform.beadTickCount, 12);

    // Advance onto 2nd Mystery contemplation (step 22): exactly 1 boundary tick!
    await tester.tap(find.byTooltip('Próxima oração'));
    await tester.pumpAndSettle();
    expect(find.text('Passo 22 de 75'), findsOneWidget);
    expect(platform.featherTickCount, 1);

    // Exit prayer: restores edge-to-edge chrome and releases keep-awake.
    await tester.tap(find.byTooltip('Sair da oração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar e sair'));
    await tester.pumpAndSettle();
    expect(platform.lastImmersive, isFalse);
    expect(platform.lastKeepScreenOn, isFalse);
  });

  testWidgets('first-time Rosary guide prompt appears until dismissed', (tester) async {
    final store = onboardedStore(rosaryGuideSeen: false);
    await tester.pumpWidget(appOver(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rosário'));
    await tester.pumpAndSettle();

    expect(find.text('Primeira vez rezando o Rosário?'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(find.text('Primeira vez rezando o Rosário?'), findsNothing);
  });

  testWidgets('liturgy tab displays embedded liturgy honestly', (tester) async {
    await tester.pumpWidget(appOver(onboardedStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    // Embedded liturgy notice declares its public-domain source honestly.
    expect(find.textContaining('cópia integrada'), findsOneWidget);
    expect(find.text('PRIMEIRA LEITURA'), findsOneWidget);
  });

  testWidgets('liturgy tab shows honest error state when unavailable', (tester) async {
    await tester.pumpWidget(
      appOver(onboardedStore(), liturgyError: const LiturgyException('LITURGY_API_503')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();

    expect(find.text('A liturgia não está disponível agora.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('settings supports theme switching, OS reminder opt-in, and native backup save', (tester) async {
    final platform = FakeMobileUxPlatform(permissionGranted: true);
    final store = onboardedStore(firstName: 'Ana');
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    // Opt-in to single daily OS notification reminder via pre-prompt sheet (16.1).
    await tester.ensureVisible(find.text('Lembrete diário por notificação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lembrete diário por notificação'));
    await tester.pumpAndSettle();
    expect(
      find.text('Um lembrete gentil, uma vez por dia, no horário que você escolher.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Permitir lembrete'));
    await tester.pumpAndSettle();
    expect(platform.lastScheduledReminder, isNotNull);
    expect(platform.lastScheduledReminder!.hour, 7);
    expect(platform.lastScheduledReminder!.minute, 0);
    expect(platform.lastScheduledReminder!.title, 'Este é o horário que você reservou para rezar.');

    // Switch theme to dark.
    await tester.ensureVisible(find.text('Escura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escura'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);

    // Native backup sheet saves a real .json file via the OS document API —
    // no clipboard dump, no browser download.
    await tester.ensureVisible(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    expect(find.text('Cópia de segurança local'), findsOneWidget);
    expect(find.text('A cópia JSON foi preparada para download.'), findsNothing);

    await tester.tap(find.text('Salvar arquivo .json'));
    await tester.pumpAndSettle();
    expect(platform.lastSavedExport, isNotNull);
    expect(platform.lastSavedExport!.filename, 'evangelizae-dados-2026-08-25.json');
    expect(
      (jsonDecode(platform.lastSavedExport!.content) as Map<String, Object?>)['format'],
      'evangelizae-export',
    );
    expect(find.text('Cópia .json salva no aparelho.'), findsOneWidget);

    // Offline readiness card reflects the 7-day rolling liturgy cache honestly.
    final settingsScrollable = find
        .descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.textContaining('Liturgia em cache para os próximos'),
      200,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('DADOS'), findsOneWidget);
    expect(find.text('Disponibilidade sem conexão'), findsOneWidget);
    expect(find.text('Sincronizar próximos 7 dias'), findsOneWidget);
  });

  testWidgets('settings backup sheet shares the .json file through the OS share sheet', (tester) async {
    final platform = FakeMobileUxPlatform();
    await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exportar uma cópia em JSON'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartilhar arquivo .json'));
    await tester.pumpAndSettle();

    expect(platform.lastSharedExport, isNotNull);
    expect(platform.lastSharedExport!.filename, 'evangelizae-dados-2026-08-25.json');
    expect(
      (jsonDecode(platform.lastSharedExport!.content) as Map<String, Object?>)['format'],
      'evangelizae-export',
    );
  });

  testWidgets('settings restores a .json backup natively and rejects invalid files', (tester) async {
    // A backup from another device: name + one completed Rosary.
    final sourceNow = DateTime.parse('2026-08-25T14:00:00Z');
    final source = MemoryStore();
    final sourcePersistence = PersistenceService(store: source, now: () => sourceNow);
    sourcePersistence.savePreferences(
      completeOnboarding(Preferences.initial.copyWith(firstName: 'Maria'), sourceNow),
    );
    sourcePersistence.savePrayerSession(
      completeRosary(initRosary(sourcePersistence.loadPrayerSession(), now: sourceNow), now: sourceNow),
    );
    final backup = sourcePersistence.exportJson();

    final platform = FakeMobileUxPlatform()..pickedImportContent = backup;
    final store = onboardedStore();
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Restaurar cópia .json do aparelho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurar cópia .json do aparelho'));
    await tester.pumpAndSettle();

    expect(find.text('Dados locais restaurados com sucesso.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Maria'), findsOneWidget);
    expect(PersistenceService(store: store).loadPrayerSession().completions, hasLength(1));

    // Let the success snackbar dismiss before the second attempt.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // A random .json file is rejected honestly, nothing is overwritten.
    platform.pickedImportContent = '{"format":"something-else","version":1,"data":{}}';
    await tester.ensureVisible(find.text('Restaurar cópia .json do aparelho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurar cópia .json do aparelho'));
    await tester.pumpAndSettle();
    expect(find.text('O arquivo selecionado não é uma cópia válida do Evangelizae.'), findsOneWidget);
    expect(PersistenceService(store: store).loadPrayerSession().completions, hasLength(1));
  });

  group('state wiring', () {
    final now = DateTime.parse('2026-08-20T21:00:00Z');

    ProviderContainer containerOver(MemoryStore store, {FakeMobileUxPlatform? platform}) {
      final container = ProviderContainer(overrides: [
        storeProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
        mobileUxPlatformProvider.overrideWithValue(platform ?? FakeMobileUxPlatform()),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    test('every prayer transition is persisted and survives a relaunch', () {
      final store = MemoryStore();
      final container = containerOver(store);
      container.read(prayerSessionProvider.notifier)
        ..start()
        ..advance(75)
        ..advance(75)
        ..addIntentionText('pela família');
      expect(container.read(prayerSessionProvider).currentStepIndex, 2);

      final relaunched = containerOver(store).read(prayerSessionProvider);
      expect(relaunched.currentStepIndex, 2);
      expect(relaunched.intentions, ['pela família']);
      expect(relaunched.sessionStartedAt, '2026-08-20T21:00:00.000Z');
    });

    test('preference changes are persisted', () {
      final store = MemoryStore();
      containerOver(store).read(preferencesProvider.notifier)
        ..setTheme(ThemePreference.light)
        ..finishOnboarding();

      final relaunched = containerOver(store).read(preferencesProvider);
      expect(relaunched.theme, ThemePreference.light);
      expect(relaunched.onboardedAt, '2026-08-20T21:00:00.000Z');
    });

    test('deleteAll clears store, cancels OS reminders, and resets in-memory state', () async {
      final store = MemoryStore();
      final platform = FakeMobileUxPlatform();
      final container = containerOver(store, platform: platform);
      container.read(preferencesProvider.notifier).setFirstName('Ana');
      await container.read(mobileUxProvider.notifier).toggleOsReminder(
            enabled: true,
            reminderTime: '07:00',
            title: 'Lembrete',
            body: 'Corpo',
          );
      container.read(prayerSessionProvider.notifier)
        ..start()
        ..complete();
      expect(container.read(prayerSessionProvider).completions, hasLength(1));
      expect(container.read(mobileUxProvider).osReminderEnabled, isTrue);

      await container.read(dataOwnershipProvider).deleteAll();

      expect(platform.cancelReminderCount, 1);
      expect(store.keys().where((key) => key.startsWith('evangelizae-')), isEmpty);
      expect(container.read(preferencesProvider).firstName, '');
      expect(container.read(mobileUxProvider).osReminderEnabled, isFalse);
      expect(container.read(prayerSessionProvider).completions, isEmpty);
    });
  });

  test('OfflineLiturgyPack reports honest bundled date count and label', () async {
    final pack = OfflineLiturgyPack(bundle: _FileAssetBundle());
    await pack.ensureLoaded();
    expect(pack.entryCount, 4);
    expect(pack.coverageLabel, '4 datas integradas');
    expect(pack.coverageLabel, isNot(contains('2026–2027')));
    expect(await pack.lookup('2026-12-06'), isNotNull);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      'Step 1 compact DND banner keeps prayer and tap hint visible at ${scale}x on 390x844',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final platform = FakeMobileUxPlatform(canOpenDnd: true, dndActive: false);
        await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();

        final dndFinder = find.text('Silenciar interrupções durante a oração?');
        final prayerFinder = find.textContaining('Em nome do Pai, do Filho e do Espírito Santo');
        final hintFinder = find.text('Toque para avançar');

        expect(dndFinder, findsOneWidget);
        expect(prayerFinder, findsOneWidget);
        expect(hintFinder, findsOneWidget);

        expect(tester.getRect(prayerFinder).bottom, lessThanOrEqualTo(844));
        expect(tester.getRect(hintFinder).bottom, lessThanOrEqualTo(844));
        if (scale == 1.0) {
          expect(tester.getRect(dndFinder).bottom, lessThanOrEqualTo(844));
        }
      },
    );
  }
}

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
}
