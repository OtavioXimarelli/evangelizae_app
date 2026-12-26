import 'dart:convert';

import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(initTimeZoneDatabase);

  test('all 20 mysteries have complete Nova Vulgata scripture and clauses', () {
    for (final mystery in MysteryType.values) {
      final list = mysteryEnrichments[mystery];
      expect(list, isNotNull);
      expect(list!.length, 5);
      for (final item in list) {
        expect(item.titleLa.trim(), isNotEmpty);
        expect(item.scriptureLa.trim(), isNotEmpty);
        expect(item.fruitLa.trim(), isNotEmpty);
        expect(item.clausePt, startsWith(', '));
        expect(item.clauseLa, startsWith(', '));
      }
    }
  });

  test('completeLatinForStep provides complete Latin for all 73 canonical steps', () {
    for (final mystery in MysteryType.values) {
      final steps = buildDevotionSequence(
        DevotionType.rosario,
        mysteryType: mystery,
      );
      expect(steps.length, 73);
      for (final step in steps) {
        final latin = completeLatinForStep(step, mysteryType: mystery);
        expect(latin, isNotNull, reason: '${mystery.name} step ${step.id}');
        expect(latin!.titleLa.trim(), isNotEmpty);
        expect(latin.bodyLa.trim(), isNotEmpty);
      }

      // Sign of the Cross includes complete Offering in Latin.
      final cross = completeLatinForStep(steps.first, mysteryType: mystery)!;
      expect(cross.bodyLa, contains('Oblatio:'));
      expect(cross.bodyLa, contains('Immaculatum Cor Mariae'));

      // Glory Be includes complete Fatima Prayer in Latin.
      final glory = completeLatinForStep(steps[6], mysteryType: mystery)!;
      expect(glory.bodyLa, contains('Oratio Fatimensis:'));
      expect(glory.bodyLa, contains('O mi Iesu'));

      // Salve Regina includes full Versicle & Response.
      final salve = completeLatinForStep(steps.last, mysteryType: mystery)!;
      expect(salve.bodyLa, contains('V. Ora pro nobis'));
      expect(salve.bodyLa, contains('R. Ut digni efficiamur'));
    }
  });

  test('buildEnrichedDevotionSequence leaves default unchanged and enriches when enabled', () {
    final canonical = buildDevotionSequence(
      DevotionType.rosario,
      mysteryType: MysteryType.dolorosos,
    );
    final unchanged = buildEnrichedDevotionSequence(
      DevotionType.rosario,
      mysteryType: MysteryType.dolorosos,
    );
    expect(unchanged.length, canonical.length);
    expect(unchanged[9].prayerTextPt, canonical[9].prayerTextPt);

    final withClauses = buildEnrichedDevotionSequence(
      DevotionType.rosario,
      mysteryType: MysteryType.dolorosos,
      includeHailMaryClauses: true,
    );
    expect(withClauses.length, 73);
    expect(
      withClauses[9].prayerTextPt,
      contains('Jesus, que por nós suou sangue no Horto.'),
    );
    expect(
      withClauses[9].latinText,
      contains('Iesus, qui pro nobis sanguinem sudavit.'),
    );

    final withLitany = buildEnrichedDevotionSequence(
      DevotionType.rosario,
      mysteryType: MysteryType.dolorosos,
      includeClosingLitany: true,
    );
    expect(withLitany.length, 76);
    expect(withLitany[73].id, 'closing-oremus');
    expect(withLitany[74].id, 'closing-sub-tuum');
    expect(withLitany[75].id, 'closing-litany-loreto');
    expect(withLitany.last.stepNumber, 76);
    expect(withLitany.last.totalSteps, 76);
    expect(
      completeLatinForStep(withLitany[75], mysteryType: MysteryType.dolorosos)!.bodyLa,
      contains('Regina sacratissimi Rosarii'),
    );
  });

  test('intentionForDecade pairs intentions cleanly and cycles when fewer than 5', () {
    expect(intentionForDecade(const [], 1), isNull);
    expect(intentionForDecade(const ['A', 'B'], null), isNull);
    expect(intentionForDecade(const ['A', 'B'], 1), 'A');
    expect(intentionForDecade(const ['A', 'B'], 2), 'B');
    expect(intentionForDecade(const ['A', 'B'], 3), 'A');
  });

  test('MobileUxPreferences migrates from v6 to v7 and round-trips new prayer options', () {
    final store = MemoryStore();
    store.setItem(
      StorageKeys.mobileUx,
      jsonEncode({
        'state': {
          'hapticsEnabled': true,
          'osReminderEnabled': false,
          'focusPromptDismissed': false,
          'familiarity': 'regular',
          'preferredDevotion': 'rosario',
          'widgetPalette': 'chapelGreen',
          'personalizePromptDismissed': false,
          'prayerTapHintSeen': true,
          'lastFeedbackPromptDate': null,
        },
        'version': 6,
      }),
    );

    final migrated = PersistenceService(store: store).loadMobileUx();
    expect(migrated.prayerDisplayMode, PrayerDisplayMode.guided);
    expect(migrated.prayerLanguageMode, PrayerLanguageMode.pt);
    expect(migrated.hailMaryClausesEnabled, isFalse);
    expect(migrated.includeClosingLitany, isFalse);
    expect(migrated.mysterySilenceCueEnabled, isFalse);

    PersistenceService(store: store).saveMobileUx(
      migrated.copyWith(
        prayerDisplayMode: PrayerDisplayMode.contemplative,
        prayerLanguageMode: PrayerLanguageMode.both,
        hailMaryClausesEnabled: true,
        includeClosingLitany: true,
        mysterySilenceCueEnabled: true,
      ),
    );

    final reloaded = PersistenceService(store: store).loadMobileUx();
    expect(reloaded.prayerDisplayMode, PrayerDisplayMode.contemplative);
    expect(reloaded.prayerLanguageMode, PrayerLanguageMode.both);
    expect(reloaded.hailMaryClausesEnabled, isTrue);
    expect(reloaded.includeClosingLitany, isTrue);
    expect(reloaded.mysterySilenceCueEnabled, isTrue);
  });
}
