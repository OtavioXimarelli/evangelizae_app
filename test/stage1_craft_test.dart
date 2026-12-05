import 'package:evangelizae_app/features/shared/chapel_page_scaffold.dart';
import 'package:evangelizae_app/theme/app_theme.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _themed(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.dark(LiturgicalSeason.ordinary)
      : AppTheme.light(LiturgicalSeason.ordinary);
  return MaterialApp(
    theme: theme,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: PaperGrainOverlay(child: inner ?? const SizedBox.shrink()),
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('ChapelPrimaryButton keeps light oxblood in dark mode and collapses 5dp on press',
      (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _themed(
        ChapelPrimaryButton(label: 'Iniciar o Rosário', onPressed: () => tapped++),
        brightness: Brightness.dark,
      ),
    );

    Finder containerFinder() => find.descendant(
          of: find.byType(ChapelPrimaryButton),
          matching: find.byType(AnimatedContainer),
        );

    final resting = tester.widget<AnimatedContainer>(containerFinder());
    final restingDecoration = resting.decoration! as ShapeDecoration;
    expect(restingDecoration.color, const Color(0xFF812638));
    expect(restingDecoration.shadows, hasLength(1));
    expect(restingDecoration.shadows!.single.offset, const Offset(0, 5));

    // Press down: physical ledge collapses and button translates 5dp down.
    final gesture = await tester.startGesture(tester.getCenter(find.byType(ChapelPrimaryButton)));
    await tester.pump(const Duration(milliseconds: 150));

    final pressed = tester.widget<AnimatedContainer>(containerFinder());
    final pressedDecoration = pressed.decoration! as ShapeDecoration;
    expect(pressedDecoration.shadows, isEmpty);
    expect(pressed.transform?.getTranslation().y, 5.0);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });

  testWidgets('ChapelOptionGroup stacks cleanly at 320px width and 1.6x text scale without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var current = ReaderScale.large;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _themed(
          Padding(
            padding: const EdgeInsets.all(16),
            child: ChapelOptionGroup<ReaderScale>(
              options: const [
                ChapelOption(value: ReaderScale.normal, label: 'Normal'),
                ChapelOption(value: ReaderScale.large, label: 'Grande'),
                ChapelOption(value: ReaderScale.xl, label: 'Muito grande'),
              ],
              selected: current,
              onSelected: (next) => setState(() => current = next),
            ),
          ),
          textScale: 1.6,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Muito grande'));
    await tester.pumpAndSettle();
    expect(current, ReaderScale.xl);
  });

  testWidgets('EvangelizaeMark and ChapelRuleOrnament render cleanly', (tester) async {
    await tester.pumpWidget(
      _themed(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EvangelizaeMark(size: 64, semanticLabel: 'Evangelizae — início'),
            SizedBox(height: 16),
            ChapelRuleOrnament(),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Evangelizae — início'), findsOneWidget);
    expect(find.text('✣'), findsOneWidget);
  });
}
