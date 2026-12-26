import 'package:flutter/cupertino.dart';

/// Tokens for the glass toast that floats above the page. The same look is
/// drawn on Android; nothing here relies on the platform.
///
/// A glass surface is: a blur of whatever is behind it, a
/// soft top-to-bottom tint, a thin bright rim, and a wide soft shadow.
abstract final class SavvoGlass {
  /// Tint gradient (top, bottom) laid over the blur.
  static List<Color> tint(Brightness b) => b == Brightness.dark
      ? [const Color(0x8C2C2C2E), const Color(0x731C1C1E)]
      : [const Color(0xB8FFFFFF), const Color(0x8CFFFFFF)];

  /// Thin rim around the glass that catches the light.
  static Color rim(Brightness b) =>
      b == Brightness.dark ? const Color(0x33FFFFFF) : const Color(0x99FFFFFF);

  /// Drop shadow so the toast floats above the content.
  static List<BoxShadow> shadow(Brightness b) => [
    BoxShadow(
      color: b == Brightness.dark
          ? const Color(0x66000000)
          : const Color(0x1F000000),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}
