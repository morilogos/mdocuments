import 'package:flutter/widgets.dart';

enum AppPaletteFamily { monochrome, ink, emerald, terracotta, violet }

@immutable
final class AppPalette {
  const AppPalette({
    required this.brightness,
    this.family = AppPaletteFamily.monochrome,
    required this.paper,
    required this.sheet,
    required this.shade,
    required this.shadeStrong,
    required this.rule,
    required this.ruleStrong,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.onInk,
    required this.danger,
    required this.onDanger,
    required this.dangerSoft,
    required this.mark,
    required this.scrim,
    required this.scrimSolid,
    required this.glass,
  });

  static const light = AppPalette(
    brightness: Brightness.light,
    paper: Color(0xFFF4F4F3),
    sheet: Color(0xFFFFFFFF),
    shade: Color(0xFFECECEA),
    shadeStrong: Color(0xFFDEDEDC),
    rule: Color(0xFFE2E2E0),
    ruleStrong: Color(0xFF858582),
    ink: Color(0xFF111111),
    ink2: Color(0xFF4B4B49),
    ink3: Color(0xFF686865),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0xFFF9E8E6),
    mark: Color(0x24111111),
    scrim: Color(0x52000000),
    scrimSolid: Color(0x80000000),
    glass: Color(0xB8FFFFFF),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF0C0C0C),
    sheet: Color(0xFF171717),
    shade: Color(0xFF222222),
    shadeStrong: Color(0xFF2E2E2E),
    rule: Color(0xFF2A2A2A),
    ruleStrong: Color(0xFF6B6B6B),
    ink: Color(0xFFEDEDEB),
    ink2: Color(0xFFB5B5B2),
    ink3: Color(0xFF8C8C89),
    onInk: Color(0xFF111111),
    danger: Color(0xFFFF7A6E),
    onDanger: Color(0xFF111111),
    dangerSoft: Color(0xFF2C1513),
    mark: Color(0x2EEDEDEB),
    scrim: Color(0xA3000000),
    scrimSolid: Color(0xC7000000),
    glass: Color(0xC7171717),
  );

  static const inkLight = AppPalette(
    brightness: Brightness.light,
    family: AppPaletteFamily.ink,
    paper: Color(0xFFF3F4F7),
    sheet: Color(0xFFFFFFFF),
    shade: Color(0xFFE8EBF2),
    shadeStrong: Color(0xFFD8DEE9),
    rule: Color(0xFFDDE2EB),
    ruleStrong: Color(0xFF7A849A),
    ink: Color(0xFF15254A),
    ink2: Color(0xFF3D4A66),
    ink3: Color(0xFF58647E),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0xFFF9E8E6),
    mark: Color(0x2415254A),
    scrim: Color(0x52060B18),
    scrimSolid: Color(0x80060B18),
    glass: Color(0xB8FFFFFF),
  );

  static const inkDark = AppPalette(
    brightness: Brightness.dark,
    family: AppPaletteFamily.ink,
    paper: Color(0xFF0B0F1A),
    sheet: Color(0xFF141A28),
    shade: Color(0xFF1C2334),
    shadeStrong: Color(0xFF273045),
    rule: Color(0xFF232B3D),
    ruleStrong: Color(0xFF637089),
    ink: Color(0xFFDCE4F5),
    ink2: Color(0xFFAAB5CB),
    ink3: Color(0xFF8592AB),
    onInk: Color(0xFF0B0F1A),
    danger: Color(0xFFFF7A6E),
    onDanger: Color(0xFF111111),
    dangerSoft: Color(0xFF2C1513),
    mark: Color(0x2EDCE4F5),
    scrim: Color(0xA3000000),
    scrimSolid: Color(0xC7000000),
    glass: Color(0xC7141A28),
  );

  static const emeraldLight = AppPalette(
    brightness: Brightness.light,
    family: AppPaletteFamily.emerald,
    paper: Color(0xFFEDF3EF),
    sheet: Color(0xFFFFFFFF),
    shade: Color(0xFFDEEAE2),
    shadeStrong: Color(0xFFCDDDD3),
    rule: Color(0xFFD3E1D8),
    ruleStrong: Color(0xFF6F8A7D),
    ink: Color(0xFF0B5A43),
    ink2: Color(0xFF35594C),
    ink3: Color(0xFF557264),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0xFFF9E8E6),
    mark: Color(0x240B5A43),
    scrim: Color(0x52041510),
    scrimSolid: Color(0x80041510),
    glass: Color(0xB8FFFFFF),
  );

  static const emeraldDark = AppPalette(
    brightness: Brightness.dark,
    family: AppPaletteFamily.emerald,
    paper: Color(0xFF07120E),
    sheet: Color(0xFF0F1D17),
    shade: Color(0xFF172A21),
    shadeStrong: Color(0xFF22382D),
    rule: Color(0xFF1F3329),
    ruleStrong: Color(0xFF5E7F70),
    ink: Color(0xFF6FD6AE),
    ink2: Color(0xFFA9CFBF),
    ink3: Color(0xFF86AA9A),
    onInk: Color(0xFF07120E),
    danger: Color(0xFFFF7A6E),
    onDanger: Color(0xFF111111),
    dangerSoft: Color(0xFF2C1513),
    mark: Color(0x2E6FD6AE),
    scrim: Color(0xA3000000),
    scrimSolid: Color(0xC7000000),
    glass: Color(0xC70F1D17),
  );

  static const terracottaLight = AppPalette(
    brightness: Brightness.light,
    family: AppPaletteFamily.terracotta,
    paper: Color(0xFFF6EFE8),
    sheet: Color(0xFFFFFCF9),
    shade: Color(0xFFEFE2D6),
    shadeStrong: Color(0xFFE4D2C3),
    rule: Color(0xFFE7D8CA),
    ruleStrong: Color(0xFF917466),
    ink: Color(0xFFA13F1E),
    ink2: Color(0xFF6A4B3D),
    ink3: Color(0xFF7A5D4F),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFF9E1B4B),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0xFFF8E4EA),
    mark: Color(0x24A13F1E),
    scrim: Color(0x52140D0A),
    scrimSolid: Color(0x80140D0A),
    glass: Color(0xB8FFFCF9),
  );

  static const terracottaDark = AppPalette(
    brightness: Brightness.dark,
    family: AppPaletteFamily.terracotta,
    paper: Color(0xFF140D0A),
    sheet: Color(0xFF1F1611),
    shade: Color(0xFF2A1E18),
    shadeStrong: Color(0xFF372820),
    rule: Color(0xFF33251E),
    ruleStrong: Color(0xFF7E6559),
    ink: Color(0xFFF49A72),
    ink2: Color(0xFFD8B8A8),
    ink3: Color(0xFFAE8E7F),
    onInk: Color(0xFF140D0A),
    danger: Color(0xFFFF8AB0),
    onDanger: Color(0xFF140D0A),
    dangerSoft: Color(0xFF2E1220),
    mark: Color(0x2EF49A72),
    scrim: Color(0xA3000000),
    scrimSolid: Color(0xC7000000),
    glass: Color(0xC71F1611),
  );

  static const violetLight = AppPalette(
    brightness: Brightness.light,
    family: AppPaletteFamily.violet,
    paper: Color(0xFFF3F1FA),
    sheet: Color(0xFFFFFFFF),
    shade: Color(0xFFE7E3F6),
    shadeStrong: Color(0xFFD8D2EF),
    rule: Color(0xFFDEDAEF),
    ruleStrong: Color(0xFF7C7699),
    ink: Color(0xFF4A2DB0),
    ink2: Color(0xFF4C4570),
    ink3: Color(0xFF686189),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0xFFF9E8E6),
    mark: Color(0x244A2DB0),
    scrim: Color(0x520B0818),
    scrimSolid: Color(0x800B0818),
    glass: Color(0xB8FFFFFF),
  );

  static const violetDark = AppPalette(
    brightness: Brightness.dark,
    family: AppPaletteFamily.violet,
    paper: Color(0xFF0E0C19),
    sheet: Color(0xFF171427),
    shade: Color(0xFF211D36),
    shadeStrong: Color(0xFF2C2745),
    rule: Color(0xFF2A2540),
    ruleStrong: Color(0xFF6C6690),
    ink: Color(0xFFB7A5FF),
    ink2: Color(0xFFC4BEDE),
    ink3: Color(0xFF958FB4),
    onInk: Color(0xFF0E0C19),
    danger: Color(0xFFFF7A6E),
    onDanger: Color(0xFF111111),
    dangerSoft: Color(0xFF2C1513),
    mark: Color(0x2EB7A5FF),
    scrim: Color(0xA3000000),
    scrimSolid: Color(0xC7000000),
    glass: Color(0xC7171427),
  );

  static AppPalette of(
    Brightness brightness, [
    AppPaletteFamily family = AppPaletteFamily.monochrome,
  ]) => switch ((family, brightness)) {
    (AppPaletteFamily.monochrome, Brightness.light) => light,
    (AppPaletteFamily.monochrome, Brightness.dark) => dark,
    (AppPaletteFamily.ink, Brightness.light) => inkLight,
    (AppPaletteFamily.ink, Brightness.dark) => inkDark,
    (AppPaletteFamily.emerald, Brightness.light) => emeraldLight,
    (AppPaletteFamily.emerald, Brightness.dark) => emeraldDark,
    (AppPaletteFamily.terracotta, Brightness.light) => terracottaLight,
    (AppPaletteFamily.terracotta, Brightness.dark) => terracottaDark,
    (AppPaletteFamily.violet, Brightness.light) => violetLight,
    (AppPaletteFamily.violet, Brightness.dark) => violetDark,
  };

  final Brightness brightness;

  final AppPaletteFamily family;
  final Color paper;
  final Color sheet;
  final Color shade;
  final Color shadeStrong;
  final Color rule;
  final Color ruleStrong;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color onInk;
  final Color danger;
  final Color onDanger;
  final Color dangerSoft;
  final Color mark;
  final Color scrim;
  final Color scrimSolid;
  final Color glass;

  Color get focus => ink;

  static AppPalette lerp(AppPalette a, AppPalette b, double t) => AppPalette(
    brightness: t < 0.5 ? a.brightness : b.brightness,
    family: t < 0.5 ? a.family : b.family,
    paper: Color.lerp(a.paper, b.paper, t)!,
    sheet: Color.lerp(a.sheet, b.sheet, t)!,
    shade: Color.lerp(a.shade, b.shade, t)!,
    shadeStrong: Color.lerp(a.shadeStrong, b.shadeStrong, t)!,
    rule: Color.lerp(a.rule, b.rule, t)!,
    ruleStrong: Color.lerp(a.ruleStrong, b.ruleStrong, t)!,
    ink: Color.lerp(a.ink, b.ink, t)!,
    ink2: Color.lerp(a.ink2, b.ink2, t)!,
    ink3: Color.lerp(a.ink3, b.ink3, t)!,
    onInk: Color.lerp(a.onInk, b.onInk, t)!,
    danger: Color.lerp(a.danger, b.danger, t)!,
    onDanger: Color.lerp(a.onDanger, b.onDanger, t)!,
    dangerSoft: Color.lerp(a.dangerSoft, b.dangerSoft, t)!,
    mark: Color.lerp(a.mark, b.mark, t)!,
    scrim: Color.lerp(a.scrim, b.scrim, t)!,
    scrimSolid: Color.lerp(a.scrimSolid, b.scrimSolid, t)!,
    glass: Color.lerp(a.glass, b.glass, t)!,
  );

  bool get isDark => brightness == Brightness.dark;
}
