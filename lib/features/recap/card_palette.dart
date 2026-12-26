import 'package:flutter/cupertino.dart';

/// Flat colours of one recap card. The same in light and dark mode: a shared
/// picture looks the same for everyone.
class CardPalette {
  const CardPalette._({
    required this.background,
    required this.far,
    required this.near,
    required this.deep,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.light,
    required this.lit,
    this.isDark = false,
  });

  /// The page.
  final Color background;

  /// Shapes at the back, barely there.
  final Color far;

  /// Shapes closer by.
  final Color near;

  /// The footer, streets and outlines.
  final Color deep;

  /// Headings.
  final Color ink;

  /// Small text on the page.
  final Color soft;

  /// The one strong colour.
  final Color accent;

  /// Pale parts, and text on [deep].
  final Color light;

  /// Lit windows and the sun.
  final Color lit;

  /// Whether the page is dark.
  final bool isDark;

  /// What stands out on the page: lights at night, colour by day.
  Color get pop => isDark ? lit : accent;

  /// Something not to be confused with [accent].
  static const orange = Color(0xFFDB6027);

  /// Every palette, in the order cards take turns with them.
  static const all = [mint, night, peach, forest, butter, lavender, sky];

  /// Green by day.
  static const mint = CardPalette._(
    background: Color(0xFFA8E6CF),
    far: Color(0xFF8FD6BB),
    near: Color(0xFF72C4A5),
    deep: Color(0xFF0B3226),
    ink: Color(0xFF0B3226),
    soft: Color(0xFF24604C),
    accent: Color(0xFF17785A),
    light: Color(0xFFF0FBF6),
    lit: Color(0xFFFFE796),
  );

  /// Green by night.
  static const forest = CardPalette._(
    background: Color(0xFF0F3D2E),
    far: Color(0xFF17503D),
    near: Color(0xFF23694F),
    deep: Color(0xFF07211A),
    ink: Color(0xFFE9FBF3),
    soft: Color(0xFFA8E6CF),
    accent: Color(0xFFA8E6CF),
    light: Color(0xFFD2F4E6),
    lit: Color(0xFFFFE796),
    isDark: true,
  );

  /// Warm.
  static const peach = CardPalette._(
    background: Color(0xFFFFD3B8),
    far: Color(0xFFFBC09B),
    near: Color(0xFFEEA473),
    deep: Color(0xFF4A2010),
    ink: Color(0xFF4A2010),
    soft: Color(0xFF7C4830),
    accent: Color(0xFFC8531D),
    light: Color(0xFFFFF4EA),
    lit: Color(0xFFFFE796),
  );

  /// Yellow.
  static const butter = CardPalette._(
    background: Color(0xFFFFEDA9),
    far: Color(0xFFF7DD82),
    near: Color(0xFFE6C553),
    deep: Color(0xFF3F300B),
    ink: Color(0xFF3F300B),
    soft: Color(0xFF6F591B),
    accent: Color(0xFF9A6A08),
    light: Color(0xFFFFFBEA),
    lit: Color(0xFFFFFFFF),
  );

  /// Purple by day.
  static const lavender = CardPalette._(
    background: Color(0xFFDCC9F8),
    far: Color(0xFFC9B1F1),
    near: Color(0xFFAF90E6),
    deep: Color(0xFF2C1B52),
    ink: Color(0xFF2C1B52),
    soft: Color(0xFF553F86),
    accent: Color(0xFF6B46B8),
    light: Color(0xFFF5EFFF),
    lit: Color(0xFFFFE796),
  );

  /// Purple by night.
  static const night = CardPalette._(
    background: Color(0xFF241A40),
    far: Color(0xFF33265A),
    near: Color(0xFF4A3A7C),
    deep: Color(0xFF140D28),
    ink: Color(0xFFF1EAFF),
    soft: Color(0xFFC3B1EE),
    accent: Color(0xFFA98BEA),
    light: Color(0xFFE4D8FF),
    lit: Color(0xFFFFE796),
    isDark: true,
  );

  /// Blue.
  static const sky = CardPalette._(
    background: Color(0xFFBFE1F5),
    far: Color(0xFFA5D2EC),
    near: Color(0xFF7DB4D6),
    deep: Color(0xFF0E2E42),
    ink: Color(0xFF0E2E42),
    soft: Color(0xFF2C5B75),
    accent: Color(0xFF1F6C99),
    light: Color(0xFFF1F9FE),
    lit: Color(0xFFFFE796),
  );
}
