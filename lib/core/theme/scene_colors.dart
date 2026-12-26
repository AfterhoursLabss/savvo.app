import 'package:flutter/cupertino.dart';

/// Colours of one "Savvo noticed" card: its page, its words and the little
/// city drawn on it. Flat, no gradients; each palette is one hue.
class SavvoScene {
  const SavvoScene._({
    required this.background,
    required this.ink,
    required this.inkSecondary,
    required this.far,
    required this.near,
    required this.deep,
    required this.light,
    required this.accent,
    required this.hot,
    required this.lit,
  });

  /// The card, and the sky of its drawing.
  final Color background;

  /// Title.
  final Color ink;

  /// Body text.
  final Color inkSecondary;

  /// Buildings at the back.
  final Color far;

  /// Buildings and walls closer by.
  final Color near;

  /// The street, roofs, doors and outlines.
  final Color deep;

  /// Pale parts: awning stripes, walls, text on the street.
  final Color light;

  /// The strong colour of the thing the card is about.
  final Color accent;

  /// A building that stands out from its neighbours.
  final Color hot;

  /// Lit windows, lamps, the sun and the moon.
  final Color lit;

  /// The palette of [pair] for the current light or dark mode.
  static SavvoScene resolve(
    (SavvoScene, SavvoScene) pair,
    BuildContext context,
  ) => CupertinoTheme.brightnessOf(context) == Brightness.dark
      ? pair.$2
      : pair.$1;

  /// Warm (light, dark): heads up.
  static const peach = (
    SavvoScene._(
      background: Color(0xFFFFD6BA),
      ink: Color(0xFF4A2310),
      inkSecondary: Color(0xFF7C4C31),
      far: Color(0xFFF9C29C),
      near: Color(0xFFEFA675),
      deep: Color(0xFF4A2310),
      light: Color(0xFFFFF4EA),
      accent: Color(0xFFD9602B),
      hot: Color(0xFFD9602B),
      lit: Color(0xFFFFE9A0),
    ),
    SavvoScene._(
      background: Color(0xFF3E2416),
      ink: Color(0xFFFFE6D6),
      inkSecondary: Color(0xFFD7AF98),
      far: Color(0xFF4C2E1E),
      near: Color(0xFF6B422B),
      deep: Color(0xFF1E100A),
      light: Color(0xFFFFD6BA),
      accent: Color(0xFFF08A54),
      hot: Color(0xFFF08A54),
      lit: Color(0xFFFFE9A0),
    ),
  );

  /// Green (light, dark): good news.
  static const mint = (
    SavvoScene._(
      background: Color(0xFFA8E6CF),
      ink: Color(0xFF0B3527),
      inkSecondary: Color(0xFF2B6551),
      far: Color(0xFF93D9BF),
      near: Color(0xFF6FC3A3),
      deep: Color(0xFF0B3527),
      light: Color(0xFFF0FBF6),
      accent: Color(0xFF17785A),
      hot: Color(0xFF17785A),
      lit: Color(0xFFFFE9A0),
    ),
    SavvoScene._(
      background: Color(0xFF0F3D2E),
      ink: Color(0xFFE6F8F0),
      inkSecondary: Color(0xFF94CDB7),
      far: Color(0xFF164B39),
      near: Color(0xFF1F614A),
      deep: Color(0xFF07211A),
      light: Color(0xFFCFF3E4),
      accent: Color(0xFF4FB594),
      hot: Color(0xFF4FB594),
      lit: Color(0xFFFFE9A0),
    ),
  );

  /// Yellow (light, dark): tips.
  static const butter = (
    SavvoScene._(
      background: Color(0xFFFFEFAE),
      ink: Color(0xFF40330A),
      inkSecondary: Color(0xFF74622A),
      far: Color(0xFFF8E08A),
      near: Color(0xFFE6C452),
      deep: Color(0xFF40330A),
      light: Color(0xFFFFFBEA),
      accent: Color(0xFFB07D0E),
      hot: Color(0xFFB07D0E),
      lit: Color(0xFFFFFFFF),
    ),
    SavvoScene._(
      background: Color(0xFF3A3010),
      ink: Color(0xFFFFF4CC),
      inkSecondary: Color(0xFFCDBB7C),
      far: Color(0xFF483C16),
      near: Color(0xFF66561F),
      deep: Color(0xFF1C1706),
      light: Color(0xFFFFEFAE),
      accent: Color(0xFFF2CC4E),
      hot: Color(0xFFC79A24),
      lit: Color(0xFFFFE9A0),
    ),
  );

  /// Purple (light, dark): fun facts.
  static const lavender = (
    SavvoScene._(
      background: Color(0xFFDCCBF8),
      ink: Color(0xFF2C1A52),
      inkSecondary: Color(0xFF5A4488),
      far: Color(0xFFCBB5F2),
      near: Color(0xFFAE91E4),
      deep: Color(0xFF2C1A52),
      light: Color(0xFFF7F2FF),
      accent: Color(0xFF6B45B8),
      hot: Color(0xFF6B45B8),
      lit: Color(0xFFFFE9A0),
    ),
    SavvoScene._(
      background: Color(0xFF2A2045),
      ink: Color(0xFFEFE7FF),
      inkSecondary: Color(0xFFB9A8DE),
      far: Color(0xFF362A58),
      near: Color(0xFF4D3D79),
      deep: Color(0xFF150E26),
      light: Color(0xFFDCCBF8),
      accent: Color(0xFFA583EA),
      hot: Color(0xFF8562D6),
      lit: Color(0xFFFFE9A0),
    ),
  );
}
