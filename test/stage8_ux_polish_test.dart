import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:evangelizae_app/features/liturgy/liturgy_page.dart';
import 'package:evangelizae_app/features/onboarding/onboarding_page.dart';
import 'package:evangelizae_app/features/onboarding/welcome_page.dart';
import 'package:evangelizae_app/features/rosary/rosary_options_sheet.dart';
import 'package:evangelizae_app/features/rosary/rosary_prayer_screen.dart';
import 'package:evangelizae_app/features/sanctuary/intentions_book_sheet.dart';
import 'package:evangelizae_app/features/sanctuary/prayer_history_sheet.dart';
import 'package:evangelizae_app/features/sanctuary/sanctuary_page.dart';
import 'package:evangelizae_app/features/settings/info_pages.dart';
import 'package:evangelizae_app/features/settings/settings_page.dart';
import 'package:evangelizae_app/features/shared/chapel_page_scaffold.dart';
import 'package:evangelizae_app/l10n/app_localizations.dart';
import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/state/providers.dart';
import 'package:evangelizae_app/theme/app_theme.dart';
import 'package:evangelizae_app/theme/chapel_tokens.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

class _PendingLiturgyNotifier extends DailyLiturgyNotifier {
  _PendingLiturgyNotifier(this.completer);

  final Completer<DailyLiturgy> completer;

  @override
  Future<DailyLiturgy> build() => completer.future;
}

Widget _pendingApp(
  MemoryStore store,
  Completer<DailyLiturgy> completer,
) {
  final fixedNow = DateTime.parse('2026-08-25T14:00:00Z');
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(store),
      clockProvider.overrideWithValue(() => fixedNow),
      mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
      dailyLiturgyProvider.overrideWith(() => _PendingLiturgyNotifier(completer)),
    ],
    child: const EvangelizaeApp(),
  );
}

Future<void> _loadAppFonts() async {
  final serifFile = File('assets/fonts/SourceSerif4.ttf');
  final sansFile = File('assets/fonts/SourceSans3.ttf');
  if (serifFile.existsSync()) {
    final bytes = serifFile.readAsBytesSync();
    await (FontLoader('Source Serif 4')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
  if (sansFile.existsSync()) {
    final bytes = sansFile.readAsBytesSync();
    await (FontLoader('Source Sans 3')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
  try {
    final iconsFont = rootBundle.load('fonts/MaterialIcons-Regular.otf');
    await (FontLoader('MaterialIcons')..addFont(iconsFont)).load();
  } catch (_) {
    // Optional in headless test environments.
  }
}

Widget _goldenHost({
  required Brightness brightness,
  required Widget Function(BuildContext context) builder,
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.dark(LiturgicalSeason.ordinary)
      : AppTheme.light(LiturgicalSeason.ordinary);
  return ProviderScope(
    overrides: [
      storeProvider.overrideWithValue(onboardedStore()),
      clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
      mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform(canOpenDnd: true)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        AppLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: Builder(
        builder: (context) => Scaffold(
          backgroundColor: ChapelTokens.of(context).paper,
          body: builder(context),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    initTimeZoneDatabase();
    await _loadAppFonts();
  });

  group('Item 2.6: Loading, empty and error states', () {
    testWidgets('LiturgyPage shows ChapelSkeleton when loading and static under reduce-motion',
        (tester) async {
      final completer = Completer<DailyLiturgy>();
      addTearDown(() {
        if (!completer.isCompleted) {
          completer.complete(getEmbeddedDailyLiturgy('2026-08-25')!);
        }
      });

      await tester.pumpWidget(_pendingApp(onboardedStore(), completer));
      await tester.pump();

      await tester.tap(find.text('Liturgia'));
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.descendant(
          of: find.byType(LiturgyPage),
          matching: find.byType(ChapelSkeleton),
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.hasRunningAnimations, isTrue);

      // Re-mount with OS reduce-motion enabled and verify zero animation ticks.
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);

      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('reduced-motion'),
          child: _pendingApp(onboardedStore(), completer),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Liturgia'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final skeletonFinder = find.descendant(
        of: find.byType(LiturgyPage),
        matching: find.byType(ChapelSkeleton),
      );
      expect(skeletonFinder, findsOneWidget);
      expect(
        find.descendant(of: skeletonFinder, matching: find.byType(AnimatedBuilder)),
        findsNothing,
      );
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('LiturgyPage error state uses ChapelErrorState with retry and Rosary fallback',
        (tester) async {
      await tester.pumpWidget(
        appOver(onboardedStore(), liturgyError: const LiturgyException('LITURGY_API_503')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();

      expect(find.byType(ChapelErrorState), findsOneWidget);
      expect(find.text('Não conseguimos carregar. Tente de novo em instantes.'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(find.text('Abrir o Rosário'), findsOneWidget);
    });

    testWidgets('SanctuaryPage shows ChapelSkeleton while dailyLiturgyProvider is loading',
        (tester) async {
      final completer = Completer<DailyLiturgy>();
      addTearDown(() {
        if (!completer.isCompleted) {
          completer.complete(getEmbeddedDailyLiturgy('2026-08-25')!);
        }
      });

      await tester.pumpWidget(_pendingApp(onboardedStore(), completer));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SanctuaryPage),
          matching: find.byType(ChapelSkeleton),
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
        'SanctuaryPage falls back to embedded pack with Offline chip on error for covered date',
        (tester) async {
      await tester.pumpWidget(
        appOver(
          onboardedStore(),
          now: DateTime.parse('2026-08-25T14:00:00Z'),
          liturgyError: const LiturgyException('LITURGY_OFFLINE'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Offline'));
      await tester.pumpAndSettle();

      expect(find.text('Offline'), findsOneWidget);
      expect(
        find.text('Sem conexão agora — a liturgia de hoje está guardada no aparelho.'),
        findsOneWidget,
      );
      final embedded = getEmbeddedDailyLiturgy('2026-08-25')!;
      expect(find.text(embedded.title), findsWidgets);
    });

    testWidgets('SanctuaryPage shows compact ChapelErrorState on error when no embedded pack fits',
        (tester) async {
      await tester.pumpWidget(
        appOver(
          onboardedStore(),
          now: DateTime.parse('2099-01-01T14:00:00Z'),
          liturgyError: const LiturgyException('LITURGY_OFFLINE'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(ChapelErrorState));
      await tester.pumpAndSettle();

      expect(find.byType(ChapelErrorState), findsOneWidget);
      expect(find.text('Não conseguimos carregar. Tente de novo em instantes.'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });

    testWidgets('Empty states in Sanctuary Caderno, IntentionsBookSheet, and PrayerHistorySheet',
        (tester) async {
      await tester.pumpWidget(appOver(onboardedStore()));
      await tester.pumpAndSettle();

      // 1. Sanctuary Caderno empty state
      expect(
        find.descendant(
          of: find.byType(SanctuaryPage),
          matching: find.byType(ChapelEmptyState),
        ),
        findsOneWidget,
      );
      expect(find.text('Seu caderno está em branco'), findsOneWidget);

      // 2. IntentionsBookSheet empty state + CTA focuses input
      await tester.ensureVisible(find.text('Abrir caderno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir caderno'));
      await tester.pumpAndSettle();

      expect(find.text('Escrever sua primeira intenção'), findsOneWidget);
      await tester.tap(find.text('Escrever sua primeira intenção'));
      await tester.pumpAndSettle();
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.focusNode?.hasFocus, isTrue);

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      // 3. PrayerHistorySheet empty state + CTA closes sheet and launches prayer
      await tester.ensureVisible(find.text('SEU CAMINHO, EM PARTICULAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SEU CAMINHO, EM PARTICULAR'));
      await tester.pumpAndSettle();

      expect(find.byType(ChapelEmptyState), findsWidgets);
      expect(find.text('Rezar seu primeiro terço'), findsOneWidget);
      await tester.tap(find.text('Rezar seu primeiro terço'));
      await tester.pumpAndSettle();

      expect(find.text('Passo 1 de 73'), findsOneWidget);
    });
  });

  group('Item 3.8: Navigation, transitions, sheets & dialogs', () {
    testWidgets('AppTheme uses PredictiveBackPageTransitionsBuilder on Android', (tester) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        final builders = theme.pageTransitionsTheme.builders;
        expect(
          builders[TargetPlatform.android],
          isA<PredictiveBackPageTransitionsBuilder>(),
        );
        expect(
          builders[TargetPlatform.iOS],
          isA<FadeForwardsPageTransitionsBuilder>(),
        );
      }
    });

    testWidgets('Active-tab re-tap scrolls to top and tab switch preserves scroll state',
        (tester) async {
      await tester.pumpWidget(appOver(onboardedStore(firstName: 'Ana')));
      await tester.pumpAndSettle();

      final sanctuaryScrollable = find
          .descendant(of: find.byType(SanctuaryPage), matching: find.byType(Scrollable))
          .first;
      await tester.drag(sanctuaryScrollable, const Offset(0, -400));
      await tester.pumpAndSettle();
      final scrolledOffset = tester.state<ScrollableState>(sanctuaryScrollable).position.pixels;
      expect(scrolledOffset, greaterThan(100));

      // Switch to Liturgy and scroll down, then back to Sanctuary: Sanctuary keeps its offset.
      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();
      final liturgyScrollable = find
          .descendant(of: find.byType(LiturgyPage), matching: find.byType(Scrollable))
          .first;
      await tester.drag(liturgyScrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
      final liturgyOffset = tester.state<ScrollableState>(liturgyScrollable).position.pixels;
      expect(liturgyOffset, greaterThan(100));

      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(sanctuaryScrollable).position.pixels,
        closeTo(scrolledOffset, 1.0),
      );

      // Re-tap active tab ("Início") -> scrolls Sanctuary back to top (0.0).
      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      expect(tester.state<ScrollableState>(sanctuaryScrollable).position.pixels, 0.0);

      // Switch to Liturgy -> preserved its offset, then re-tap Liturgy -> scrolls to top.
      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(liturgyScrollable).position.pixels,
        closeTo(liturgyOffset, 1.0),
      );
      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();
      expect(tester.state<ScrollableState>(liturgyScrollable).position.pixels, 0.0);
    });

    testWidgets('showChapelConfirm places destructive danger TextButton left and safe FilledButton right',
        (tester) async {
      bool? result;
      await tester.pumpWidget(
        _goldenHost(
          brightness: Brightness.light,
          builder: (context) => Center(
            child: ChapelPrimaryButton(
              label: 'Abrir',
              onPressed: () async {
                result = await showChapelConfirm(
                  context: context,
                  title: 'Descartar sessão?',
                  body: 'A oração atual será reiniciada.',
                  confirmLabel: 'Descartar',
                  cancelLabel: 'Continuar',
                  isDestructive: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final destructiveFinder = find.widgetWithText(TextButton, 'Descartar');
      final safeFinder = find.widgetWithText(FilledButton, 'Continuar');
      expect(destructiveFinder, findsOneWidget);
      expect(safeFinder, findsOneWidget);

      final destructiveBtn = tester.widget<TextButton>(destructiveFinder);
      final tokens = ChapelTokens.light;
      expect(
        destructiveBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
        tokens.danger,
      );

      final destructiveLeft = tester.getTopLeft(destructiveFinder).dx;
      final safeLeft = tester.getTopLeft(safeFinder).dx;
      expect(destructiveLeft, lessThan(safeLeft));

      await tester.tap(safeFinder);
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    for (final brightness in [Brightness.light, Brightness.dark]) {
      final modeName = brightness == Brightness.light ? 'light' : 'dark';

      testWidgets('Golden: ChapelSheet ($modeName)', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _goldenHost(
            brightness: brightness,
            builder: (context) => Center(
              child: ChapelPrimaryButton(
                label: 'Opções',
                onPressed: () => showRosaryOptionsSheet(
                  context: context,
                  immersiveChrome: true,
                  onImmersiveChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Opções'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/chapel_sheet_$modeName.png'),
        );
      });

      testWidgets('Golden: ChapelConfirm destructive ($modeName)', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _goldenHost(
            brightness: brightness,
            builder: (context) => Center(
              child: ChapelPrimaryButton(
                label: 'Confirmar',
                onPressed: () => showChapelConfirm(
                  context: context,
                  title: 'Apagar todos os dados locais',
                  body: 'Remove preferências, histórico e intenções deste aparelho.',
                  confirmLabel: 'Apagar tudo',
                  cancelLabel: 'Cancelar',
                  isDestructive: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Confirmar'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/chapel_confirm_$modeName.png'),
        );
      });
    }
  });

  group('Item 4.7: Faster first-run experience', () {
    testWidgets('WelcomePage promotes Rezar agora as primary CTA and works with no onboarding data',
        (tester) async {
      final store = MemoryStore();
      await tester.pumpWidget(appOver(store));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ChapelPrimaryButton),
          matching: find.text('Rezar agora'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ChapelSecondaryButton),
          matching: find.text('Preparar meu espaço'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Rezar agora'));
      await tester.pumpAndSettle();

      expect(find.text('Passo 1 de 73'), findsOneWidget);
      expect(PersistenceService(store: store).loadPreferences().onboardedAt, isNotNull);
    });

    testWidgets(
        'After first completed prayer Sanctuary offers 2-step deferred personalization and dismisses on save',
        (tester) async {
      final store = onboardedStore();
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final persistence = PersistenceService(store: store, now: () => now);
      var state = initRosary(persistence.loadPrayerSession(), now: now);
      state = completeRosary(state, now: now);
      persistence.savePrayerSession(state);

      await tester.pumpWidget(appOver(store));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Personalize seu santuário'));
      await tester.pumpAndSettle();
      expect(find.text('Personalizar agora'), findsOneWidget);

      await tester.tap(find.text('Personalizar agora'));
      await tester.pumpAndSettle();

      expect(find.text('ETAPA 1 DE 2'), findsOneWidget);
      expect(find.text('Prepare a luz, a leitura e o silêncio.'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('ETAPA 2 DE 2'), findsOneWidget);

      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(find.text('Personalize seu santuário'), findsNothing);
      expect(
        PersistenceService(store: store).loadMobileUx().personalizePromptDismissed,
        isTrue,
      );
    });
  });

  group('Item 5.9: Prayer screen feel, gestures, haptics, resume & completion', () {
    testWidgets(
        'Tap and swipe advance beads, mystery anchor does not advance, custom actions and reduce-motion work',
        (tester) async {
      final store = onboardedStore();
      final platform = FakeMobileUxPlatform();
      PersistenceService(store: store).saveMobileUx(
        MobileUxPreferences.initial.copyWith(hapticsEnabled: true),
      );

      await tester.pumpWidget(appOver(store, platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rezar o terço de hoje'));
      await tester.pumpAndSettle();

      // First-use tap hint is shown before first advance.
      expect(find.text('Toque para avançar'), findsOneWidget);
      expect(find.text('Passo 1 de 73'), findsOneWidget);

      // Tap prayer text area to advance to step 2 -> hides hint and emits bead light tick.
      await tester.tap(find.textContaining('Em nome do Pai, do Filho e do Espírito Santo'));
      await tester.pumpAndSettle();

      expect(find.text('Passo 2 de 73'), findsOneWidget);
      expect(find.text('Toque para avançar'), findsNothing);
      expect(platform.beadTickCount, 1);

      // Swipe left advances to step 3; swipe right returns to step 2.
      final prayerScrollable = find.descendant(
        of: find.byType(RosaryPrayerScreen),
        matching: find.byType(ListView),
      );
      await tester.fling(prayerScrollable, const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Passo 3 de 73'), findsOneWidget);

      await tester.fling(prayerScrollable, const Offset(300, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Passo 2 de 73'), findsOneWidget);

      // Advance from step 2 to 1st Hail Mary of 1st decade (step 10) and check Mystery anchor + semantics + bead animation.
      for (var i = 0; i < 8; i++) {
        await tester.tap(
          i == 6 ? find.text('Iniciar a década') : find.byTooltip('Próxima oração'),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('Passo 10 de 73'), findsOneWidget);
      expect(platform.featherTickCount, 1);

      // Tapping Mystery anchor expands scripture without advancing step.
      await tester.tap(find.textContaining('A Agonia de Jesus no Jardim das Oliveiras'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Lc 22, 44'), findsOneWidget);
      expect(find.text('Passo 10 de 73'), findsOneWidget);

      // TalkBack custom semantics actions are registered on the prayer reading surface.
      final semanticsHandle = tester.ensureSemantics();
      try {
        final node = tester.getSemantics(find.textContaining('Ave Maria, cheia de graça').first);
        expect(
          node.getSemanticsData().customSemanticsActionIds,
          isNotEmpty,
        );
      } finally {
        semanticsHandle.dispose();
      }

      // Bead AnimatedScale uses 180ms normally and Duration.zero under reduce-motion.
      final activeBeadScale = tester.widgetList<AnimatedScale>(
        find.descendant(
          of: find.byType(RosaryPrayerScreen),
          matching: find.byType(AnimatedScale),
        ),
      ).first;
      expect(activeBeadScale.duration, const Duration(milliseconds: 180));

      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpAndSettle();

      final staticBeadScale = tester.widgetList<AnimatedScale>(
        find.descendant(
          of: find.byType(RosaryPrayerScreen),
          matching: find.byType(AnimatedScale),
        ),
      ).first;
      expect(staticBeadScale.duration, Duration.zero);
    });

    testWidgets(
        'Resume card shows exact mystery and bead on Sanctuary and Rosary tab; completion shares without intentions',
        (tester) async {
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final store = onboardedStore();
      final platform = FakeMobileUxPlatform();
      final persistence = PersistenceService(store: store, now: () => now);
      persistence.saveMobileUx(
        MobileUxPreferences.initial.copyWith(hapticsEnabled: true),
      );

      final steps = buildRosarySequence(MysteryType.dolorosos);
      final targetIndex = steps.indexWhere(
        (s) => s.decadeNumber == 3 && s.beadInDecade == 4,
      );
      expect(targetIndex, greaterThan(0));

      var session = initRosary(
        persistence.loadPrayerSession(),
        mysteryType: MysteryType.dolorosos,
        now: now,
      );
      session = addIntention(session, 'Intenção privada de teste');
      for (var i = 0; i < targetIndex; i++) {
        session = advanceStep(session, steps.length, now: now);
      }
      persistence.savePrayerSession(session);

      await tester.pumpWidget(appOver(store, now: now, platform: platform));
      await tester.pumpAndSettle();

      // Sanctuary resume card shows "Continuar — 3º mistério, 4ª Ave".
      expect(find.text('Continuar — 3º mistério, 4ª Ave'), findsOneWidget);

      // Rosary tab shows the exact same resume label.
      await tester.tap(find.text('Rosário'));
      await tester.pumpAndSettle();
      expect(find.text('Continuar — 3º mistério, 4ª Ave'), findsOneWidget);

      // Advance to the last bead and finish -> completion haptic + completion screen + opt-in share.
      for (var i = targetIndex; i < steps.length - 1; i++) {
        session = advanceStep(session, steps.length, now: now);
      }
      persistence.savePrayerSession(session);

      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('ready-to-finish'),
          child: appOver(store, now: now, platform: platform),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar — Encerramento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir o Rosário'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir o Rosário').last);
      await tester.pumpAndSettle();

      expect(platform.completionHapticCount, 1);
      expect(find.text('Intenção privada de teste'), findsOneWidget);
      await tester.ensureVisible(find.text('MISTÉRIOS REZADOS'));
      await tester.pumpAndSettle();
      expect(find.text('MISTÉRIOS REZADOS'), findsOneWidget);
      expect(find.text('Mistérios Dolorosos'), findsOneWidget);

      await tester.ensureVisible(find.text('Compartilhar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compartilhar'));
      await tester.pumpAndSettle();

      // Opt-in share card preview appears without private intentions.
      expect(find.text('Rezei o terço hoje'), findsOneWidget);
      expect(find.text('Suas intenções pessoais nunca entram no cartão.'), findsOneWidget);
      expect(find.text('Intenção privada de teste'), findsNothing);
      await tester.tap(find.text('Compartilhar apenas texto'));
      await tester.pumpAndSettle();

      expect(platform.sharedTexts, hasLength(1));
      expect(platform.sharedTexts.single.text, contains('Mistérios Dolorosos'));
      expect(platform.sharedTexts.single.text, isNot(contains('Intenção privada de teste')));

      await tester.runAsync(() async {
        await tester.tap(find.text('Compartilhar imagem'));
        final deadline = DateTime.now().add(const Duration(seconds: 2));
        while (platform.sharedImages.isEmpty && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
      });
      await tester.pumpAndSettle();
      expect(platform.sharedImages, hasLength(1));
      expect(platform.sharedImages.single.pngBytes.take(4).toList(), [137, 80, 78, 71]);
      expect(platform.sharedImages.single.text, isNot(contains('Intenção privada de teste')));
    });
  });

  group('Item 6: Accessibility pass', () {
    double channelLuminance(double c) =>
        c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

    double relativeLuminance(Color color) {
      final r = channelLuminance(color.r);
      final g = channelLuminance(color.g);
      final b = channelLuminance(color.b);
      return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    }

    double contrastRatio(Color a, Color b) {
      final l1 = relativeLuminance(a);
      final l2 = relativeLuminance(b);
      final lighter = math.max(l1, l2);
      final darker = math.min(l1, l2);
      return (lighter + 0.05) / (darker + 0.05);
    }

    test('6.1 all foreground and season tokens achieve >= 4.5 WCAG AA contrast', () {
      for (final entry in [
        (Brightness.light, ChapelTokens.light),
        (Brightness.dark, ChapelTokens.dark),
      ]) {
        final brightness = entry.$1;
        final tokens = entry.$2;
        final surfaces = <String, Color>{
          'paper': tokens.paper,
          'paperRaised': tokens.paperRaised,
          'paperDeep': tokens.paperDeep,
        };
        final foregrounds = <String, Color>{
          'ink': tokens.ink,
          'mutedInk': tokens.mutedInk,
          'oxblood': tokens.oxblood,
          'brass': tokens.brass,
          'success': tokens.success,
          'danger': tokens.danger,
          for (final season in LiturgicalSeason.values)
            'season:${season.name}': ChapelTokens.seasonAccentFor(season, brightness),
        };

        for (final surface in surfaces.entries) {
          for (final fg in foregrounds.entries) {
            final ratio = contrastRatio(fg.value, surface.value);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason: '${brightness.name} ${fg.key} on ${surface.key} was ${ratio.toStringAsFixed(2)}',
            );
          }
        }
      }
    });

    testWidgets('6.2 TalkBack headers, custom actions, merged cards, and ornament exclusion',
        (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        final now = DateTime.parse('2026-08-25T14:00:00Z');
        final store = onboardedStore(firstName: 'Clara');
        PersistenceService(store: store, now: () => now).saveIntentionsBook(
          addPersonalIntention(
            IntentionsBookState.empty,
            'Pela família',
            id: 'int-1',
            createdAt: '2026-08-25T10:00:00Z',
            isPinned: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storeProvider.overrideWithValue(store),
              clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
              mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(LiturgicalSeason.ordinary),
              localizationsDelegates: [
                ...GlobalMaterialLocalizations.delegates,
                AppLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              home: const SettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final settingsHeaderNode = tester.getSemantics(find.text('PERFIL'));
        expect(settingsHeaderNode.getSemanticsData().flagsCollection.isHeader, isTrue);

        // InfoPage section header & ChapelRuleOrnament exclusion
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storeProvider.overrideWithValue(store),
              clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
              mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(LiturgicalSeason.ordinary),
              localizationsDelegates: [
                ...GlobalMaterialLocalizations.delegates,
                AppLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              home: const AboutPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final infoHeaderNode = tester.getSemantics(find.text('Verdade'));
        expect(infoHeaderNode.getSemanticsData().flagsCollection.isHeader, isTrue);

        // ChapelRuleOrnament is excluded from semantics
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(LiturgicalSeason.ordinary),
            home: const Scaffold(
              body: Column(
                children: [
                  ChapelRuleOrnament(),
                  Text('Visível'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExcludeSemantics), findsWidgets);

        // IntentionsBookSheet custom semantics actions ('Editar', 'Excluir')
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storeProvider.overrideWithValue(store),
              clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
              mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(LiturgicalSeason.ordinary),
              localizationsDelegates: [
                ...GlobalMaterialLocalizations.delegates,
                AppLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => showIntentionsBookSheet(context),
                    child: const Text('Abrir caderno'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abrir caderno'));
        await tester.pumpAndSettle();

        final intentionSemantics =
            tester.getSemantics(find.bySemanticsLabel('Pela família')).getSemanticsData();
        expect(intentionSemantics.customSemanticsActionIds, hasLength(2));

        // PrayerHistorySheet merged completion card
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storeProvider.overrideWithValue(store),
              clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
              mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
            ],
            child: MaterialApp(
              theme: AppTheme.light(LiturgicalSeason.ordinary),
              localizationsDelegates: [
                ...GlobalMaterialLocalizations.delegates,
                AppLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('pt'),
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => showPrayerHistorySheet(
                      context: context,
                      completions: const [
                        PrayerCompletion(
                          id: 'comp-1',
                          localDate: '2026-08-24',
                          completedAt: '2026-08-24T20:00:00Z',
                          timeZone: 'America/Sao_Paulo',
                          devotion: DevotionType.rosario,
                          mysteryType: MysteryType.gloriosos,
                          intentions: ['Pela paz'],
                          reflection: 'Silêncio fecundo',
                        ),
                      ],
                      onStartPrayer: () {},
                    ),
                    child: const Text('Abrir histórico'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abrir histórico'));
        await tester.pumpAndSettle();
        final mergedHistory = find.bySemanticsLabel(RegExp(r'Silêncio fecundo'));
        expect(mergedHistory, findsOneWidget);
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('6.4 200% OS text scale goldens render without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> pumpScaledApp(MemoryStore store) async {
        await tester.pumpWidget(appOver(store));
        await tester.runAsync(() async {
          final element = tester.element(find.byType(EvangelizaeApp));
          await precacheImage(
            const AssetImage('assets/brand/paper_grain.png'),
            element,
          );
        });
        await tester.pumpAndSettle();
      }

      tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
      try {
        await pumpScaledApp(onboardedStore(firstName: 'Clara'));
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EvangelizaeApp), matchesGoldenFile('goldens/sanctuary_200.png'));

        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EvangelizaeApp), matchesGoldenFile('goldens/rosary_200.png'));

        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EvangelizaeApp), matchesGoldenFile('goldens/liturgy_200.png'));

        await tester.tap(find.byType(NavigationDestination).at(3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EvangelizaeApp), matchesGoldenFile('goldens/settings_200.png'));

        await tester.tap(find.byType(NavigationDestination).at(0));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(RosaryPrayerScreen),
          matchesGoldenFile('goldens/prayer_200.png'),
        );
      } finally {
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      }
    });

    testWidgets('6.5 reader comfort scale updates settings label and sanctuary/sheet typography',
        (tester) async {
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final store = onboardedStore(firstName: 'Clara');
      final persistence = PersistenceService(store: store, now: () => now);
      persistence.saveIntentionsBook(
        addPersonalIntention(
          IntentionsBookState.empty,
          'Intenção de conforto',
          id: 'int-1',
          createdAt: '2026-08-25T10:00:00Z',
          isPinned: true,
        ),
      );
      var session = initRosary(
        persistence.loadPrayerSession(),
        mysteryType: MysteryType.dolorosos,
        now: now,
      );
      session = completeRosary(session, now: now);
      session = setReflection(session, 'Silêncio que permanece');
      persistence.savePrayerSession(session);

      await tester.pumpWidget(appOver(store, now: now));
      await tester.pumpAndSettle();

      final defaultGospelSize = tester
          .widget<Text>(find.textContaining('«').first)
          .style
          ?.fontSize;
      expect(defaultGospelSize, closeTo(15.5 * 1.15, 0.01));

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.text('Tamanho do texto de leitura'), findsOneWidget);

      await tester.ensureVisible(find.text('Muito grande'));
      await tester.tap(find.text('Muito grande'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();

      final xlGospelSize = tester
          .widget<Text>(find.textContaining('«').first)
          .style
          ?.fontSize;
      expect(xlGospelSize, closeTo(15.5 * 1.32, 0.01));

      await tester.ensureVisible(find.text('Abrir caderno'));
      await tester.tap(find.text('Abrir caderno'));
      await tester.pumpAndSettle();
      final xlIntentionSize =
          tester.widget<Text>(find.text('Intenção de conforto').last).style?.fontSize;
      expect(xlIntentionSize, closeTo(15.0 * 1.32, 0.01));

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('SEU CAMINHO, EM PARTICULAR'));
      await tester.tap(find.text('SEU CAMINHO, EM PARTICULAR'));
      await tester.pumpAndSettle();
      final xlReflectionSize =
          tester.widget<Text>(find.textContaining('Silêncio que permanece').last).style?.fontSize;
      expect(xlReflectionSize, closeTo(15.5 * 1.32, 0.01));
    });

    testWidgets('6.7 chapelMotion respects AccessibilityFeatures.disableAnimations',
        (tester) async {
      late Duration normalDuration;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              normalDuration = chapelMotion(context, 180);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(normalDuration, const Duration(milliseconds: 180));

      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      try {
        late Duration reducedDuration;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                reducedDuration = chapelMotion(context, 180);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(reducedDuration, Duration.zero);
      } finally {
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
      }
    });
  });

  group('Real-device audit fixes', () {
    testWidgets('night clock never displays morning whisper and rhythm card uses masculine wording',
        (tester) async {
      // 2026-12-15T01:00:00Z == 22:00 in America/Sao_Paulo (night).
      final nightUtc = DateTime.parse('2026-12-15T01:00:00Z');
      final store = onboardedStore();
      await tester.pumpWidget(appOver(store, now: nightUtc));
      await tester.pumpAndSettle();

      expect(find.text('Boa noite.'), findsOneWidget);
      expect(find.text('Recolha o dia em paz antes do descanso.'), findsOneWidget);
      expect(find.text('Seu momento da manhã aguarda você em silêncio.'), findsNothing);
      expect(find.text('Ainda não registrado'), findsOneWidget);
      expect(find.text('Ainda não registrada'), findsNothing);
    });

    testWidgets('Prayer top bar preserves Pausar button on narrow display at 200% text scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
      try {
        final store = onboardedStore(firstName: 'Clara');
        await tester.pumpWidget(appOver(store));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final pauseFinder = find.text('Pausar');
        expect(pauseFinder, findsOneWidget);
        expect(tester.getSize(pauseFinder).width, greaterThan(20));
      } finally {
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      }
    });
  });

  group('Sprint 2 Item 7: Micro-interactions', () {
    testWidgets('7.1 & 7.5 ChapelPressable scales to 0.98 over 120ms and 0ms under reduce-motion',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(LiturgicalSeason.ordinary),
          home: Scaffold(
            body: Center(
              child: ChapelPressable(
                padding: const EdgeInsets.all(20),
                onTap: () => tapped = true,
                child: const Text('Card tátil'),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(tester.getCenter(find.text('Card tátil')));
      await tester.pump();
      final pressedScale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(pressedScale.scale, 0.98);
      expect(pressedScale.duration, const Duration(milliseconds: 120));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tapped, isTrue);

      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      try {
        await tester.pump();
        final reducedScale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
        expect(reducedScale.duration, Duration.zero);
      } finally {
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
      }
    });

    testWidgets('7.3 IntentionsBookSheet shows Desfazer on add/delete and triggers haptics on add',
        (tester) async {
      final platform = FakeMobileUxPlatform();
      final store = onboardedStore(firstName: 'Clara');
      await tester.pumpWidget(appOver(store, platform: platform));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Abrir caderno'));
      await tester.tap(find.text('Abrir caderno'));
      await tester.pumpAndSettle();

      // Empty composer emits no haptic or snackbar.
      await tester.tap(find.text('Adicionar ao caderno'));
      await tester.pumpAndSettle();
      expect(platform.beadTickCount, 0);

      await tester.enterText(find.byType(TextField).last, 'Pela paz mundial');
      await tester.tap(find.text('Adicionar ao caderno'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(platform.beadTickCount, 1);
      expect(find.text('Intenção guardada no caderno.'), findsOneWidget);
      expect(find.text('Pela paz mundial'), findsWidgets);

      // Undo add removes the intention.
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.text('Pela paz mundial'), findsNothing);

      // Re-add then delete, then Undo restores it.
      await tester.enterText(find.byType(TextField).last, 'Pelos idosos');
      await tester.tap(find.text('Adicionar ao caderno'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remover intenção'));
      await tester.pumpAndSettle();
      expect(find.text('Intenção removida do caderno.'), findsOneWidget);
      expect(find.text('Pelos idosos'), findsNothing);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.text('Pelos idosos'), findsWidgets);
    });

    testWidgets('7.4 LiturgyPage RefreshIndicator uses brass accent token', (tester) async {
      await tester.pumpWidget(appOver(onboardedStore()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();

      final indicator = tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
      expect(indicator.color, ChapelTokens.light.brass);
    });
  });

  group('Sprint 2 Item 8: Haptics policy', () {
    testWidgets('8.2 Settings shows simplified hint and 8.3 onboarding steps emit beadTick',
        (tester) async {
      final platform = FakeMobileUxPlatform();
      await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.text('Vibrações suaves ao rezar'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(MemoryStore()),
            clockProvider.overrideWithValue(() => DateTime.parse('2026-08-25T14:00:00Z')),
            mobileUxPlatformProvider.overrideWithValue(platform),
          ],
          child: MaterialApp(
            theme: AppTheme.light(LiturgicalSeason.ordinary),
            localizationsDelegates: [
              ...GlobalMaterialLocalizations.delegates,
              AppLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('pt'),
            home: const OnboardingPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(platform.beadTickCount, 1);
    });
  });

  group('Sprint 2 Item 9: Sanctuary home glanceability', () {
    testWidgets('9.1 completed-today hero invites Gospel read with single primary CTA and 9.2 shows celebration',
        (tester) async {
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final store = onboardedStore(firstName: 'Clara');
      final persistence = PersistenceService(store: store, now: () => now);
      var session = initRosary(persistence.loadPrayerSession(), now: now);
      session = completeRosary(session, now: now);
      persistence.savePrayerSession(session);

      await tester.pumpWidget(appOver(store, now: now));
      await tester.pumpAndSettle();

      // 9.2 Liturgical celebration shown inside hero card (and Liturgy preview card).
      expect(find.textContaining('21ª Semana do Tempo Comum'), findsWidgets);

      // 9.1 Completed-today state.
      expect(find.text('Você rezou hoje'), findsOneWidget);
      expect(find.text('Rezar outro terço'), findsOneWidget);
      expect(find.text('Ler completo'), findsOneWidget);
      expect(find.byType(ChapelPrimaryButton), findsOneWidget);

      // Primary button opens Liturgy tab.
      await tester.tap(find.text('Ler o Evangelho de hoje'));
      await tester.pumpAndSettle();
      expect(find.text('A Palavra de hoje'), findsOneWidget);
    });

    testWidgets('9.4 RosaryPage keeps single ChapelPrimaryButton when a session is in progress',
        (tester) async {
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final store = onboardedStore(firstName: 'Clara');
      final persistence = PersistenceService(store: store, now: () => now);
      var session = initRosary(persistence.loadPrayerSession(), now: now);
      session = advanceStep(session, 73, now: now);
      persistence.savePrayerSession(session);

      await tester.pumpWidget(appOver(store, now: now));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rosário'));
      await tester.pumpAndSettle();

      expect(find.byType(ChapelPrimaryButton), findsOneWidget);
      expect(find.text('Rezar os mistérios de hoje'), findsOneWidget);
    });

    testWidgets('9.5 broken streak shows gentle welcome back with zero guilt wording',
        (tester) async {
      final threeDaysAgo = DateTime.parse('2026-08-22T14:00:00Z');
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final store = onboardedStore(firstName: 'Clara');
      final persistence = PersistenceService(store: store, now: () => threeDaysAgo);
      var session = initRosary(persistence.loadPrayerSession(), now: threeDaysAgo);
      session = completeRosary(session, now: threeDaysAgo);
      persistence.savePrayerSession(session);

      await tester.pumpWidget(appOver(store, now: now));
      await tester.pumpAndSettle();

      expect(find.text('Que bom te ver de volta.'), findsOneWidget);
      expect(find.textContaining('perdeu'), findsNothing);
      expect(find.textContaining('quebrou'), findsNothing);
    });
  });

  group('Sprint 2 Item 10 & 11: Share cards & pt-BR copy cleanup', () {
    testWidgets('10.1-10.4 Liturgy Gospel share card renders PNG with wordmark', (tester) async {
      final platform = FakeMobileUxPlatform();
      await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Liturgia'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Compartilhar Evangelho'));
      await tester.tap(find.byTooltip('Compartilhar Evangelho'));
      await tester.pumpAndSettle();

      expect(find.text('EVANGELHO DE HOJE'), findsOneWidget);
      expect(find.text('Evangelizae'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.text('Compartilhar imagem'));
        final deadline = DateTime.now().add(const Duration(seconds: 2));
        while (platform.sharedImages.isEmpty && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
      });
      await tester.pumpAndSettle();

      expect(platform.sharedImages, hasLength(1));
      expect(platform.sharedImages.single.filename, 'evangelizae-evangelho.png');
      expect(platform.sharedImages.single.pngBytes.take(4).toList(), [137, 80, 78, 71]);
    });

    test('11.3 app_pt.arb contains zero web leftover terms', () {
      final content = File('lib/l10n/app_pt.arb').readAsStringSync().toLowerCase();
      expect(content.contains('navegador'), isFalse);
      expect(content.contains('download'), isFalse);
      expect(content.contains('página'), isFalse);
      expect(content.contains('cookie'), isFalse);
    });
  });

  group('Sprint 3 Chunk 1: Feedback, Settings cleanup & Notification UX', () {
    testWidgets('12.1-12.2 FeedbackSheet shows topics and lets user toggle device diagnostics',
        (tester) async {
      final platform = FakeMobileUxPlatform()..appVersion = '1.2.3+45';
      await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
        find.text('Enviar feedback do beta'),
        200,
        scrollable: scrollable,
      );
      await tester.tap(find.text('Enviar feedback do beta'));
      await tester.pumpAndSettle();

      expect(find.text('Sugestão'), findsOneWidget);
      expect(find.text('Revisão de texto'), findsOneWidget);
      expect(find.text('Problema técnico'), findsOneWidget);
      expect(
        find.text('Versão 1.2.3+45 · Android 15 (API 35) · Samsung Galaxy A55'),
        findsOneWidget,
      );

      // Submit with diagnostics checked (default).
      await tester.enterText(
        find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
        'Adorei a leitura.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar no aplicativo do sistema'));
      await tester.pumpAndSettle();
      expect(platform.lastFeedback, isNotNull);
      expect(platform.lastFeedback!.body, contains('1.2.3+45'));
      expect(platform.lastFeedback!.body, contains('Samsung Galaxy A55'));

      // Re-open and uncheck diagnostics before sending.
      platform.lastFeedback = null;
      await tester.tap(find.text('Enviar feedback do beta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Incluir dados técnicos do aparelho'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
        'Sugestão simples.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar no aplicativo do sistema'));
      await tester.pumpAndSettle();
      expect(platform.lastFeedback!.body, 'Sugestão simples.');
      expect(platform.lastFeedback!.body, isNot(contains('Samsung Galaxy A55')));
    });

    testWidgets('12.4 Completion screen shows "Como foi?" once a week and records prompt date',
        (tester) async {
      final now = DateTime.parse('2026-08-25T15:00:00Z');
      final store = onboardedStore();
      final persistence = PersistenceService(store: store, now: () => now);
      var session = initRosary(persistence.loadPrayerSession(), now: now);
      session = completeRosary(session, now: now);
      persistence.savePrayerSession(session);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => now),
            mobileUxPlatformProvider.overrideWithValue(FakeMobileUxPlatform()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(LiturgicalSeason.ordinary),
            localizationsDelegates: [
              ...GlobalMaterialLocalizations.delegates,
              AppLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('pt'),
            home: const RosaryPrayerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Como foi?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Como foi?'));
      await tester.pumpAndSettle();

      expect(find.text('Enviar feedback'), findsOneWidget);
      expect(persistence.loadMobileUx().lastFeedbackPromptDate, '2026-08-25');

      // Dismiss sheet; weekly cap now hides "Como foi?" on completion screen.
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      expect(find.text('Como foi?'), findsNothing);
    });

    testWidgets('13.1-13.4 Settings has 5 sections, version footer, >=56dp tiles, and requires typing APAGAR',
        (tester) async {
      final store = onboardedStore(firstName: 'Clara');
      final platform = FakeMobileUxPlatform()..appVersion = '2.1.0+12';
      await tester.pumpWidget(appOver(store, platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();

      final scrollable = find
          .descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable))
          .first;

      for (final header in ['PERFIL', 'ORAÇÃO', 'APARÊNCIA', 'DADOS', 'SOBRE']) {
        await tester.scrollUntilVisible(find.text(header), 250, scrollable: scrollable);
        expect(find.text(header), findsOneWidget);
      }
      await tester.scrollUntilVisible(find.text('Versão 2.1.0+12'), 250, scrollable: scrollable);
      expect(find.text('Versão 2.1.0+12'), findsOneWidget);

      // Verify ListTile / SwitchListTile rows meet >= 56dp height.
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile))) {
        final box = tester.renderObject<RenderBox>(find.byWidget(tile));
        expect(box.size.height, greaterThanOrEqualTo(56));
      }

      // Two-step erase requires typing APAGAR before enabling "Apagar tudo".
      await tester.scrollUntilVisible(
        find.text('Apagar todos os dados locais'),
        -250,
        scrollable: scrollable,
      );
      await tester.tap(find.text('Apagar todos os dados locais'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Serão removidos deste aparelho'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      final confirmBtnFinder = find.widgetWithText(FilledButton, 'Apagar tudo');
      expect(tester.widget<FilledButton>(confirmBtnFinder).onPressed, isNull);

      await tester.enterText(
        find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
        'apagar',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirmBtnFinder).onPressed, isNotNull);

      await tester.tap(confirmBtnFinder);
      await tester.pumpAndSettle();
      expect(PersistenceService(store: store).loadPreferences().firstName, isEmpty);
    });

    testWidgets('16.1 & 16.3 Notification pre-prompt allows declining and denied permission shows inline recovery',
        (tester) async {
      final platform = FakeMobileUxPlatform(permissionGranted: false);
      await tester.pumpWidget(appOver(onboardedStore(), platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lembrete diário por notificação'));
      await tester.pumpAndSettle();

      // Declining pre-prompt does not show denied state or schedule.
      await tester.tap(find.text('Lembrete diário por notificação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agora não'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir configurações de notificação'), findsNothing);
      expect(platform.lastScheduledReminder, isNull);

      // Accepting pre-prompt when OS denies triggers inline recovery banner + settings intent.
      await tester.tap(find.text('Lembrete diário por notificação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Permitir lembrete'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir configurações de notificação'), findsOneWidget);

      await tester.ensureVisible(find.text('Abrir configurações de notificação'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir configurações de notificação'));
      await tester.pumpAndSettle();
      expect(platform.openedNotificationSettingsCount, 1);
    });
  });

  group('Sprint 3 Chunk 2: Visual QA & Performance', () {
    testWidgets('14.5 Main screens render cleanly in light and dark mode (goldens)',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in ['light', 'dark']) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pumpWidget(appOver(onboardedStore(firstName: 'Clara', theme: mode)));
        await tester.runAsync(() async {
          final element = tester.element(find.byType(EvangelizaeApp));
          await precacheImage(
            const AssetImage('assets/brand/paper_grain.png'),
            element,
          );
        });
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(EvangelizaeApp),
          matchesGoldenFile('goldens/sanctuary_$mode.png'),
        );

        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(EvangelizaeApp),
          matchesGoldenFile('goldens/rosary_$mode.png'),
        );

        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(EvangelizaeApp),
          matchesGoldenFile('goldens/liturgy_$mode.png'),
        );

        await tester.tap(find.byType(NavigationDestination).at(3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(EvangelizaeApp),
          matchesGoldenFile('goldens/settings_$mode.png'),
        );
      }
    });

    testWidgets('15.1 PaperGrainOverlay isolates static grain texture in its own RepaintBoundary',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(LiturgicalSeason.ordinary),
          home: const PaperGrainOverlay(
            child: Scaffold(body: Center(child: Text('Capela'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final grainBoundary = find.descendant(
        of: find.byType(PaperGrainOverlay),
        matching: find.ancestor(
          of: find.byType(Image),
          matching: find.byType(RepaintBoundary),
        ),
      );
      expect(grainBoundary, findsOneWidget);
    });

    testWidgets('15.3 Prayer screen advances beads smoothly with haptics and animation enabled',
        (tester) async {
      final platform = FakeMobileUxPlatform();
      final store = onboardedStore(firstName: 'Clara');
      final now = DateTime.parse('2026-08-25T14:00:00Z');
      final persistence = PersistenceService(store: store, now: () => now);
      persistence.saveMobileUx(
        MobileUxPreferences.initial.copyWith(hapticsEnabled: true),
      );

      await tester.pumpWidget(appOver(store, now: now, platform: platform));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rezar o terço de hoje'));
      await tester.pumpAndSettle();
      expect(find.text('Passo 1 de 73'), findsOneWidget);

      // Advance 12 beads at 60fps frame budget intervals (16ms steps).
      for (var i = 0; i < 12; i++) {
        final nextBtn = find.text('Iniciar a década').evaluate().isNotEmpty
            ? find.text('Iniciar a década')
            : find.byTooltip('Próxima oração');
        await tester.tap(nextBtn);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Passo 13 de 73'), findsOneWidget);
      expect(platform.beadTickCount + platform.featherTickCount, greaterThanOrEqualTo(12));
    });
  });
}
