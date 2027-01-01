import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/chapel_tokens.dart';
import '../shared/chapel_page_scaffold.dart';

enum _PrayerLanguage { pt, la, en }

class _LibraryPrayer {
  const _LibraryPrayer({
    required this.title,
    required this.usage,
    required this.pt,
    this.en,
    this.la,
  });

  final String title;
  final String usage;
  final String pt;
  final String? en;
  final String? la;

  String? textFor(_PrayerLanguage lang) => switch (lang) {
        _PrayerLanguage.pt => pt,
        _PrayerLanguage.en => en,
        _PrayerLanguage.la => la,
      };
}

/// Builds the library from the canonical Portuguese/English texts paired with
/// the complete Latin texts (`CompleteLatinPrayers`), so every prayer has full
/// parity across languages.
List<_LibraryPrayer> _buildLibrary() {
  final steps = buildDevotionSequence(
    DevotionType.rosario,
    mysteryType: MysteryType.gozosos,
  );
  RosaryStep step(String id) => steps.firstWhere((s) => s.id == id);

  _LibraryPrayer fromStep(String id, String title, String usage, String latin) {
    final s = step(id);
    return _LibraryPrayer(
      title: title,
      usage: usage,
      pt: s.prayerTextPt,
      en: s.prayerTextEn,
      la: latin,
    );
  }

  return [
    fromStep(
      'intro-cross',
      'Sinal da Cruz',
      'Início do Terço, no crucifixo.',
      CompleteLatinPrayers.signOfCrossShortLa,
    ),
    const _LibraryPrayer(
      title: 'Oferecimento do Terço',
      usage: 'Logo após o Sinal da Cruz, antes das contas do Terço.',
      pt: RosaryPrayers.rosaryOfferingPt,
    ),
    fromStep(
      'intro-creed',
      'Credo dos Apóstolos',
      'Rezado no crucifixo, no começo do Terço.',
      CompleteLatinPrayers.creedLa,
    ),
    const _LibraryPrayer(
      title: 'Pai Nosso',
      usage: 'Uma vez antes de cada dezena, na conta maior.',
      pt: RosaryPrayers.ourFatherPt,
      en: RosaryPrayers.ourFatherEn,
      la: CompleteLatinPrayers.ourFatherLa,
    ),
    const _LibraryPrayer(
      title: 'Ave Maria',
      usage: 'Dez vezes em cada dezena, nas contas menores.',
      pt: RosaryPrayers.hailMaryPt,
      en: RosaryPrayers.hailMaryEn,
      la: CompleteLatinPrayers.hailMaryLa,
    ),
    fromStep(
      'intro-glory',
      'Glória e Oração de Fátima',
      'Ao final de cada dezena.',
      CompleteLatinPrayers.gloryFatimaLa,
    ),
    const _LibraryPrayer(
      title: 'Agradecimento (Infinitas Graças)',
      usage: 'Ao final dos cinco mistérios, antes da Salve-Rainha.',
      pt: RosaryPrayers.rosaryThanksgivingPt,
    ),
    fromStep(
      'closing-salve-regina',
      'Salve-Rainha',
      'Encerramento do Terço.',
      CompleteLatinPrayers.salveReginaFullLa,
    ),
    const _LibraryPrayer(
      title: 'Oração Final (Oremos)',
      usage: 'Opcional, após a Salve Rainha.',
      pt: CompleteLatinPrayers.closingOremusPt,
      en: CompleteLatinPrayers.closingOremusEn,
      la: CompleteLatinPrayers.closingOremusLa,
    ),
    const _LibraryPrayer(
      title: 'À Vossa Proteção (Sub Tuum Praesidium)',
      usage: 'Antiga oração mariana de encerramento.',
      pt: CompleteLatinPrayers.subTuumPt,
      en: CompleteLatinPrayers.subTuumEn,
      la: CompleteLatinPrayers.subTuumLa,
    ),
  ];
}

/// Opens the reading-only prayer library (no session is started).
Future<void> showRosaryPrayerLibrarySheet(BuildContext context) {
  return showChapelSheet<void>(
    context: context,
    eyebrow: 'Rosário',
    title: 'Orações do Rosário',
    initialChildSize: 0.90,
    minChildSize: 0.50,
    scrollableBuilder: (context, controller) =>
        RosaryPrayerLibrary(controller: controller),
  );
}

/// The prayers of the Rosary with a language switch. Scrolls on its own when
/// given a [controller] (inside a sheet); otherwise lays out inline.
class RosaryPrayerLibrary extends StatefulWidget {
  const RosaryPrayerLibrary({super.key, this.controller});

  final ScrollController? controller;

  @override
  State<RosaryPrayerLibrary> createState() => _RosaryPrayerLibraryState();
}

class _RosaryPrayerLibraryState extends State<RosaryPrayerLibrary> {
  late final List<_LibraryPrayer> _prayers = _buildLibrary();
  _PrayerLanguage _language = _PrayerLanguage.pt;
  int? _expanded = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    final children = <Widget>[
        Text(
          'Leia as orações com calma, sem iniciar uma sessão.',
          style: textTheme.bodyLarge?.copyWith(color: tokens.mutedInk),
        ),
        const SizedBox(height: 16),
        SegmentedButton<_PrayerLanguage>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: _PrayerLanguage.pt, label: Text('Português')),
            ButtonSegment(value: _PrayerLanguage.la, label: Text('Latim')),
            ButtonSegment(value: _PrayerLanguage.en, label: Text('English')),
          ],
          selected: {_language},
          onSelectionChanged: (s) => setState(() => _language = s.first),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _prayers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PrayerTile(
              prayer: _prayers[i],
              language: _language,
              expanded: _expanded == i,
              onToggle: () => setState(() => _expanded = _expanded == i ? null : i),
            ),
          ),
    ];

    if (widget.controller == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    }
    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: children,
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.prayer,
    required this.language,
    required this.expanded,
    required this.onToggle,
  });

  final _LibraryPrayer prayer;
  final _PrayerLanguage language;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = ChapelTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final text = prayer.textFor(language);

    return ChapelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: prayer.title,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(prayer.title, style: textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          prayer.usage,
                          style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: tokens.mutedInk,
                  ),
                ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      text ?? 'Texto não disponível neste idioma.',
                      style: textTheme.bodyLarge?.copyWith(
                        fontFamily: 'Source Serif 4',
                        height: 1.55,
                        color: text == null ? tokens.mutedInk : null,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
