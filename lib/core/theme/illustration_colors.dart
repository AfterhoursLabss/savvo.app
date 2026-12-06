import 'package:flutter/cupertino.dart';

/// Colours for Home's background illustration and the Nazar noticed tiles.
/// Each pair is (light mode, dark mode); the dark ones are deep tints so the
/// cards glow softly instead of glaring.
abstract final class SavvoIllustration {
  /// Backdrop blobs.
  static const blobMint = Color(0xFFA8E6CF);

  /// Backdrop blob, top right.
  static const blobLavender = Color(0xFFCDB4F6);

  /// Backdrop blob, lower right.
  static const blobPeach = Color(0xFFFFD6BA);

  /// Heads-up tile gradient.
  static const headsUp = (
    [Color(0xFFFFE0CC), Color(0xFFFFD3DC)],
    [Color(0xFF4A2A1F), Color(0xFF3E2030)],
  );

  /// Heads-up accent (bar, badge).
  static const headsUpAccent = Color(0xFFF2994A);

  /// Win ("Nice") tile gradient.
  static const win = (
    [Color(0xFFD9F2DF), Color(0xFFA8E6CF)],
    [Color(0xFF1E3B2E), Color(0xFF14372F)],
  );

  /// Win accent.
  static const winAccent = Color(0xFF17785A);

  /// Tip tile gradient.
  static const tip = (
    [Color(0xFFFFF6CC), Color(0xFFFFE9A8)],
    [Color(0xFF3D3518), Color(0xFF2E2A17)],
  );

  /// Tip accent.
  static const tipAccent = Color(0xFFD9A400);

  /// Fun fact tile gradient.
  static const fun = (
    [Color(0xFFE6DAFB), Color(0xFFCFE8FF)],
    [Color(0xFF2E2547), Color(0xFF1D2E45)],
  );

  /// Fun fact accent.
  static const funAccent = Color(0xFF8E6BD8);

  /// Text on a light tile.
  static const inkLight = Color(0xFF1C1C1E);

  /// Text on a dark tile.
  static const inkDark = Color(0xFFF2F2F7);
}
