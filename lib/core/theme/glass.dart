import 'package:flutter/cupertino.dart';

import 'colors.dart';

/// Tokens for the "liquid glass" surfaces (the floating tab bar), in the
/// style of iOS 26. The same look is drawn on Android; nothing here relies on
/// the platform.
///
/// A glass surface is: a blur + saturation boost of whatever is behind it, a
/// soft top-to-bottom tint, a thin bright rim, and a wide soft shadow.
abstract final class SavvoGlass {
  /// Blur radius applied to the content behind the glass.
  static const double blurSigma = 24;

  /// Saturation boost for the blurred backdrop (1 = unchanged). Makes
  /// colours behind the glass glow through instead of turning grey.
  static const double saturation = 1.8;

  /// Tint gradient (top, bottom) laid over the blur.
  static List<Color> tint(Brightness b) => b == Brightness.dark
      ? [const Color(0x8C2C2C2E), const Color(0x731C1C1E)]
      : [const Color(0xB8FFFFFF), const Color(0x8CFFFFFF)];

  /// Thin rim around the glass that catches the light.
  static Color rim(Brightness b) =>
      b == Brightness.dark ? const Color(0x33FFFFFF) : const Color(0x99FFFFFF);

  /// Drop shadow so the bar floats above the content.
  static List<BoxShadow> shadow(Brightness b) => [
    BoxShadow(
      color: b == Brightness.dark
          ? const Color(0x66000000)
          : const Color(0x1F000000),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  /// The pill that sits behind the selected tab.
  static Color selection(Brightness b) => b == Brightness.dark
      ? SavvoColors.mint.withValues(alpha: 0.18)
      : SavvoColors.mint.withValues(alpha: 0.45);
}

/// A colour matrix that scales saturation by [s] (1 = unchanged).
List<double> saturationMatrix(double s) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final inv = 1 - s;
  return [
    r * inv + s, g * inv, b * inv, 0, 0, //
    r * inv, g * inv + s, b * inv, 0, 0, //
    r * inv, g * inv, b * inv + s, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}
