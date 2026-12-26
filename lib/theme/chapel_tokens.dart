import 'package:material_ui/material_ui.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';

/// The "modern chapel" color tokens — exact port of the web's CSS custom
/// properties (MOBILE_PORT_GUIDE.md §6.1). Dark is a first-class theme, not
/// an inversion: oxblood and brass are lightened in dark mode for contrast;
/// the dark primary button keeps the light oxblood on purpose.
@immutable
class ChapelTokens extends ThemeExtension<ChapelTokens> {
  const ChapelTokens({
    required this.paper,
    required this.paperRaised,
    required this.paperDeep,
    required this.ink,
    required this.mutedInk,
    required this.oxblood,
    required this.oxbloodDeep,
    required this.brass,
    required this.brassPale,
    required this.chapel,
    required this.chapelSoft,
    required this.rule,
    required this.success,
    required this.danger,
    required this.seasonAccent,
  });

  /// App background.
  final Color paper;

  /// Raised panels and cards.
  final Color paperRaised;

  /// Recessed areas.
  final Color paperDeep;

  /// Primary text.
  final Color ink;

  /// Secondary text.
  final Color mutedInk;

  /// Primary action, accents.
  final Color oxblood;

  /// Button depth (the hard offset shadow of a primary button).
  final Color oxbloodDeep;

  /// Antique gold accents.
  final Color brass;

  /// Pale gold ornament.
  final Color brassPale;

  /// Deep chapel green surfaces.
  final Color chapel;

  /// Soft green panels.
  final Color chapelSoft;

  /// Hairlines and dividers.
  final Color rule;

  /// Confirmation states.
  final Color success;

  /// Destructive actions.
  final Color danger;

  /// Liturgical season tint — applied to accents and ornament only,
  /// never to primary actions. Defaults to [brass].
  final Color seasonAccent;

  /// High-contrast foreground guaranteed legible on any solid background.
  static Color contrastOn(Color surface) =>
      surface.computeLuminance() > 0.22
          ? const Color(0xFF171916)
          : const Color(0xFFFFFAF0);

  /// Contrast-safe foreground on [oxblood] (ivory in light, deep charcoal in dark).
  Color get onOxblood => contrastOn(oxblood);

  /// Contrast-safe foreground on [seasonAccent] across all 4 liturgical seasons.
  Color get onSeasonAccent => seasonAccent.computeLuminance() > 0.22
      ? const Color(0xFF101513)
      : const Color(0xFFFFFAF0);

  static const light = ChapelTokens(
    paper: Color(0xFFF3ECDF),
    paperRaised: Color(0xFFFFFAF0),
    paperDeep: Color(0xFFE8DDCA),
    ink: Color(0xFF211C18),
    mutedInk: Color(0xFF655D55),
    oxblood: Color(0xFF812638),
    oxbloodDeep: Color(0xFF5F1726),
    brass: Color(0xFF765521),
    brassPale: Color(0xFFE7D4A7),
    chapel: Color(0xFF1D2927),
    chapelSoft: Color(0xFF293835),
    rule: Color(0xFFD8CBB8),
    success: Color(0xFF3F5A49),
    danger: Color(0xFF8D3037),
    seasonAccent: Color(0xFF765521),
  );

  static const dark = ChapelTokens(
    paper: Color(0xFF171916),
    paperRaised: Color(0xFF22241F),
    paperDeep: Color(0xFF2B2B24),
    ink: Color(0xFFF6EFE2),
    mutedInk: Color(0xFFB9AFA2),
    oxblood: Color(0xFFD47C8A),
    oxbloodDeep: Color(0xFFE3939E),
    brass: Color(0xFFD0A85F),
    brassPale: Color(0xFF68552F),
    chapel: Color(0xFF101513),
    chapelSoft: Color(0xFF1D2623),
    rule: Color(0xFF454239),
    success: Color(0xFF89A592),
    danger: Color(0xFFDF858A),
    seasonAccent: Color(0xFFD0A85F),
  );

  /// Season accent overrides (§6.4). Applied to accents and ornament
  /// only — never to primary actions.
  static Color seasonAccentFor(LiturgicalSeason season, Brightness brightness) {
    switch (season) {
      case LiturgicalSeason.advent:
        return brightness == Brightness.light ? const Color(0xFF5C4A72) : const Color(0xFFA99BC4);
      case LiturgicalSeason.christmas:
        return brightness == Brightness.light ? const Color(0xFF7A5C12) : const Color(0xFFD9B96A);
      case LiturgicalSeason.easter:
        return brightness == Brightness.light ? const Color(0xFF3F6B52) : const Color(0xFF89A592);
      case LiturgicalSeason.lent:
      case LiturgicalSeason.ordinary:
        return brightness == Brightness.light ? const Color(0xFF765521) : const Color(0xFFD0A85F);
    }
  }

  ChapelTokens withSeason(LiturgicalSeason season, Brightness brightness) =>
      copyWith(seasonAccent: seasonAccentFor(season, brightness));

  static ChapelTokens of(BuildContext context) =>
      Theme.of(context).extension<ChapelTokens>()!;

  @override
  ChapelTokens copyWith({
    Color? paper,
    Color? paperRaised,
    Color? paperDeep,
    Color? ink,
    Color? mutedInk,
    Color? oxblood,
    Color? oxbloodDeep,
    Color? brass,
    Color? brassPale,
    Color? chapel,
    Color? chapelSoft,
    Color? rule,
    Color? success,
    Color? danger,
    Color? seasonAccent,
  }) {
    return ChapelTokens(
      paper: paper ?? this.paper,
      paperRaised: paperRaised ?? this.paperRaised,
      paperDeep: paperDeep ?? this.paperDeep,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      oxblood: oxblood ?? this.oxblood,
      oxbloodDeep: oxbloodDeep ?? this.oxbloodDeep,
      brass: brass ?? this.brass,
      brassPale: brassPale ?? this.brassPale,
      chapel: chapel ?? this.chapel,
      chapelSoft: chapelSoft ?? this.chapelSoft,
      rule: rule ?? this.rule,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      seasonAccent: seasonAccent ?? this.seasonAccent,
    );
  }

  @override
  ChapelTokens lerp(ChapelTokens? other, double t) {
    if (other is! ChapelTokens) return this;
    return ChapelTokens(
      paper: Color.lerp(paper, other.paper, t)!,
      paperRaised: Color.lerp(paperRaised, other.paperRaised, t)!,
      paperDeep: Color.lerp(paperDeep, other.paperDeep, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      oxblood: Color.lerp(oxblood, other.oxblood, t)!,
      oxbloodDeep: Color.lerp(oxbloodDeep, other.oxbloodDeep, t)!,
      brass: Color.lerp(brass, other.brass, t)!,
      brassPale: Color.lerp(brassPale, other.brassPale, t)!,
      chapel: Color.lerp(chapel, other.chapel, t)!,
      chapelSoft: Color.lerp(chapelSoft, other.chapelSoft, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      seasonAccent: Color.lerp(seasonAccent, other.seasonAccent, t)!,
    );
  }
}
