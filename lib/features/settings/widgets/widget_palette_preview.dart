import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../state/providers.dart';
import '../../shared/chapel_page_scaffold.dart';

/// Metadata for all 5 home-screen widgets offered in the Android pin sheet.
class _WidgetCatalogItem {
  const _WidgetCatalogItem({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String kind;
  final String title;
  final String subtitle;
  final IconData icon;
}

const _widgetCatalog = <_WidgetCatalogItem>[
  _WidgetCatalogItem(
    kind: 'capela_diaria',
    title: 'Capela Diária',
    subtitle: 'Saudação ao vivo, progresso da oração e atalhos rápidos.',
    icon: Icons.home_outlined,
  ),
  _WidgetCatalogItem(
    kind: 'terco_rapido',
    title: 'Terço Rápido',
    subtitle: 'Dezena visual com as contas do Rosário e atalho direto.',
    icon: Icons.blur_circular_outlined,
  ),
  _WidgetCatalogItem(
    kind: 'misterio_dia',
    title: 'Mistério & Tempo Litúrgico',
    subtitle: 'Cor litúrgica, mistério de hoje e as 5 dezenas.',
    icon: Icons.auto_awesome_outlined,
  ),
  _WidgetCatalogItem(
    kind: 'evangelho_dia',
    title: 'Evangelho do Dia',
    subtitle: 'Celebração, referência, trecho do Evangelho e Salmo.',
    icon: Icons.menu_book_outlined,
  ),
  _WidgetCatalogItem(
    kind: 'ritmo_intencao',
    title: 'Ritmo Silencioso & Intenção',
    subtitle: 'Marcação dos últimos 7 dias e intenção fixada.',
    icon: Icons.favorite_border,
  ),
];

/// Live miniature preview of how the home-screen widgets render under the
/// user's selected [WidgetPalette], showing today's real Mystery and theme.
class WidgetPalettePreview extends ConsumerWidget {
  const WidgetPalettePreview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = ref.watch(mobileUxProvider.select((ux) => ux.widgetPalette));
    final isSystemDark = Theme.of(context).brightness == Brightness.dark;
    final now = ref.watch(clockProvider)();
    final dayContext = getDayContext(now);
    final session = ref.watch(prayerSessionProvider);
    final hasInProgress = session.sessionStartedAt != null && !session.isCompleted;

    final useLight = palette == WidgetPalette.warmPaper ||
        (palette == WidgetPalette.systemAuto && !isSystemDark);

    final topColor = useLight
        ? const Color(0xFFFAF5EA)
        : (palette == WidgetPalette.systemAuto
            ? const Color(0xFF1B1D19)
            : (isSystemDark ? const Color(0xFF131A18) : const Color(0xFF1E2B28)));
    final bottomColor = useLight
        ? const Color(0xFFEFE6D6)
        : (palette == WidgetPalette.systemAuto
            ? const Color(0xFF121411)
            : (isSystemDark ? const Color(0xFF0B0F0E) : const Color(0xFF141E1C)));
    final ink = useLight ? const Color(0xFF211C18) : const Color(0xFFF6EFE2);
    final muted = useLight ? const Color(0xFF655D55) : const Color(0xFFC8C0B2);
    final accent = useLight
        ? const Color(0xFF765521)
        : (palette == WidgetPalette.systemAuto
            ? const Color(0xFFD0A85F)
            : const Color(0xFFE7D4A7));
    final rule = useLight ? const Color(0xFFD8CBB8) : accent.withValues(alpha: 0.28);
    final activeBead = useLight ? const Color(0xFF812638) : const Color(0xFFD47C8A);

    final seasonText = switch (dayContext.season) {
      LiturgicalSeason.advent => l10n.dayContextSeasonsAdvent,
      LiturgicalSeason.christmas => l10n.dayContextSeasonsChristmas,
      LiturgicalSeason.lent => l10n.dayContextSeasonsLent,
      LiturgicalSeason.easter => l10n.dayContextSeasonsEaster,
      LiturgicalSeason.ordinary => l10n.dayContextSeasonsOrdinary,
    };
    final mysteryText = mysteryLabel(l10n, dayContext.mystery);

    return Semantics(
      label: 'Prévia do widget com a paleta selecionada',
      child: AnimatedContainer(
        duration: chapelMotion(context, 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: rule),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.church_outlined, size: 16, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    seasonText.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Source Sans 3',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: accent,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF812638),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hasInProgress ? 'Continuar' : 'Rezar',
                    style: const TextStyle(
                      fontFamily: 'Source Sans 3',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFFAF0),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              mysteryText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Source Serif 4',
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                    border: Border.all(color: ink.withValues(alpha: 0.5)),
                  ),
                ),
                Container(width: 6, height: 1.5, color: rule),
                for (var i = 0; i < 10; i++) ...[
                  const SizedBox(width: 4),
                  Container(
                    width: i == 2 ? 10 : 8.5,
                    height: i == 2 ? 10 : 8.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < 2
                          ? accent
                          : i == 2
                              ? activeBead
                              : Colors.transparent,
                      border: Border.all(
                        color: i == 2 ? ink : (i < 2 ? accent : muted.withValues(alpha: 0.65)),
                        width: i == 2 ? 1.5 : 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a calm picker sheet letting Android users pin any of the 5 widgets
/// directly to their Home Screen.
Future<void> showPinWidgetSheet({
  required BuildContext context,
  required Future<bool> Function(String kind) onPin,
}) {
  return showChapelSheet<void>(
    context: context,
    eyebrow: 'Tela inicial',
    title: 'Adicionar widget',
    keyboardAware: false,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _widgetCatalog.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_widgetCatalog[i].icon),
              title: Text(
                _widgetCatalog[i].title,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              subtitle: Text(
                _widgetCatalog[i].subtitle,
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.add_circle_outline),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await onPin(_widgetCatalog[i].kind);
              },
            ),
          ),
        ],
      ],
    ),
  );
}
