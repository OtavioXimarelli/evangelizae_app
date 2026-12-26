import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_test.dart' show appOver, onboardedStore;

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('6.3 tap target and text contrast guidelines pass across light and dark screens',
      (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final theme = brightness == Brightness.dark ? 'dark' : 'light';
        final store = onboardedStore(firstName: 'Clara', theme: theme);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.pumpWidget(appOver(store));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Verify the "Como rezar" segmented tab and prayer library contrast too.
        await tester.tap(find.text('Como rezar'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.byType(NavigationDestination).at(3));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.byType(NavigationDestination).at(0));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rezar o terço de hoje'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // Advance once to activate dimmed top chrome and verify contrast stays >= AA.
        await tester.tap(find.byTooltip('Próxima oração'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    } finally {
      semanticsHandle.dispose();
    }
  });
}
