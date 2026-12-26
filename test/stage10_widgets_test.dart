import 'package:evangelizae_app/features/settings/widgets/widget_palette_preview.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show FakeMobileUxPlatform, appOver, onboardedStore;

void main() {
  setUpAll(initTimeZoneDatabase);

  testWidgets('Settings displays live widget preview and updates when palette changes',
      (tester) async {
    final store = onboardedStore(firstName: 'Clara');
    final platform = FakeMobileUxPlatform();
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    final preview = find.byType(WidgetPalettePreview);
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);

    await tester.ensureVisible(find.text('Papel Marfim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papel Marfim'));
    await tester.pumpAndSettle();
    expect(PersistenceService(store: store).loadMobileUx().widgetPalette, WidgetPalette.warmPaper);

    await tester.ensureVisible(find.text('Automático'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Automático'));
    await tester.pumpAndSettle();
    expect(PersistenceService(store: store).loadMobileUx().widgetPalette, WidgetPalette.systemAuto);
  });

  testWidgets('Settings offers 5-widget pin sheet when platform supports pinning',
      (tester) async {
    final store = onboardedStore(firstName: 'Clara');
    final platform = FakeMobileUxPlatform()..canPinWidgetsSupported = true;
    await tester.pumpWidget(appOver(store, platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();

    final pinBtn = find.text('Adicionar widget à tela inicial');
    await tester.ensureVisible(pinBtn);
    await tester.pumpAndSettle();
    await tester.tap(pinBtn);
    await tester.pumpAndSettle();

    expect(find.text('Capela Diária'), findsOneWidget);
    expect(find.text('Terço Rápido'), findsOneWidget);
    expect(find.text('Mistério & Tempo Litúrgico'), findsOneWidget);
    expect(find.text('Evangelho do Dia'), findsOneWidget);
    expect(find.text('Ritmo Silencioso & Intenção'), findsOneWidget);

    await tester.tap(find.text('Terço Rápido'));
    await tester.pumpAndSettle();
    expect(platform.pinnedWidgetKinds, ['terco_rapido']);
  });
}
