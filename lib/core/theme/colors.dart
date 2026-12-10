import 'package:flutter/cupertino.dart';

/// Every colour Savvo uses. Screens must take colours from here, never from
/// hex literals.
///
/// Values that change between light and dark mode are
/// [CupertinoDynamicColor]s; resolve them with
/// `CupertinoDynamicColor.resolve(color, context)` before painting with them
/// outside Cupertino widgets.
abstract final class SavvoColors {
  // ---- Brand ---------------------------------------------------------------

  /// Mint: brand fill for the icon, highlights and the budget ring. Too faint
  /// for text on white; use [deepMint] for text.
  static const mint = Color(0xFFA8E6CF);

  /// Deep Mint: text, buttons and the primary accent. In dark mode it lightens
  /// to mint so it stays readable on black.
  static const deepMint = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF17785A),
    darkColor: Color(0xFFA8E6CF),
  );

  /// Text and icons on a [deepMint] fill (filled buttons, selected pills).
  /// White on Deep Mint in light mode; Forest on mint in dark mode, where
  /// [deepMint] turns light and white text would vanish.
  static const onAccent = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF0F3D2E),
  );

  /// Upper half of the logo mark (above the tick): mint, or dark green in
  /// dark mode. The lower half is [deepMint].
  static const logoTop = CupertinoDynamicColor.withBrightness(
    color: mint,
    darkColor: Color(0xFF1F5A45),
  );

  /// Upper half of the logo on mint backgrounds (app icon, launch intro).
  static const logoTopOnMint = Color(0xFFFFFFFF);

  // ---- Ink (text) ----------------------------------------------------------

  /// Primary text.
  static const ink = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF1C1C1E),
    darkColor: Color(0xFFF2F2F7),
  );

  /// Secondary text: labels, dates, captions.
  static const inkSecondary = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF6C6C70),
    darkColor: Color(0xFFAEAEB2),
  );

  // ---- Category tiles (pastel backgrounds behind category icons) -----------

  /// Food tile.
  static const peach = Color(0xFFFFD6BA);

  /// Shopping tile.
  static const lavender = Color(0xFFCDB4F6);

  /// Travel tile.
  static const sky = Color(0xFFBFE3FF);

  /// Bills tile.
  static const butter = Color(0xFFFFF1B8);

  /// Home tile.
  static const sand = Color(0xFFF3E3C7);

  /// Investment tile.
  static const sage = Color(0xFFD4EDC9);

  /// Education tile.
  static const rose = Color(0xFFFFD3DC);

  /// A category's colour strong enough for bars and lines: the pastel
  /// [tile] in dark mode (it glows on black), a deeper, more saturated shade
  /// in light mode (pastels vanish on white).
  static Color strong(Color tile, Brightness brightness) {
    if (brightness == Brightness.dark) return tile;
    final hsl = HSLColor.fromColor(tile);
    return hsl
        .withLightness((hsl.lightness * 0.62).clamp(0.32, 0.55))
        .withSaturation((hsl.saturation * 0.85 + 0.15).clamp(0.35, 0.8))
        .toColor();
  }

  /// Pastel tiles a custom category can pick from, in picker order.
  static const tilePalette = [
    mint,
    peach,
    lavender,
    sky,
    butter,
    sand,
    sage,
    rose,
    neutralTile,
  ];

  /// Fallback tile for categories without their own colour.
  static const neutralTile = Color(0xFFE5E5EA);

  /// Icon colour on top of any pastel tile (tiles stay light in dark mode).
  static const onTile = Color(0xFF1C1C1E);

  // ---- Meaning -------------------------------------------------------------

  /// Overspent. The only place red is allowed.
  static const overBudget = CupertinoColors.systemRed;

  /// Close to the budget (80–100% used).
  static const nearBudget = CupertinoColors.systemOrange;

  /// On track.
  static const onTrack = CupertinoColors.systemGreen;

  /// Arrow for money going out (↗). The one other place red is allowed.
  static const moneyOut = CupertinoColors.systemRed;

  /// Arrow for money coming in (↙).
  static const moneyIn = CupertinoColors.systemGreen;

  // ---- Surfaces ------------------------------------------------------------

  /// Background for list screens.
  static const groupedBackground = CupertinoColors.systemGroupedBackground;

  /// Background for detail screens.
  static const background = CupertinoColors.systemBackground;

  /// Card surface on a grouped background.
  static const card = CupertinoColors.secondarySystemGroupedBackground;

  /// Home's top cards: the card colour, slightly see-through so the
  /// illustrated backdrop tints them.
  static const glassCard = CupertinoDynamicColor.withBrightness(
    color: Color(0xD9FFFFFF),
    darkColor: Color(0xE01C1C1E),
  );

  /// Track behind progress rings and bars.
  static const track = CupertinoColors.systemFill;

  /// No fill (text-only pills and buttons).
  static const clear = Color(0x00000000);

  /// Deep forest backdrop behind an unlock celebration (same in both modes).
  static const celebration = Color(0xF20B231B);

  /// Text and icons on [celebration].
  static const onCelebration = Color(0xFFFFFFFF);
}
