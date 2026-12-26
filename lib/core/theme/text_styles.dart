import 'package:flutter/cupertino.dart';

import 'colors.dart';

/// Bundled family for text in the "Savvo" text style.
const savvoFontFamily = 'Figtree';

/// Bundled family for big numbers and headings in the "Savvo" text style.
/// It has one weight and no rupee sign: never make it bold, and set ₹ with
/// `RupeeFigure`, or let it fall back to [savvoFontFamily].
const savvoDisplayFamily = 'Tenor Sans';

/// Text styles from the design system, shared with Afterhours Labs: Tenor
/// Sans for the hero amount, titles and figures, Figtree for the rest.
///
/// Text styles set no `fontFamily`: they inherit the theme's. Headings name
/// [savvoDisplayFamily], and [ResolveTextStyle.resolve] swaps it for the
/// phone's font when the user picks System.
abstract final class SavvoText {
  /// Hero amount, e.g. this month's total. The biggest thing on screen.
  static const amountHero = TextStyle(
    fontFamily: savvoDisplayFamily,
    fontFamilyFallback: [savvoFontFamily],
    fontSize: 52,
    height: 1.08,
    letterSpacing: -1.6,
    color: SavvoColors.ink,
  );

  /// Large title (34).
  static const largeTitle = TextStyle(
    fontFamily: savvoDisplayFamily,
    fontFamilyFallback: [savvoFontFamily],
    fontSize: 34,
    height: 1.12,
    letterSpacing: -0.7,
    color: SavvoColors.ink,
  );

  /// Statement (27): a sentence set as a heading, e.g. what Savvo noticed.
  static const statement = TextStyle(
    fontFamily: savvoDisplayFamily,
    fontFamilyFallback: [savvoFontFamily],
    fontSize: 27,
    height: 1.16,
    letterSpacing: -0.5,
    color: SavvoColors.ink,
  );

  /// Title (24).
  static const title = TextStyle(
    fontFamily: savvoDisplayFamily,
    fontFamilyFallback: [savvoFontFamily],
    fontSize: 24,
    height: 1.18,
    letterSpacing: -0.4,
    color: SavvoColors.ink,
  );

  /// Body (17).
  static const body = TextStyle(fontSize: 17, color: SavvoColors.ink);

  /// Body, emphasised: amounts inside list rows.
  static const bodyStrong = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: SavvoColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Secondary (15): subtitles, labels.
  static const secondary = TextStyle(
    fontSize: 15,
    color: SavvoColors.inkSecondary,
  );

  /// Caption (13): dates, small hints.
  static const caption = TextStyle(
    fontSize: 13,
    color: SavvoColors.inkSecondary,
  );

  /// Label under tab bar icons. Colour is set by the tab bar.
  static const tabLabel = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  /// Uppercase section header above grouped lists.
  static const sectionHeader = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
    color: SavvoColors.inkSecondary,
  );
}

/// Finishes a [TextStyle] for the current screen: brightness and text style.
///
/// Plain [Text] does not resolve [CupertinoDynamicColor]s, so a dark-mode
/// screen would paint light-mode ink (near black on black). Always use
/// `SavvoText.x.resolve(context)` (after any `copyWith`) in widgets.
extension ResolveTextStyle on TextStyle {
  /// Returns this style with its colour resolved against [context], and a
  /// heading's font swapped for the phone's when the user picked System.
  TextStyle resolve(BuildContext context) {
    var style = this;
    if (fontFamily == savvoDisplayFamily) {
      final text = CupertinoTheme.of(context).textTheme.textStyle.fontFamily;
      if (text != savvoFontFamily) style = inSystemFont();
    }
    final c = style.color;
    if (c is! CupertinoDynamicColor) return style;
    return style.copyWith(color: c.resolveFrom(context));
  }

  /// This heading in the phone's own font, which needs weight to stand out.
  TextStyle inSystemFont() => copyWith(
    fontFamily: 'CupertinoSystemDisplay',
    fontWeight: FontWeight.w700,
  );
}
