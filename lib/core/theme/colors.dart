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

  /// Mint: brand fill for the icon, highlights and Home's sky. Too faint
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

  /// Top half of the logo on the [sky], where it stands for the sun.
  static const logoTopOnSky = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF2F8E6D),
  );

  // ---- Ink (text) ----------------------------------------------------------

  /// Primary text.
  static const ink = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF1C1C1E),
    darkColor: Color(0xFFF2F2F7),
  );

  /// Secondary text: labels, dates, captions.
  static const inkSecondary = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF6C6C70),
    darkColor: Color(0xFF9DAFA6),
  );

  // ---- Category tiles (pastel backgrounds behind category icons) -----------

  /// Food tile.
  static const peach = Color(0xFFFFD6BA);

  /// Shopping tile.
  static const lavender = Color(0xFFCDB4F6);

  /// Travel tile.
  static const skyTile = Color(0xFFBFE3FF);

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
    skyTile,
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

  /// Background of every screen and sheet: white, or a green near black.
  static const background = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF0B1A14),
  );

  /// Quiet fill on [background], for chips and the few things that need a
  /// shape of their own. Lists use `RuledSection`, not cards.
  static const card = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF0F4F2),
    darkColor: Color(0xFF16291F),
  );

  /// Thin line between rows.
  static const rule = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE3E6E4),
    darkColor: Color(0xFF1D3128),
  );

  // ---- Home's skyline ------------------------------------------------------

  /// The sky behind the month's total: flat mint, or forest at night.
  static const sky = CupertinoDynamicColor.withBrightness(
    color: mint,
    darkColor: Color(0xFF0F3D2E),
  );

  /// Text on the [sky], and the building being looked at in light mode.
  static const onSky = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF0B3527),
    darkColor: Color(0xFFE6F8F0),
  );

  /// Quieter text on the [sky].
  static const onSkySecondary = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF2B6551),
    darkColor: Color(0xFF94CDB7),
  );

  /// Buildings: every day but the one being looked at.
  static const building = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF7FCBAE),
    darkColor: Color(0xFF1F614A),
  );

  /// The building being looked at.
  static const buildingLit = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF0B3527),
    darkColor: mint,
  );

  /// Windows with the light on, in the building being looked at.
  static const windowLit = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFE9A0),
    darkColor: Color(0xFF0F3D2E),
  );

  /// The sun by day, the moon at night.
  static const sunMoon = CupertinoDynamicColor.withBrightness(
    color: butter,
    darkColor: Color(0xFFFFE9A0),
  );

  /// The street a city scene stands on.
  static const street = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF0B3226),
    darkColor: Color(0xFF07211A),
  );

  /// Words on the [street].
  static const onStreet = Color(0xFFF0FBF6);

  /// Track behind progress rings and bars.
  static const track = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFDFE7E3),
    darkColor: Color(0xFF26392F),
  );

  /// The raised, selected part of a segmented control (on [card]).
  static const thumb = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF2F473B),
  );

  /// No fill (text-only pills and buttons).
  static const clear = Color(0x00000000);

  /// Deep forest backdrop behind an unlock celebration (same in both modes).
  static const celebration = Color(0xF20B231B);

  /// Text and icons on [celebration].
  static const onCelebration = Color(0xFFFFFFFF);
}
