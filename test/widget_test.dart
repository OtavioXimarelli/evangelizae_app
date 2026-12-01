import 'package:evangelizae_app/main.dart';
import 'package:evangelizae_app/theme/chapel_tokens.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Production main() initializes the bundled IANA database before runApp;
  // widget tests enter through the widget, so they must do the same.
  setUpAll(initTimeZoneDatabase);
  testWidgets('app shell lands on the sanctuary and switches tabs', (tester) async {
    await tester.pumpWidget(const EvangelizaeApp());
    await tester.pumpAndSettle();

    // Sanctuary is home: the greeting is present, marketing is not.
    expect(find.text('Iniciar o Rosário'), findsOneWidget);
    expect(find.text('Início'), findsWidgets);

    // The begin action leads to the Rosary tab.
    await tester.tap(find.text('Iniciar o Rosário'));
    await tester.pumpAndSettle();
    expect(find.text('Terço de São José'), findsOneWidget);

    await tester.tap(find.text('Liturgia'));
    await tester.pumpAndSettle();
    expect(find.text('A Palavra de hoje'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Seu espaço, do seu jeito.'), findsOneWidget);
  });

  testWidgets('chapel tokens are wired into the theme', (tester) async {
    await tester.pumpWidget(const EvangelizaeApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(NavigationBar));
    final tokens = Theme.of(context).extension<ChapelTokens>()!;
    expect(tokens.paper, const Color(0xFFF3ECDF));
    expect(tokens.oxblood, const Color(0xFF812638));
    expect(tokens.chapel, const Color(0xFF1D2927));
  });
}
